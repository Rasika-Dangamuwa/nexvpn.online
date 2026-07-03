import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dartssh2/dartssh2.dart';
import '../models/server_model.dart';
import '../repositories/server_repository.dart';
import '../repositories/settings_repository.dart';
import 'xray_sync_service.dart';

class ServerProvisioningService {
  final ServerRepository _servers;
  final SettingsRepository _settings;
  final XraySyncService _sync;

  ServerProvisioningService(this._servers, this._settings, this._sync);

  /// Provision a fresh Ubuntu droplet: installs Xray, configures REALITY + WebSocket,
  /// copies management SSH key, then runs a full Xray sync for this server.
  Future<void> provision(int serverId, String rootPassword) async {
    await _servers.updateStatus(serverId, 'provisioning');

    try {
      final server = await _servers.findById(serverId);
      if (server == null) throw Exception('Server not found');

      final mgmtPubKey = await _ensureMgmtKey();
      final script = _buildScript(server, mgmtPubKey);

      final output = await _runScript(server.host, rootPassword, script);

      // Parse keys from script output
      final pubKey   = _parseLine(output, 'NEXVPN_PUB_KEY');
      final prvKey   = _parseLine(output, 'NEXVPN_PRIV_KEY');
      final shortId  = _parseLine(output, 'NEXVPN_SHORT_ID');

      if (pubKey.isEmpty || prvKey.isEmpty || shortId.isEmpty) {
        throw Exception('Could not parse REALITY keys from provisioning output.\n$output');
      }

      await _servers.updateRealityKeys(serverId, pubKey: pubKey, prvKey: prvKey, shortId: shortId);
      await _servers.updateStatus(serverId, 'ready');

      // Sync device UUIDs to the new server
      unawaited(_sync.syncServer(serverId).catchError((_) {}));
    } catch (e) {
      await _servers.updateStatus(serverId, 'failed', error: e.toString());
      rethrow;
    }
  }

  /// Returns the management SSH public key, generating the keypair if needed.
  Future<String> _ensureMgmtKey() async {
    var pubKey = await _settings.get('mgmt_ssh_public_key') ?? '';
    if (pubKey.trim().isNotEmpty) return pubKey.trim();

    // Generate ed25519 keypair using ssh-keygen
    final tmpPath = '/tmp/nexvpn_mgmt_${DateTime.now().millisecondsSinceEpoch}';
    await Process.run('ssh-keygen', ['-t', 'ed25519', '-f', tmpPath, '-N', '', '-q']);
    final prvKey = await File(tmpPath).readAsString();
    pubKey = (await File('$tmpPath.pub').readAsString()).trim();
    await Process.run('rm', ['-f', tmpPath, '$tmpPath.pub']);

    await _settings.set('mgmt_ssh_private_key', prvKey);
    await _settings.set('mgmt_ssh_public_key', pubKey);
    return pubKey;
  }

  String _buildScript(ServerModel server, String mgmtPubKey) {
    final dest    = server.realityDest;
    final sni     = server.realityDest.split(':').first;
    final xrayPort = server.xrayPort;

    return r'''#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

echo "--- Installing Xray ---"
apt-get update -qq
apt-get install -y -qq curl ufw certbot openssl

bash -c "$(curl -fsSL https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install

echo "--- Generating REALITY keys ---"
KEYS=$(/usr/local/bin/xray x25519 2>/dev/null)
PRIV_KEY=$(echo "$KEYS" | grep "^PrivateKey:" | awk '{print $2}')
PUB_KEY=$(echo  "$KEYS" | grep "^Password"    | awk '{print $3}')
SHORT_ID=$(openssl rand -hex 8)

echo "--- Writing Xray config ---"
mkdir -p /usr/local/etc/xray
cat > /usr/local/etc/xray/config.json << XRAY_CONF
{
  "log": {"loglevel": "warning"},
  "inbounds": [
    {
      "tag": "reality-in",
      "port": ''' + '$xrayPort' + r''',
      "protocol": "vless",
      "settings": {"clients": [], "decryption": "none"},
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "''' + dest + r'''",
          "serverNames": ["''' + sni + r'''"],
          "privateKey": "$PRIV_KEY",
          "shortIds": ["$SHORT_ID"]
        }
      }
    },
    {
      "tag": "ws-in",
      "port": 10000,
      "protocol": "vless",
      "settings": {"clients": [], "decryption": "none"},
      "streamSettings": {
        "network": "ws",
        "security": "none",
        "wsSettings": {"path": "/ws"}
      }
    }
  ],
  "outbounds": [{"protocol": "freedom", "tag": "direct"}]
}
XRAY_CONF

echo "--- Configuring firewall ---"
ufw allow ''' + '$xrayPort' + r'''/tcp
ufw allow 10000/tcp
ufw allow 22/tcp
ufw --force enable

echo "--- Starting Xray ---"
systemctl enable xray
systemctl restart xray

echo "--- Adding management SSH key ---"
mkdir -p /root/.ssh
chmod 700 /root/.ssh
echo "''' + mgmtPubKey + r'''" >> /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys

echo "NEXVPN_PRIV_KEY=$PRIV_KEY"
echo "NEXVPN_PUB_KEY=$PUB_KEY"
echo "NEXVPN_SHORT_ID=$SHORT_ID"
echo "NEXVPN_DONE=1"
''';
  }

  Future<String> _runScript(String host, String password, String script) async {
    final socket = await SSHSocket.connect(host, 22,
        timeout: const Duration(seconds: 30));
    final client = SSHClient(
      socket,
      username: 'root',
      onPasswordRequest: () => password,
    );
    await client.authenticated;

    // Upload script
    final sftp = await client.sftp();
    final file = await sftp.open('/tmp/nexvpn_provision.sh',
        mode: SftpFileOpenMode.create |
            SftpFileOpenMode.write |
            SftpFileOpenMode.truncate);
    await file.write(Stream.value(Uint8List.fromList(utf8.encode(script))));
    await file.close();
    sftp.close();

    // Run script with 10-minute timeout
    final result = await client
        .run('bash /tmp/nexvpn_provision.sh 2>&1')
        .timeout(const Duration(minutes: 10));

    client.close();
    return utf8.decode(result);
  }

  String _parseLine(String output, String key) {
    for (final line in output.split('\n')) {
      if (line.startsWith('$key=')) {
        return line.substring(key.length + 1).trim();
      }
    }
    return '';
  }
}
