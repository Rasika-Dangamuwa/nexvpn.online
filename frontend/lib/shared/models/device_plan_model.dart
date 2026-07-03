class DevicePlanModel {
  final int id;
  final String name;
  final double price;
  final int durationDays;
  final String? description;
  final bool isActive;

  final String category;
  final String? provider;
  final String activationType;

  // VLESS config
  final String? host;
  final int? port;
  final String? protocol;
  final String? network;
  final String? path;
  final bool? tls;
  final String? sni;
  final int? alterId;
  final String? region;

  const DevicePlanModel({
    required this.id,
    required this.name,
    required this.price,
    required this.durationDays,
    this.description,
    this.isActive = true,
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
  bool get isAuto => activationType.toLowerCase() == 'auto';

  factory DevicePlanModel.fromJson(Map<String, dynamic> json) => DevicePlanModel(
        id: json['id'] as int,
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        durationDays: json['duration_days'] as int,
        description: json['description'] as String?,
        isActive: json['is_active'] as bool? ?? true,
        category: json['category'] as String? ?? 'GENERAL',
        provider: json['provider'] as String?,
        activationType: json['activation_type'] as String? ?? 'auto',
        host: json['host'] as String?,
        port: json['port'] as int?,
        protocol: json['protocol'] as String?,
        network: json['network'] as String?,
        path: json['path'] as String?,
        tls: json['tls'] as bool?,
        sni: json['sni'] as String?,
        alterId: json['alter_id'] as int?,
        region: json['region'] as String?,
      );
}
