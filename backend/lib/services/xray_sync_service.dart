import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dartssh2/dartssh2.dart';
import '../config/app_config.dart';
import '../models/device.dart';
import '../models/server_model.dart';
import '../repositories/device_repository.dart';
import '../repositories/server_repository.dart';
import '../repositories/settings_repository.dart';

class SyncResult {
  final int deviceCount;
  final DateTime syncedAt;
  final String status;
  final String? error;
  SyncResult({required this.deviceCount, required this.syncedAt, required this.status, this.error});

  Map<String, dynamic> toJson() => {
        'device_count': deviceCount,
        'synced_at': syncedAt.toIso8601String(),
        'status': status,
        if (error != null) 'error': error,
      };
}

class XraySyncService {
  final DeviceRepository _deviceRepo;
  final ServerRepository _serverRepo;
  final SettingsRepository _settingsRepo;

  XraySyncService(this._deviceRepo, this._serverRepo, this._settingsRepo);

  /// Sync all active servers.
  Future<SyncResult> sync() async {
    final devices = await _deviceRepo.fetchAllActiveWithUsers();
    final servers = await _serverRepo.findAll(activeOnly: true);

    int total = 0;
    String? lastError;

    for (final server in servers) {
      if (server.status != 'ready') continue;
      final serverDevices = devices.where((d) => d.serverId == server.id).toList();
      try {
        if (server.isLocal) {
          await _syncLocal(server, serverDevices);
        } else {
          await _syncRemote(server, serverDevices);
        }
        total += serverDevices.length;
      } catch (e) {
        lastError = 'Server ${server.name}: $e';
      }
    }

    return SyncResult(
      deviceCount: total,
      syncedAt: DateTime.now(),
      status: lastError == null ? 'ok' : 'partial',
      error: lastError,
    );
  }

  /// Sync a specific server by ID.
  Future<SyncResult> syncServer(int serverId) async {
    final server = await _serverRepo.findById(serverId);
    if (server == null) {
      return SyncResult(deviceCount: 0, syncedAt: DateTime.now(), status: 'error', error: 'Server not found');
    }

    final devices = await _deviceRepo.fetchAllActiveWithUsers();
    final serverDevices = devices.where((d) => d.serverId == serverId).toList();

    try {
      if (server.isLocal) {
        await _syncLocal(server, serverDevices);
      } else {
        await _syncRemote(server, serverDevices);
      }
      return SyncResult(deviceCount: serverDevices.length, syncedAt: DateTime.now(), status: 'ok');
    } catch (e) {
      return SyncResult(deviceCount: 0, syncedAt: DateTime.now(), status: 'error', error: e.toString());
    }
  }

  /// Local sync — write config file directly and restart Xray via systemctl.
  Future<void> _syncLocal(ServerModel server, List<Device> devices) async {
    final config = _buildXrayConfig(server, devices);
    final configJson = const JsonEncoder.withIndent('  ').convert(config);
    final configPath = AppConfig.xrayConfigPath;
    final tmpPath = '/tmp/xray_config_new.json';

    await File(tmpPath).writeAsString(configJson);

    final cp = await Process.run('sudo', ['/bin/cp', tmpPath, configPath]);
    if (cp.exitCode != 0) throw Exception('cp failed: ${cp.stderr}');

    final restart = await Process.run('sudo', ['systemctl', 'restart', AppConfig.xrayServiceName]);
    if (restart.exitCode != 0) throw Exception('restart failed: ${restart.stderr}');
  }

  /// Remote sync — push config via SSH and restart Xray on the remote server.
  Future<void> _syncRemote(ServerModel server, List<Device> devices) async {
    final mgmtKey = await _settingsRepo.get('mgmt_ssh_private_key') ?? '';
    if (mgmtKey.trim().isEmpty) throw Exception('Management SSH key not configured');

    final config = _buildXrayConfig(server, devices);
    final configJson = const JsonEncoder.withIndent('  ').convert(config);

    final socket = await SSHSocket.connect(server.host, 22,
        timeout: const Duration(seconds: 20));
    final client = SSHClient(
      socket,
      username: 'root',
      identities: SSHKeyPair.fromPem(mgmtKey),
    );
    await client.authenticated;

    // Upload config via SFTP
    final sftp = await client.sftp();
    final file = await sftp.open('/usr/local/etc/xray/config.json',
        mode: SftpFileOpenMode.create |
            SftpFileOpenMode.write |
            SftpFileOpenMode.truncate);
    await file.write(Stream.value(Uint8List.fromList(utf8.encode(configJson))));
    await file.close();
    sftp.close();

    await client.run('systemctl restart xray');
    client.close();
  }

  Map<String, dynamic> _buildXrayConfig(ServerModel server, List<Device> devices) {
    final inbounds = <Map<String, dynamic>>[];

    // WebSocket inbound (always present)
    inbounds.add({
      'tag': 'ws-in',
      'port': 10000,
      'protocol': 'vless',
      'settings': {
        'clients': devices.map((d) => {'id': d.uuid, 'email': '${d.uuid}@nexvpn'}).toList(),
        'decryption': 'none',
      },
      'streamSettings': {
        'network': 'ws',
        'security': 'none',
        'wsSettings': {'path': server.path},
      },
    });

    // REALITY inbound (only if keys are configured)
    if (server.hasReality) {
      // Collect all unique SNIs: server default + each device's plan SNI
      final sniSet = <String>{server.realitySni};
      for (final d in devices) {
        if (d.planSni != null && d.planSni!.isNotEmpty) sniSet.add(d.planSni!);
      }
      inbounds.add({
        'tag': 'reality-in',
        'port': server.xrayPort,
        'protocol': 'vless',
        'settings': {
          'clients': devices
              .map((d) => {'id': d.uuid, 'flow': 'xtls-rprx-vision', 'email': '${d.uuid}@nexvpn'})
              .toList(),
          'decryption': 'none',
        },
        'streamSettings': {
          'network': 'tcp',
          'security': 'reality',
          'realitySettings': {
            'show': false,
            'dest': server.realityDest,
            'serverNames': sniSet.toList(),
            'privateKey': server.realityPrvKey,
            'shortIds': [server.realityShortId],
          },
        },
      });
    }

    // Placeholder if no devices (Xray requires at least one inbound)
    if (devices.isEmpty) {
      inbounds.first['settings']['clients'] = [];
    }

    return {
      'log': {'loglevel': 'warning', 'access': '/var/log/xray/access.log'},
      'inbounds': inbounds,
      'outbounds': [
        {'protocol': 'freedom', 'tag': 'direct'},
      ],
    };
  }

  Future<Map<String, dynamic>> serviceStatus() async {
    final result = await Process.run('systemctl', ['is-active', AppConfig.xrayServiceName]);
    return {
      'service': AppConfig.xrayServiceName,
      'active': result.stdout.toString().trim() == 'active',
      'state': result.stdout.toString().trim(),
    };
  }
}
