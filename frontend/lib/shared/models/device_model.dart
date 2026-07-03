class DeviceModel {
  final String id;
  final String userId;
  final int serverId;
  final String name;
  final String uuid;
  final bool isActive;
  final DateTime createdAt;
  final String? serverName;
  final String? serverRegion;
  final String? serverHost;
  final int? serverPort;
  final String? serverProtocol;
  final String? serverNetwork;
  final String? serverPath;
  final bool? serverTls;
  final String? serverSni;
  final String? userEmail;
  final String? userName;
  final DateTime? lastSeenAt;
  final String? lastClientIp;
  final int connectionCount;
  final bool isShared;
  final int uniqueIpCount;
  final List<String> uniqueIps;
  final DateTime? subscriptionExpiresAt;
  final String paymentStatus;

  // Plan info (from latest payment)
  final int? planId;
  final String? planName;
  final String? planCategory;
  final String? planProvider;

  const DeviceModel({
    required this.id,
    required this.userId,
    required this.serverId,
    required this.name,
    required this.uuid,
    required this.isActive,
    required this.createdAt,
    this.lastSeenAt,
    this.lastClientIp,
    this.connectionCount = 0,
    this.isShared = false,
    this.uniqueIpCount = 0,
    this.uniqueIps = const [],
    this.subscriptionExpiresAt,
    this.paymentStatus = 'none',
    this.serverName,
    this.serverRegion,
    this.serverHost,
    this.serverPort,
    this.serverProtocol,
    this.serverNetwork,
    this.serverPath,
    this.serverTls,
    this.serverSni,
    this.userEmail,
    this.userName,
    this.planId,
    this.planName,
    this.planCategory,
    this.planProvider,
  });

  bool get isExpired {
    if (subscriptionExpiresAt == null) return false;
    return subscriptionExpiresAt!.isBefore(DateTime.now().toUtc());
  }

  bool get subscriptionActive => paymentStatus == 'confirmed' && !isExpired;

  String get serverFlag => serverRegion == 'us' ? '🇺🇸' : '🇸🇬';
  String get serverLabel => serverRegion == 'us' ? 'USA' : 'Singapore';

  String get lastSeenLabel {
    if (lastSeenAt == null) return 'Never';
    final diff = DateTime.now().toUtc().difference(lastSeenAt!.toUtc());
    if (diff.inMinutes < 2) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${(diff.inDays / 7).floor()}w ago';
  }

  bool get isOnline {
    if (lastSeenAt == null) return false;
    return DateTime.now().toUtc().difference(lastSeenAt!.toUtc()).inMinutes < 10;
  }

  // Constructs VLESS link from device fields — no extra API call needed
  String? get vlessLink {
    if (serverHost == null || uuid.isEmpty) return null;
    final host = serverHost!;
    final port = serverPort ?? 443;
    final security = (serverTls == true) ? 'tls' : 'none';
    final sni = serverSni ?? host;
    final network = serverNetwork ?? 'ws';
    final path = Uri.encodeComponent(serverPath ?? '/ws');
    final tag = Uri.encodeComponent(name);
    return 'vless://$uuid@$host:$port?encryption=none&security=$security'
        '&sni=$sni&type=$network&path=$path#$tag';
  }

  factory DeviceModel.fromJson(Map<String, dynamic> json) => DeviceModel(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        serverId: json['server_id'] as int,
        name: json['name'] as String,
        uuid: json['uuid'] as String,
        isActive: json['is_active'] as bool? ?? true,
        createdAt: DateTime.parse(json['created_at'] as String),
        lastSeenAt: json['last_seen_at'] != null
            ? DateTime.parse(json['last_seen_at'] as String)
            : null,
        lastClientIp: json['last_client_ip'] as String?,
        connectionCount: (json['connection_count'] as int?) ?? 0,
        isShared: json['is_shared'] as bool? ?? false,
        uniqueIpCount: (json['unique_ip_count'] as int?) ?? 0,
        uniqueIps: (json['unique_ips'] as List?)?.map((e) => e as String).toList() ?? [],
        subscriptionExpiresAt: json['subscription_expires_at'] != null
            ? DateTime.parse(json['subscription_expires_at'] as String)
            : null,
        paymentStatus: json['payment_status'] as String? ?? 'none',
        serverName: json['server_name'] as String?,
        serverRegion: json['server_region'] as String?,
        serverHost: json['server_host'] as String?,
        serverPort: json['server_port'] as int?,
        serverProtocol: json['server_protocol'] as String?,
        serverNetwork: json['server_network'] as String?,
        serverPath: json['server_path'] as String?,
        serverTls: json['server_tls'] as bool?,
        serverSni: json['server_sni'] as String?,
        userEmail: json['user_email'] as String?,
        userName: json['user_name'] as String?,
        planId: json['plan_id'] as int?,
        planName: json['plan_name'] as String?,
        planCategory: json['plan_category'] as String?,
        planProvider: json['plan_provider'] as String?,
      );
}
