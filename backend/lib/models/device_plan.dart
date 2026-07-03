class DevicePlan {
  final int id;
  final String name;
  final double price;
  final int durationDays;
  final String? description;
  final bool isActive;

  final String category;
  final String? provider;
  final String activationType;

  final int? serverId;
  final String? serverName;

  // VLESS / server config (nullable for legacy plans)
  final String? host;
  final int? port;
  final String? protocol;
  final String? network;
  final String? path;
  final bool? tls;
  final String? sni;
  final int? alterId;
  final String? region;

  const DevicePlan({
    required this.id,
    required this.name,
    required this.price,
    required this.durationDays,
    this.description,
    required this.isActive,
    this.serverId,
    this.serverName,
    this.category = 'GENERAL',
    this.provider,
    this.activationType = 'auto',
    this.host,
    this.port,
    this.protocol,
    this.network,
    this.path,
    this.tls,
    this.sni,
    this.alterId,
    this.region,
  });

  bool get hasVlessConfig => host != null && host!.isNotEmpty;

  factory DevicePlan.fromRow(Map<String, dynamic> row) => DevicePlan(
        id: row['id'] as int,
        name: row['name'] as String,
        price: double.parse(row['price'].toString()),
        durationDays: row['duration_days'] as int,
        description: row['description'] as String?,
        isActive: row['is_active'] as bool,
        serverId: row['server_id'] as int?,
        serverName: row['server_name'] as String?,
        category: row['category'] as String? ?? 'GENERAL',
        provider: row['provider'] as String?,
        activationType: row['activation_type'] as String? ?? 'auto',
        host: row['host'] as String?,
        port: row['port'] as int?,
        protocol: row['protocol'] as String?,
        network: row['network'] as String?,
        path: row['path'] as String?,
        tls: row['tls'] as bool?,
        sni: row['sni'] as String?,
        alterId: row['alter_id'] as int?,
        region: row['region'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'duration_days': durationDays,
        'description': description,
        'is_active': isActive,
        'server_id': serverId,
        'server_name': serverName,
        'category': category,
        'provider': provider,
        'activation_type': activationType,
        'host': host,
        'port': port,
        'protocol': protocol,
        'network': network,
        'path': path,
        'tls': tls,
        'sni': sni,
        'alter_id': alterId,
        'region': region,
      };
}
