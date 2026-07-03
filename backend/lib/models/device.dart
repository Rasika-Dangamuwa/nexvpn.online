class Device {
  final String id;
  final String userId;
  final int serverId;
  final String name;
  final String uuid;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Subscription
  final DateTime? subscriptionExpiresAt;
  final String paymentStatus; // 'none' | 'pending' | 'confirmed' | 'rejected'

  // Activity tracking
  final DateTime? lastSeenAt;
  final String? lastClientIp;
  final int connectionCount;
  final bool isShared;
  final int uniqueIpCount;
  final List<String> uniqueIps;

  // Joined fields (optional)
  final String? serverName;
  final String? serverRegion;
  final String? serverHost;
  final int? serverPort;
  final String? serverProtocol;
  final String? serverNetwork;
  final String? serverPath;
  final bool? serverTls;
  final String? serverSni;
  final String? serverSubdomain;
  final String? serverRealityPubKey;
  final String? serverRealityShortId;
  final String? serverRealityDest;
  final int? serverXrayPort;
  final String? userEmail;
  final String? userName;

  // Plan info (from latest payment)
  final int? planId;
  final String? planName;
  final String? planCategory;
  final String? planProvider;
  final String? planSni;

  const Device({
    required this.id,
    required this.userId,
    required this.serverId,
    required this.name,
    required this.uuid,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.subscriptionExpiresAt,
    this.paymentStatus = 'none',
    this.lastSeenAt,
    this.lastClientIp,
    this.connectionCount = 0,
    this.isShared = false,
    this.uniqueIpCount = 0,
    this.uniqueIps = const [],
    this.serverName,
    this.serverRegion,
    this.serverHost,
    this.serverPort,
    this.serverProtocol,
    this.serverNetwork,
    this.serverPath,
    this.serverTls,
    this.serverSni,
    this.serverSubdomain,
    this.serverRealityPubKey,
    this.serverRealityShortId,
    this.serverRealityDest,
    this.serverXrayPort,
    this.userEmail,
    this.userName,
    this.planId,
    this.planName,
    this.planCategory,
    this.planProvider,
    this.planSni,
  });

  factory Device.fromRow(Map<String, dynamic> row) => Device(
        id: row['id'].toString(),
        userId: row['user_id'].toString(),
        serverId: row['server_id'] as int,
        name: row['name'] as String,
        uuid: row['uuid'].toString(),
        isActive: row['is_active'] as bool,
        createdAt: row['created_at'] as DateTime,
        updatedAt: row['updated_at'] as DateTime,
        subscriptionExpiresAt: row['subscription_expires_at'] as DateTime?,
        paymentStatus: row['payment_status'] as String? ?? 'none',
        lastSeenAt: row['last_seen_at'] as DateTime?,
        lastClientIp: row['last_client_ip'] as String?,
        connectionCount: (row['connection_count'] as int?) ?? 0,
        isShared: row['is_shared'] as bool? ?? false,
        uniqueIpCount: (row['unique_ip_count'] as int?) ?? 0,
        uniqueIps: (row['unique_ips'] as List?)?.cast<String>() ?? [],
        serverName: row['server_name'] as String?,
        serverRegion: row['server_region'] as String?,
        serverHost: row['server_host'] as String?,
        serverPort: row['server_port'] as int?,
        serverProtocol: row['server_protocol'] as String?,
        serverNetwork: row['server_network'] as String?,
        serverPath: row['server_path'] as String?,
        serverTls: row['server_tls'] as bool?,
        serverSni: row['server_sni'] as String?,
        serverSubdomain: row['server_subdomain'] as String?,
        serverRealityPubKey: row['server_reality_pub_key'] as String?,
        serverRealityShortId: row['server_reality_short_id'] as String?,
        serverRealityDest: row['server_reality_dest'] as String?,
        serverXrayPort: row['server_xray_port'] as int?,
        userEmail: row['user_email'] as String?,
        userName: row['user_name'] as String?,
        planId: row['plan_id'] as int?,
        planName: row['plan_name'] as String?,
        planCategory: row['plan_category'] as String?,
        planProvider: row['plan_provider'] as String?,
        planSni: row['plan_sni'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'server_id': serverId,
        'name': name,
        'uuid': uuid,
        'is_active': isActive,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'subscription_expires_at': subscriptionExpiresAt?.toIso8601String(),
        'payment_status': paymentStatus,
        'last_seen_at': lastSeenAt?.toIso8601String(),
        'last_client_ip': lastClientIp,
        'connection_count': connectionCount,
        'is_shared': isShared,
        'unique_ip_count': uniqueIpCount,
        'unique_ips': uniqueIps,
        'server_name': serverName,
        'server_region': serverRegion,
        'server_host': serverHost,
        'server_port': serverPort,
        'server_protocol': serverProtocol,
        'server_network': serverNetwork,
        'server_path': serverPath,
        'server_tls': serverTls,
        'server_sni': serverSni,
        'server_subdomain': serverSubdomain,
        'server_reality_pub_key': serverRealityPubKey,
        'server_reality_short_id': serverRealityShortId,
        'server_reality_dest': serverRealityDest,
        'server_xray_port': serverXrayPort,
        'user_email': userEmail,
        'user_name': userName,
        'plan_id': planId,
        'plan_name': planName,
        'plan_category': planCategory,
        'plan_provider': planProvider,
        'plan_sni': planSni,
      };
}
