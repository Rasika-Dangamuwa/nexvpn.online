class ServerModel {
  final int id;
  final String name;
  final String region;
  final String host;
  final int port;
  final String protocol;
  final String network;
  final String path;
  final bool tls;
  final String? sni;
  final int alterId;
  final String? planRequired;
  final bool isActive;
  final String? subdomain;
  final String status; // pending | provisioning | ready | failed | standby
  final String? provisionError;
  final String? realityPubKey;
  final String? realityShortId;
  final String realityDest;
  final int xrayPort;
  final bool isLocal;
  final bool hasReality;
  final int deviceCount;

  const ServerModel({
    required this.id,
    required this.name,
    required this.region,
    required this.host,
    required this.port,
    required this.protocol,
    required this.network,
    required this.path,
    required this.tls,
    this.sni,
    required this.alterId,
    this.planRequired,
    required this.isActive,
    this.subdomain,
    this.status = 'ready',
    this.provisionError,
    this.realityPubKey,
    this.realityShortId,
    this.realityDest = 'www.microsoft.com:443',
    this.xrayPort = 8443,
    this.isLocal = false,
    this.hasReality = false,
    this.deviceCount = 0,
  });

  factory ServerModel.fromJson(Map<String, dynamic> json) => ServerModel(
        id: json['id'] as int,
        name: json['name'] as String,
        region: json['region'] as String,
        host: json['host'] as String,
        port: json['port'] as int,
        protocol: json['protocol'] as String,
        network: json['network'] as String,
        path: json['path'] as String,
        tls: json['tls'] as bool? ?? true,
        sni: json['sni'] as String?,
        alterId: json['alter_id'] as int? ?? 0,
        planRequired: json['plan_required'] as String?,
        isActive: json['is_active'] as bool? ?? true,
        subdomain: json['subdomain'] as String?,
        status: json['status'] as String? ?? 'ready',
        provisionError: json['provision_error'] as String?,
        realityPubKey: json['reality_pub_key'] as String?,
        realityShortId: json['reality_short_id'] as String?,
        realityDest: json['reality_dest'] as String? ?? 'www.microsoft.com:443',
        xrayPort: json['xray_port'] as int? ?? 8443,
        isLocal: json['is_local'] as bool? ?? false,
        hasReality: json['has_reality'] as bool? ?? false,
        deviceCount: json['device_count'] as int? ?? 0,
      );

  String get flag {
    switch (region) {
      case 'us': return '🇺🇸';
      case 'uk': return '🇬🇧';
      case 'de': return '🇩🇪';
      case 'jp': return '🇯🇵';
      case 'au': return '🇦🇺';
      case 'in': return '🇮🇳';
      case 'my': return '🇲🇾';
      case 'nl': return '🇳🇱';
      case 'fr': return '🇫🇷';
      case 'ca': return '🇨🇦';
      default:   return '🇸🇬';
    }
  }

  bool get isProvisioning => status == 'provisioning' || status == 'pending';
  bool get isFailed       => status == 'failed';
  bool get isStandby      => status == 'standby';
  bool get isReady        => status == 'ready';
}
