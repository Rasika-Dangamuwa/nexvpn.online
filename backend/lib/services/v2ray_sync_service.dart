import 'dart:convert';
import 'dart:io';
import '../config/app_config.dart';
import '../models/device.dart';
import '../repositories/device_repository.dart';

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

class V2RaySyncService {
  final DeviceRepository _deviceRepo;
  V2RaySyncService(this._deviceRepo);

  Future<SyncResult> sync() async {
    final devices = await _deviceRepo.fetchAllActiveWithUsers();

    // Group by physical endpoint: (host, path, protocol, network).
    // Devices sharing the same Nginx proxy entry must share one V2Ray inbound.
    // SNI differs per-device but is client-side only — irrelevant to V2Ray routing.
    final Map<String, List<Device>> byEndpoint = {};
    for (final d in devices) {
      final key = '${d.serverHost}|${d.serverPath}|${d.serverProtocol}|${d.serverNetwork}';
      byEndpoint.putIfAbsent(key, () => []).add(d);
    }

    final inbounds = <Map<String, dynamic>>[];
    var portOffset = 10000;

    for (final entry in byEndpoint.entries) {
      final group = entry.value;
      if (group.isEmpty) continue;
      final sample = group.first;

      final clients = group.map((d) {
        if (sample.serverProtocol == 'vless') {
          return {'id': d.uuid, 'email': '${d.uuid}@nexvpn', 'flow': ''};
        } else {
          return {'id': d.uuid, 'alterId': 0, 'email': '${d.uuid}@nexvpn'};
        }
      }).toList();

      inbounds.add({
        'port': portOffset,
        'protocol': sample.serverProtocol ?? 'vless',
        'settings': sample.serverProtocol == 'vless'
            ? {'clients': clients, 'decryption': 'none'}
            : {'clients': clients},
        'streamSettings': {
          'network': sample.serverNetwork ?? 'ws',
          'security': 'none',
          'wsSettings': {'path': sample.serverPath ?? '/ws'},
        },
        'tag': 'inbound-${portOffset - 10000}',
      });
      portOffset++;
    }

    if (inbounds.isEmpty) {
      // Always include a placeholder so V2Ray starts without crashing
      inbounds.add({
        'port': 10000,
        'protocol': 'vless',
        'settings': {'clients': [], 'decryption': 'none'},
        'streamSettings': {
          'network': 'ws',
          'security': 'none',
          'wsSettings': {'path': '/ws'},
        },
      });
    }

    final config = {
      'log': {
        'access': '/var/log/v2ray/access.log',
        'loglevel': 'warning',
      },
      'inbounds': inbounds,
      'outbounds': [
        {'protocol': 'freedom', 'settings': {}},
      ],
    };

    final configJson = const JsonEncoder.withIndent('  ').convert(config);
    final configPath = AppConfig.v2rayConfigPath;
    final tmpPath = '/tmp/v2ray_config_new.json';

    try {
      await File(tmpPath).writeAsString(configJson);

      final cp = await Process.run('sudo', ['/bin/cp', tmpPath, configPath]);
      if (cp.exitCode != 0) {
        return SyncResult(
          deviceCount: devices.length,
          syncedAt: DateTime.now(),
          status: 'error',
          error: 'cp failed: ${cp.stderr}',
        );
      }

      final reload = await Process.run(
          'sudo', ['systemctl', 'restart', AppConfig.v2rayServiceName]);
      if (reload.exitCode != 0) {
        return SyncResult(
          deviceCount: devices.length,
          syncedAt: DateTime.now(),
          status: 'error',
          error: 'reload failed: ${reload.stderr}',
        );
      }

      return SyncResult(
        deviceCount: devices.length,
        syncedAt: DateTime.now(),
        status: 'ok',
      );
    } catch (e) {
      return SyncResult(
        deviceCount: devices.length,
        syncedAt: DateTime.now(),
        status: 'error',
        error: e.toString(),
      );
    }
  }

  Future<Map<String, dynamic>> serviceStatus() async {
    final result = await Process.run(
        'systemctl', ['is-active', AppConfig.v2rayServiceName]);
    return {
      'service': AppConfig.v2rayServiceName,
      'active': result.stdout.toString().trim() == 'active',
      'state': result.stdout.toString().trim(),
    };
  }
}
