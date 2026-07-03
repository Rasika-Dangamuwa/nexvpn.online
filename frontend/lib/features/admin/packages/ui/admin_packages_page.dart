import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/widgets/nx_card.dart';

final _plansProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ApiClient.instance.get(ApiEndpoints.adminDevicePlans);
  final list = res.data['data'] as List;
  return list.cast<Map<String, dynamic>>();
});

final _serversProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ApiClient.instance.get(ApiEndpoints.adminServers);
  final list = res.data['data'] as List;
  return list.cast<Map<String, dynamic>>();
});

class AdminPackagesPage extends ConsumerWidget {
  const AdminPackagesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(_plansProvider);

    ref.watch(_serversProvider); // pre-load servers
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Packages'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('New Package'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent2,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _showPlanDialog(context, ref, null),
            ),
          ),
        ],
      ),
      body: plansAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.red))),
        data: (plans) {
          if (plans.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 48, color: AppColors.text3),
                  const SizedBox(height: 12),
                  const Text('No packages yet', style: TextStyle(fontSize: 16, color: AppColors.text2)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Create First Package'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent2,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _showPlanDialog(context, ref, null),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: plans.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _PlanCard(
              plan: plans[i],
              onEdit: () => _showPlanDialog(context, ref, plans[i]),
              onToggle: () => _toggleActive(context, ref, plans[i]),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showPlanDialog(
      BuildContext context, WidgetRef ref, Map<String, dynamic>? existing) async {
    final servers = ref.read(_serversProvider).valueOrNull ?? [];
    await showDialog(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => _PlanDialog(existing: existing, servers: servers),
    );
    ref.invalidate(_plansProvider);
  }

  Future<void> _toggleActive(
      BuildContext context, WidgetRef ref, Map<String, dynamic> plan) async {
    final id = plan['id'] as int;
    final isActive = plan['is_active'] as bool;
    try {
      await ApiClient.instance.patch(
        ApiEndpoints.adminDevicePlanById(id),
        data: {'is_active': !isActive},
      );
      ref.invalidate(_plansProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
}

// ── Plan card ─────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final Map<String, dynamic> plan;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  const _PlanCard({required this.plan, required this.onEdit, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final isActive = plan['is_active'] as bool? ?? true;
    final price = double.tryParse(plan['price'].toString()) ?? 0.0;
    final host = plan['host'] as String?;
    final sni = plan['sni'] as String?;
    final port = plan['port'];
    final region = plan['region'] as String?;
    final serverName = plan['server_name'] as String?;

    return NxCard(
      padding: const EdgeInsets.all(16),
      borderColor: isActive ? null : AppColors.border,
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(right: 14),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? AppColors.green : AppColors.text3,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      plan['name'] as String,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isActive ? AppColors.text : AppColors.text3,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!isActive)
                      _Tag('INACTIVE', AppColors.text3),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _Tag('LKR ${price.toStringAsFixed(0)}', AppColors.accent2),
                    _Tag('${plan['duration_days']} days', AppColors.text3),
                    if (plan['category'] != null && plan['category'] != 'GENERAL')
                      _Tag(plan['category'] as String, AppColors.accent2),
                    if (plan['provider'] != null && (plan['provider'] as String).isNotEmpty)
                      _Tag(plan['provider'] as String, const Color(0xFF22B8D3)),
                    if ((plan['activation_type'] as String?) == 'manual')
                      _Tag('Manual', AppColors.amber)
                    else
                      _Tag('Auto', AppColors.green),
                    if (region != null) _Tag(region.toUpperCase(), AppColors.text3),
                    if (host != null) _Tag(host, AppColors.text3),
                    if (port != null) _Tag(':$port', AppColors.text3),
                    if (sni != null && sni.isNotEmpty)
                      _Tag('SNI: $sni', const Color(0xFF22B8D3)),
                    if (serverName != null)
                      _Tag(serverName, AppColors.accent),
                  ],
                ),
                if (plan['description'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    plan['description'] as String,
                    style: const TextStyle(fontSize: 11, color: AppColors.text3,
                        fontFamily: 'Inter'),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                color: AppColors.text2,
                tooltip: 'Edit',
                onPressed: onEdit,
              ),
              IconButton(
                icon: Icon(
                  isActive ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 18,
                ),
                color: isActive ? AppColors.amber : AppColors.green,
                tooltip: isActive ? 'Deactivate' : 'Activate',
                onPressed: onToggle,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  const _Tag(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
      );
}

// ── Create / Edit dialog ──────────────────────────────────────────────────────

class _PlanDialog extends StatefulWidget {
  final Map<String, dynamic>? existing;
  final List<Map<String, dynamic>> servers;
  const _PlanDialog({this.existing, required this.servers});

  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

const _kCategories = ['GENERAL', 'ROUTER', 'SIM', 'TEST', 'ROUTER-USA'];

class _PlanDialogState extends State<_PlanDialog> {
  final _formKey = GlobalKey<FormState>();

  // Pricing
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _days;
  late final TextEditingController _desc;
  bool _isActive = true;

  // Plan metadata
  String _category = 'GENERAL';
  int? _selectedServerId;
  late final TextEditingController _provider;
  bool _isAuto = true;

  // VLESS
  late final TextEditingController _host;
  late final TextEditingController _port;
  late final TextEditingController _protocol;
  late final TextEditingController _network;
  late final TextEditingController _path;
  late final TextEditingController _sni;
  late final TextEditingController _alterId;
  late final TextEditingController _region;
  bool _tls = true;

  bool _saving = false;
  bool get isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name     = TextEditingController(text: e?['name'] as String? ?? '');
    _price    = TextEditingController(
        text: e != null ? (double.tryParse(e['price'].toString())?.toStringAsFixed(0) ?? '') : '');
    _days     = TextEditingController(text: e?['duration_days']?.toString() ?? '30');
    _desc     = TextEditingController(text: e?['description'] as String? ?? '');
    _isActive = e?['is_active'] as bool? ?? true;

    final cat = e?['category'] as String? ?? 'GENERAL';
    _category = _kCategories.contains(cat) ? cat : 'GENERAL';
    _selectedServerId = e?['server_id'] as int?;
    _provider = TextEditingController(text: e?['provider'] as String? ?? '');
    _isAuto   = (e?['activation_type'] as String? ?? 'auto').toLowerCase() == 'auto';

    _host     = TextEditingController(text: e?['host'] as String? ?? '');
    _port     = TextEditingController(text: e?['port']?.toString() ?? '443');
    _protocol = TextEditingController(text: e?['protocol'] as String? ?? 'vless');
    _network  = TextEditingController(text: e?['network'] as String? ?? 'ws');
    _path     = TextEditingController(text: e?['path'] as String? ?? '/ws');
    _sni      = TextEditingController(text: e?['sni'] as String? ?? '');
    _alterId  = TextEditingController(text: e?['alter_id']?.toString() ?? '0');
    _region   = TextEditingController(text: e?['region'] as String? ?? 'sg');
    _tls      = e?['tls'] as bool? ?? true;
  }

  @override
  void dispose() {
    for (final c in [_name, _price, _days, _desc, _provider, _host, _port,
        _protocol, _network, _path, _sni, _alterId, _region]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final body = {
        'name': _name.text.trim(),
        'price': double.parse(_price.text.trim()),
        'duration_days': int.parse(_days.text.trim()),
        'description': _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        'is_active': _isActive,
        'server_id': _selectedServerId,
        'category': _category,
        'provider': _provider.text.trim().isEmpty ? null : _provider.text.trim().toUpperCase(),
        'activation_type': _isAuto ? 'auto' : 'manual',
        'host': _host.text.trim(),
        'port': int.tryParse(_port.text.trim()) ?? 443,
        'protocol': _protocol.text.trim(),
        'network': _network.text.trim(),
        'path': _path.text.trim(),
        'tls': _tls,
        'sni': _sni.text.trim().isEmpty ? null : _sni.text.trim(),
        'alter_id': int.tryParse(_alterId.text.trim()) ?? 0,
        'region': _region.text.trim(),
      };

      if (isEdit) {
        final id = widget.existing!['id'] as int;
        await ApiClient.instance.patch(ApiEndpoints.adminDevicePlanById(id), data: body);
      } else {
        await ApiClient.instance.post(ApiEndpoints.adminDevicePlans, data: body);
      }

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Text(isEdit ? 'Edit Package' : 'New Package',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Pricing ────────────────────────────────────────────
                  _sectionLabel('Pricing'),
                  const SizedBox(height: 10),
                  _Field(label: 'Package Name *', ctrl: _name, hint: '1 Month Basic',
                      validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: _Field(
                        label: 'Price (LKR) *', ctrl: _price, hint: '300',
                        type: TextInputType.number,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if (double.tryParse(v.trim()) == null) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Field(
                        label: 'Duration (days) *', ctrl: _days, hint: '30',
                        type: TextInputType.number,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if (int.tryParse(v.trim()) == null) return 'Integer';
                          return null;
                        },
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  _Field(label: 'Description (optional)', ctrl: _desc,
                      hint: '1-month access — Singapore server', maxLines: 2),
                  const SizedBox(height: 14),

                  // Active toggle
                  Row(children: [
                    Switch(value: _isActive, onChanged: (v) => setState(() => _isActive = v),
                        activeColor: AppColors.green),
                    const SizedBox(width: 8),
                    Text(_isActive ? 'Active (visible in store)' : 'Inactive (hidden)',
                        style: TextStyle(fontSize: 13,
                            color: _isActive ? AppColors.green : AppColors.text3)),
                  ]),
                  const SizedBox(height: 20),

                  // ── Server ────────────────────────────────────────────
                  _sectionLabel('Server'),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Server *',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                              color: AppColors.text3)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int?>(
                        value: _selectedServerId,
                        onChanged: (v) => setState(() => _selectedServerId = v),
                        dropdownColor: AppColors.surface,
                        style: const TextStyle(fontSize: 13, color: AppColors.text),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.bg3,
                          hintText: 'Select server',
                          hintStyle: const TextStyle(color: AppColors.text3),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppColors.border)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppColors.border)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppColors.accent2, width: 1.5)),
                        ),
                        validator: (v) => v == null ? 'Select a server' : null,
                        items: widget.servers.map((s) {
                          return DropdownMenuItem<int?>(
                            value: s['id'] as int?,
                            child: Text(s['name'] as String? ?? 'Server ${s['id']}',
                                style: const TextStyle(fontSize: 13)),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Plan Type ─────────────────────────────────────────
                  _sectionLabel('Plan Type'),
                  const SizedBox(height: 10),

                  // Category + Provider
                  Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Category',
                              style: TextStyle(fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.text3)),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: _category,
                            onChanged: (v) => setState(() => _category = v!),
                            dropdownColor: AppColors.surface,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.text),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.bg3,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                      color: AppColors.border)),
                              enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                      color: AppColors.border)),
                              focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                      color: AppColors.accent2, width: 1.5)),
                            ),
                            items: _kCategories
                                .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c,
                                        style: const TextStyle(
                                            fontSize: 13))))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Field(
                        label: 'Provider (optional)',
                        ctrl: _provider,
                        hint: 'AIRTEL, HUTCH...',
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),

                  // Activation type
                  Row(
                    children: [
                      const Text('Activation:',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.text2)),
                      const SizedBox(width: 12),
                      _TypeChip(
                        label: 'Auto',
                        icon: Icons.flash_on_rounded,
                        active: _isAuto,
                        color: AppColors.green,
                        onTap: () => setState(() => _isAuto = true),
                      ),
                      const SizedBox(width: 8),
                      _TypeChip(
                        label: 'Manual',
                        icon: Icons.touch_app_rounded,
                        active: !_isAuto,
                        color: AppColors.amber,
                        onTap: () => setState(() => _isAuto = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── VLESS / Server Config ──────────────────────────────
                  _sectionLabel('VLESS Server Config'),
                  const SizedBox(height: 10),

                  // Host + Port
                  Row(children: [
                    Expanded(
                      flex: 3,
                      child: _Field(
                        label: 'Host / IP *', ctrl: _host, hint: 'sg.nexvpn.online',
                        validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: _Field(
                        label: 'Port', ctrl: _port, hint: '443',
                        type: TextInputType.number,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),

                  // SNI
                  _Field(label: 'REALITY SNI (camouflage domain)', ctrl: _sni, hint: 'youtube.com  /  zoom.us  /  www.microsoft.com'),
                  const SizedBox(height: 10),

                  // Protocol + Network
                  Row(children: [
                    Expanded(
                      child: _Field(label: 'Protocol', ctrl: _protocol, hint: 'vless'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Field(label: 'Network', ctrl: _network, hint: 'ws'),
                    ),
                  ]),
                  const SizedBox(height: 10),

                  // Path + AlterID
                  Row(children: [
                    Expanded(
                      flex: 3,
                      child: _Field(label: 'WebSocket Path', ctrl: _path, hint: '/ws'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: _Field(label: 'Alter ID', ctrl: _alterId, hint: '0',
                          type: TextInputType.number),
                    ),
                  ]),
                  const SizedBox(height: 10),

                  // Region + TLS
                  Row(children: [
                    Expanded(
                      child: _Field(label: 'Region', ctrl: _region, hint: 'sg'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('TLS', style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600,
                              color: AppColors.text3)),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => setState(() => _tls = !_tls),
                            child: Container(
                              height: 42,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: AppColors.bg3,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Switch(value: _tls, onChanged: (v) => setState(() => _tls = v),
                                      activeColor: AppColors.green,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                  Text(_tls ? 'TLS' : 'none',
                                      style: TextStyle(fontSize: 13,
                                          color: _tls ? AppColors.green : AppColors.text3)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 24),

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent2,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(height: 18, width: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(isEdit ? 'Save Changes' : 'Create Package',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _sectionLabel(String text) => Row(children: [
        Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        const Expanded(child: Divider(color: AppColors.border)),
      ]);
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final String hint;
  final TextInputType? type;
  final String? Function(String?)? validator;
  final int maxLines;

  const _Field({
    required this.label,
    required this.ctrl,
    required this.hint,
    this.type,
    this.validator,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text3)),
          const SizedBox(height: 6),
          TextFormField(
            controller: ctrl,
            keyboardType: type,
            maxLines: maxLines,
            validator: validator,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: AppColors.text3, fontFamily: 'Inter'),
              filled: true,
              fillColor: AppColors.bg3,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.accent2, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.red),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ],
      );
}

class _TypeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: active ? color : AppColors.bg3,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
                color: active ? color : AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 13,
                  color: active ? Colors.white : AppColors.text3),
              const SizedBox(width: 5),
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppColors.text3)),
            ],
          ),
        ),
      );
}
