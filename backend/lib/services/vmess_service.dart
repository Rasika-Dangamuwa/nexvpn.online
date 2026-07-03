import 'dart:convert';
import '../models/device.dart';

class VmessService {
  /// Standard VLESS over WebSocket+TLS — uses subdomain for easy IP rotation.
  String buildVlessLink(Device device) {
    final subdomain = device.serverSubdomain;
    final host = subdomain != null
        ? '$subdomain.nexvpn.online'
        : (device.serverHost ?? '');
    final port = device.serverPort ?? 443;
    final path = Uri.encodeComponent(device.serverPath ?? '/ws');
    final sni = device.serverSni ?? '';
    final tls = (device.serverTls ?? true) ? 'tls' : 'none';
    final label = Uri.encodeComponent('NexVPN-${device.name}');
    // allowInsecure=1 is required when SNI (e.g. youtube.com) differs from the
    // server's TLS cert domain — the ISP still sees the SNI in the ClientHello.
    final allowInsecure = (tls == 'tls' && sni.isNotEmpty) ? '&allowInsecure=1' : '';
    return 'vless://${device.uuid}@$host:$port'
        '?encryption=none&security=$tls&sni=$sni$allowInsecure'
        '&type=${device.serverNetwork ?? "ws"}&path=$path#$label';
  }

  /// VLESS over REALITY — uses bare IP (no DNS lookup) for DPI resistance.
  /// Returns null if server has no REALITY keys configured.
  String? buildRealityLink(Device device) {
    final pubKey  = device.serverRealityPubKey;
    final shortId = device.serverRealityShortId;
    if (pubKey == null || shortId == null) return null;

    final ip    = device.serverHost ?? '';
    final port  = device.serverXrayPort ?? 8443;
    // Use plan's SNI (camouflage domain) if set, otherwise fall back to server's reality_dest domain
    final planSni = device.planSni;
    final sni = (planSni != null && planSni.isNotEmpty)
        ? planSni
        : (device.serverRealityDest ?? 'www.microsoft.com:443').split(':').first;
    final label = Uri.encodeComponent('NexVPN-REALITY-${device.name}');

    return 'vless://${device.uuid}@$ip:$port'
        '?security=reality&pbk=$pubKey&sid=$shortId'
        '&sni=$sni&fp=chrome&flow=xtls-rprx-vision&type=tcp#$label';
  }

  String buildVmessLink(Device device) {
    final config = {
      'v': '2',
      'ps': 'NexVPN-${device.name}',
      'add': device.serverHost ?? '',
      'port': '${device.serverPort ?? 443}',
      'id': device.uuid,
      'aid': '${device.alterId ?? 0}',
      'net': device.serverNetwork ?? 'ws',
      'path': device.serverPath ?? '/ws',
      'tls': (device.serverTls ?? true) ? 'tls' : '',
      'sni': device.serverSni ?? '',
      'type': '',
    };
    final json = jsonEncode(config);
    final b64 = base64Encode(utf8.encode(json));
    return 'vmess://$b64';
  }

  String buildClientJson(Device device) {
    return jsonEncode({
      'inbounds': [
        {
          'port': 1080,
          'protocol': 'socks',
          'settings': {'udp': true},
        }
      ],
      'outbounds': [
        {
          'protocol': device.serverProtocol ?? 'vless',
          'settings': {
            'vnext': [
              {
                'address': device.serverHost ?? '',
                'port': device.serverPort ?? 443,
                'users': [
                  {
                    'id': device.uuid,
                    'encryption': 'none',
                    'alterId': 0,
                  }
                ],
              }
            ],
          },
          'streamSettings': {
            'network': device.serverNetwork ?? 'ws',
            'security': (device.serverTls ?? true) ? 'tls' : 'none',
            'tlsSettings': {'serverName': device.serverSni ?? ''},
            'wsSettings': {'path': device.serverPath ?? '/ws'},
          },
        }
      ],
    });
  }

  String buildBashScript(Device device) {
    final clientJson = buildClientJson(device);
    final server = device.serverRegion ?? 'sg';
    return '''#!/bin/bash
# NexVPN — ${device.name} (${server.toUpperCase()} Server)
# Auto-generated setup script

set -e

echo "Installing V2Ray / Xray..."
curl -Ls https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh | sudo bash

echo "Writing client config..."
cat > /usr/local/etc/v2ray/config.json << 'EOF'
$clientJson
EOF

echo "Starting service..."
sudo systemctl enable v2ray
sudo systemctl restart v2ray
sudo systemctl status v2ray

echo ""
echo "Done! Your device UUID: ${device.uuid}"
echo "Connect via SOCKS5: 127.0.0.1:1080"
''';
  }
}

// Add alterId helper on Device
extension DeviceAlterId on Device {
  int? get alterId => null; // servers.alter_id is fetched via join — add to join query if needed
}
