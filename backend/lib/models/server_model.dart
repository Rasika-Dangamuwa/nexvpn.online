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
  final DateTime createdAt;
  final DateTime updatedAt;

  // Multi-server fields
  final String? subdomain;
  final String status; // pending | provisioning | ready | failed | standby
  final String? provisionError;
  final String? realityPubKey;
  final String? realityPrvKey; // never sent to clients
  final String? realityShortId;
  final String realityDest;
  final int xrayPort;
  final bool isLocal;

  // Computed (from JOIN)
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
    required this.createdAt,
    required this.updatedAt,
    this.subdomain,
    this.status = 'ready',
    this.provisionError,
    this.realityPubKey,
    this.realityPrvKey,
    this.realityShortId,
    this.realityDest = 'www.microsoft.com:443',
    this.xrayPort = 8443,
    this.isLocal = false,
    this.deviceCount = 0,
  });

  bool get hasReality => realityPubKey != null && realityShortId != null;
  String get realitySni => realityDest.split(':').first;

  factory ServerModel.fromRow(Map<String, dynamic> row) => ServerModel(
        id: row['id'] as int,
        name: row['name'] as String,
        region: row['region'] as String,
        host: row['host'] as String,
        port: row['port'] as int,
        protocol: row['protocol'] as String,
        network: row['network'] as String,
        path: row['path'] as String,
        tls: row['tls'] as bool,
        sni: row['sni'] as String?,
        alterId: row['alter_id'] as int,
        planRequired: row['plan_required'] as String?,
        isActive: row['is_active'] as bool,
        createdAt: row['created_at'] as DateTime,
        updatedAt: row['updated_at'] as DateTime,
        subdomain: row['subdomain'] as String?,
        status: row['status'] as String? ?? 'ready',
        provisionError: row['provision_error'] as String?,
        realityPubKey: row['reality_pub_key'] as String?,
        realityPrvKey: row['reality_prv_key'] as String?,
        realityShortId: row['reality_short_id'] as String?,
        realityDest: row['reality_dest'] as String? ?? 'www.microsoft.com:443',
        xrayPort: row['xray_port'] as int? ?? 8443,
        isLocal: row['is_local'] as bool? ?? false,
        deviceCount: (row['device_count'] as int?) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'region': region,
        'host': host,
        'port': port,
        'protocol': protocol,
        'network': network,
        'path': path,
        'tls': tls,
        'sni': sni,
        'alter_id': alterId,
        'plan_required': planRequired,
        'is_active': isActive,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'subdomain': subdomain,
        'status': status,
        'provision_error': provisionError,
        'reality_pub_key': realityPubKey,
        // realityPrvKey is intentionally excluded — never send to clients
        'reality_short_id': realityShortId,
        'reality_dest': realityDest,
        'xray_port': xrayPort,
        'is_local': isLocal,
        'device_count': deviceCount,
        'has_reality': hasReality,
      };
}
