import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/server_model.dart';
import '../../../../shared/widgets/nx_card.dart';

final adminServersProvider = FutureProvider<List<ServerModel>>((ref) async {
  final res = await ApiClient.instance.get(ApiEndpoints.adminServers);
  final list = res.data['data'] as List;
  return list.map((e) => ServerModel.fromJson(e as Map<String, dynamic>)).toList();
});

class AdminServersPage extends ConsumerStatefulWidget {
  const AdminServersPage({super.key});
  @override
  ConsumerState<AdminServersPage> createState() => _AdminServersPageState();
}

class _AdminServersPageState extends ConsumerState<AdminServersPage> {
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    // Poll every 5 s while any server is provisioning
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      final servers = ref.read(adminServersProvider).valueOrNull ?? [];
      if (servers.any((s) => s.isProvisioning)) {
        ref.refresh(adminServersProvider);
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final serversAsync = ref.watch(adminServersProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Servers'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Server'),
              onPressed: () => _showServerDialog(context, null),
            ),
          ),
        ],
      ),
      body: serversAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.red))),
        data: (servers) {
          if (servers.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.dns_outlined, size: 48, color: AppColors.text3),
                  const SizedBox(height: 12),
                  const Text('No servers yet', style: TextStyle(color: AppColors.text2)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add First Server'),
                    onPressed: () => _showServerDialog(context, null),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: servers.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _ServerCard(
              server: servers[i],
              allServers: servers,
              onRefresh: () => ref.refresh(adminServersProvider),
              onEdit: () => _showServerDialog(context, servers[i]),
            ),
          );
        },
      ),
    );
  }

  void _showServerDialog(BuildContext context, ServerModel? server) {
    showDialog(
      context: context,
      useRootNavigator: false,
      builder: (_) => _ServerDialog(
        server: server,
        onSaved: () => ref.refresh(adminServersProvider),
      ),
    );
  }
}

// ── Server card ──────────────────────────────────────────────────────────────

class _ServerCard extends ConsumerWidget {
  final ServerModel server;
  final List<ServerModel> allServers;
  final VoidCallback onRefresh;
  final VoidCallback onEdit;
  const _ServerCard({
    required this.server,
    required this.allServers,
    required this.onRefresh,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = server;
    return NxCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.flag, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(s.name,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(width: 8),
                        _StatusBadge(s.status),
                        if (s.isLocal) ...[
                          const SizedBox(width: 6),
                          _tag('LOCAL', AppColors.accent2),
                        ],
                        if (s.isStandby) ...[
                          const SizedBox(width: 6),
                          _tag('STANDBY', AppColors.amber),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    if (s.subdomain != null)
                      Text('${s.subdomain}.nexvpn.online',
                          style: const TextStyle(fontSize: 12, color: AppColors.accent, fontFamily: 'monospace')),
                    Text(s.host,
                        style: const TextStyle(fontSize: 11, color: AppColors.text3, fontFamily: 'monospace')),
                  ],
                ),
              ),
              // Action buttons
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      _ActionBtn(Icons.edit_outlined, AppColors.text2, onEdit),
                      const SizedBox(width: 6),
                      if (!s.isLocal)
                        _ActionBtn(Icons.delete_outline, AppColors.red,
                            () => _confirmDelete(context, ref, s)),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Error message
          if (s.isFailed && s.provisionError != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.red.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.red.withOpacity(0.25)),
              ),
              child: Text(s.provisionError!,
                  style: const TextStyle(fontSize: 11, color: AppColors.red, fontFamily: 'monospace')),
            ),
          ],

          // Provisioning progress
          if (s.isProvisioning) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const SizedBox(width: 14, height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.amber)),
                const SizedBox(width: 10),
                const Text('Setting up server…',
                    style: TextStyle(fontSize: 12, color: AppColors.amber)),
              ],
            ),
          ],

          if (s.isReady) ...[
            const SizedBox(height: 12),
            // Info grid
            Wrap(
              spacing: 20,
              runSpacing: 6,
              children: [
                _InfoChip('Devices', '${s.deviceCount}', Icons.devices_rounded),
                _InfoChip('Port', '${s.port}', Icons.lan_rounded),
                _InfoChip('Protocol', s.protocol.toUpperCase(), Icons.vpn_lock_rounded),
                if (s.hasReality)
                  _InfoChip('REALITY', 'Port ${s.xrayPort}', Icons.security_rounded,
                      color: AppColors.accent2),
              ],
            ),
            const SizedBox(height: 12),
            // Action buttons row
            Row(
              children: [
                _SmallBtn('Move Devices', Icons.swap_horiz_rounded, AppColors.accent,
                    () => _showMoveDialog(context, ref, s)),
                const SizedBox(width: 8),
                _SmallBtn('Sync Xray', Icons.sync_rounded, AppColors.text2,
                    () => _syncServer(context, s.id)),
                if (s.isFailed || !s.hasReality) ...[
                  const SizedBox(width: 8),
                  _SmallBtn('Provision', Icons.rocket_launch_rounded, AppColors.amber,
                      () => _showProvisionDialog(context, ref, s.id)),
                ],
              ],
            ),
          ],

          if (s.isFailed) ...[
            const SizedBox(height: 10),
            _SmallBtn('Retry Provisioning', Icons.refresh_rounded, AppColors.red,
                () => _showProvisionDialog(context, ref, s.id)),
          ],
        ],
      ),
    );
  }

  Future<void> _syncServer(BuildContext context, int id) async {
    try {
      await ApiClient.instance.post(ApiEndpoints.adminServerSync(id));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Xray sync started')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Sync failed: $e'), backgroundColor: AppColors.red));
      }
    }
  }

  void _showProvisionDialog(BuildContext context, WidgetRef ref, int serverId) {
    showDialog(
      context: context,
      useRootNavigator: false,
      builder: (_) => _ProvisionDialog(
        serverId: serverId,
        onStarted: onRefresh,
      ),
    );
  }

  void _showMoveDialog(BuildContext context, WidgetRef ref, ServerModel from) {
    final targets = allServers.where((s) => s.id != from.id && s.isReady).toList();
    if (targets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No other ready servers to move devices to.')));
      return;
    }
    showDialog(
      context: context,
      useRootNavigator: false,
      builder: (_) => _MoveDevicesDialog(
        from: from,
        targets: targets,
        onMoved: onRefresh,
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, ServerModel s) async {
    final ok = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dlg) => AlertDialog(
        title: const Text('Delete server?'),
        content: Text(
            s.deviceCount > 0
                ? 'This server has ${s.deviceCount} device(s). Move them first.'
                : 'This server will be removed from the system.',
            style: const TextStyle(fontFamily: 'Inter')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dlg, false), child: const Text('Cancel')),
          if (s.deviceCount == 0)
            TextButton(
                onPressed: () => Navigator.pop(dlg, true),
                child: const Text('Delete', style: TextStyle(color: AppColors.red))),
        ],
      ),
    );
    if (ok == true) {
      await ApiClient.instance.delete(ApiEndpoints.adminServerById(s.id));
      onRefresh();
    }
  }

  Widget _tag(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(label,
            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5)),
      );
}

// ── Shared small widgets ─────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge(this.status);

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;
    switch (status) {
      case 'ready':        color = AppColors.green;  label = 'Ready';
      case 'provisioning': color = AppColors.amber;  label = 'Provisioning…';
      case 'pending':      color = AppColors.amber;  label = 'Pending';
      case 'failed':       color = AppColors.red;    label = 'Failed';
      case 'standby':      color = AppColors.accent2; label = 'Standby';
      default:             color = AppColors.text3;  label = status;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _InfoChip(this.label, this.value, this.icon, {this.color = AppColors.text2});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text('$label: ', style: const TextStyle(fontSize: 11, color: AppColors.text3)),
          Text(value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ],
      );
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn(this.icon, this.color, this.onTap);

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Icon(icon, size: 18, color: color),
      );
}

class _SmallBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _SmallBtn(this.label, this.icon, this.color, this.onTap);

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withOpacity(0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      );
}

// ── Add / Edit server dialog ─────────────────────────────────────────────────

class _ServerDialog extends StatefulWidget {
  final ServerModel? server;
  final VoidCallback onSaved;
  const _ServerDialog({this.server, required this.onSaved});

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  final _name      = TextEditingController();
  final _host      = TextEditingController();
  final _port      = TextEditingController(text: '443');
  final _path      = TextEditingController(text: '/ws');
  final _sni       = TextEditingController(text: 'zoom.us');
  final _subdomain = TextEditingController();
  final _password  = TextEditingController();
  final _xrayPort  = TextEditingController(text: '8443');
  final _realityDest = TextEditingController(text: 'www.microsoft.com:443');
  String _region   = 'sg';
  bool _tls        = true;
  bool _autoProvision = true;
  bool _saving     = false;

  static const _regions = [
    ('sg', '🇸🇬 Singapore'), ('us', '🇺🇸 USA'), ('uk', '🇬🇧 UK'),
    ('de', '🇩🇪 Germany'),  ('jp', '🇯🇵 Japan'), ('au', '🇦🇺 Australia'),
    ('in', '🇮🇳 India'),    ('my', '🇲🇾 Malaysia'), ('nl', '🇳🇱 Netherlands'),
    ('fr', '🇫🇷 France'),   ('ca', '🇨🇦 Canada'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.server case final s?) {
      _name.text        = s.name;
      _host.text        = s.host;
      _port.text        = '${s.port}';
      _path.text        = s.path;
      _sni.text         = s.sni ?? 'zoom.us';
      _subdomain.text   = s.subdomain ?? '';
      _xrayPort.text    = '${s.xrayPort}';
      _realityDest.text = s.realityDest;
      _region           = s.region;
      _tls              = s.tls;
      _autoProvision    = false;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _host, _port, _path, _sni, _subdomain, _password, _xrayPort, _realityDest]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _host.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      final body = {
        'name':         _name.text.trim(),
        'region':       _region,
        'host':         _host.text.trim(),
        'port':         int.tryParse(_port.text) ?? 443,
        'protocol':     'vless',
        'network':      'ws',
        'path':         _path.text.trim(),
        'tls':          _tls,
        'sni':          _sni.text.trim(),
        'subdomain':    _subdomain.text.trim().isEmpty ? null : _subdomain.text.trim(),
        'xray_port':    int.tryParse(_xrayPort.text) ?? 8443,
        'reality_dest': _realityDest.text.trim(),
        'is_active':    true,
        if (widget.server == null && _autoProvision && _password.text.isNotEmpty)
          'auto_provision': true,
        if (widget.server == null && _autoProvision && _password.text.isNotEmpty)
          'root_password': _password.text,
      };
      if (widget.server == null) {
        await ApiClient.instance.post(ApiEndpoints.adminServers, data: body);
      } else {
        await ApiClient.instance.patch(ApiEndpoints.adminServerById(widget.server!.id), data: body);
      }
      widget.onSaved();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.server != null;
    const inputStyle = TextStyle(fontSize: 13, color: AppColors.text, fontFamily: 'Inter');

    return AlertDialog(
      title: Text(isEdit ? 'Edit Server' : 'Add Server'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isEdit) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.accent.withOpacity(0.2)),
                  ),
                  child: const Text(
                    '⚡ Set the DNS A record for the subdomain BEFORE adding the server.\n'
                    'Example: sg2.nexvpn.online → your droplet IP',
                    style: TextStyle(fontSize: 11, color: AppColors.accent, height: 1.5),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(controller: _name, style: inputStyle,
                  decoration: const InputDecoration(labelText: 'Server name')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: _host, style: inputStyle,
                    decoration: const InputDecoration(labelText: 'IP / Hostname'))),
                const SizedBox(width: 10),
                SizedBox(width: 100, child: TextField(controller: _subdomain, style: inputStyle,
                    decoration: const InputDecoration(labelText: 'Subdomain',
                        hintText: 'sg2', hintStyle: TextStyle(color: AppColors.text3)))),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: _port, style: inputStyle,
                    decoration: const InputDecoration(labelText: 'WS Port'),
                    keyboardType: TextInputType.number)),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: _path, style: inputStyle,
                    decoration: const InputDecoration(labelText: 'WS Path'))),
              ]),
              const SizedBox(height: 10),
              TextField(controller: _sni, style: inputStyle,
                  decoration: const InputDecoration(labelText: 'SNI (WebSocket)')),
              const SizedBox(height: 10),
              const Text('REALITY', style: TextStyle(fontSize: 11, color: AppColors.text3, letterSpacing: 0.5)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: TextField(controller: _realityDest, style: inputStyle,
                    decoration: const InputDecoration(labelText: 'Dest (e.g. www.microsoft.com:443)'))),
                const SizedBox(width: 10),
                SizedBox(width: 100, child: TextField(controller: _xrayPort, style: inputStyle,
                    decoration: const InputDecoration(labelText: 'REALITY Port'),
                    keyboardType: TextInputType.number)),
              ]),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _region,
                dropdownColor: AppColors.surface,
                style: inputStyle,
                decoration: const InputDecoration(labelText: 'Region'),
                items: _regions
                    .map((r) => DropdownMenuItem(value: r.$1, child: Text(r.$2)))
                    .toList(),
                onChanged: (v) => setState(() => _region = v ?? 'sg'),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                value: _tls,
                onChanged: (v) => setState(() => _tls = v),
                title: const Text('TLS on WebSocket', style: TextStyle(fontSize: 13, fontFamily: 'Inter')),
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.accent,
              ),
              if (!isEdit) ...[
                const Divider(),
                SwitchListTile(
                  value: _autoProvision,
                  onChanged: (v) => setState(() => _autoProvision = v),
                  title: const Text('Auto-provision this server',
                      style: TextStyle(fontSize: 13, fontFamily: 'Inter')),
                  subtitle: const Text('SSH in and install Xray + REALITY automatically',
                      style: TextStyle(fontSize: 11, color: AppColors.text3)),
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.accent,
                ),
                if (_autoProvision) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _password,
                    style: inputStyle,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Root password (used once for setup)',
                      helperText: 'Password is not stored after provisioning',
                      helperStyle: TextStyle(fontSize: 10, color: AppColors.text3),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 16, height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(isEdit ? 'Save' : (_autoProvision ? 'Add & Provision' : 'Add')),
        ),
      ],
    );
  }
}

// ── Provision existing server dialog ─────────────────────────────────────────

class _ProvisionDialog extends StatefulWidget {
  final int serverId;
  final VoidCallback onStarted;
  const _ProvisionDialog({required this.serverId, required this.onStarted});

  @override
  State<_ProvisionDialog> createState() => _ProvisionDialogState();
}

class _ProvisionDialogState extends State<_ProvisionDialog> {
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_password.text.isEmpty) return;
    setState(() => _loading = true);
    try {
      await ApiClient.instance.post(
        ApiEndpoints.adminServerProvision(widget.serverId),
        data: {'root_password': _password.text},
      );
      widget.onStarted();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.red));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Provision Server'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter the root password. The system will SSH in and install Xray + REALITY automatically.',
                style: TextStyle(fontSize: 13, color: AppColors.text2, height: 1.5),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _password,
                obscureText: true,
                style: const TextStyle(fontSize: 13, fontFamily: 'Inter'),
                decoration: const InputDecoration(labelText: 'Root password'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: _loading ? null : _start,
            child: _loading
                ? const SizedBox(width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Start Provisioning'),
          ),
        ],
      );
}

// ── Move devices dialog ───────────────────────────────────────────────────────

class _MoveDevicesDialog extends StatefulWidget {
  final ServerModel from;
  final List<ServerModel> targets;
  final VoidCallback onMoved;
  const _MoveDevicesDialog({required this.from, required this.targets, required this.onMoved});

  @override
  State<_MoveDevicesDialog> createState() => _MoveDevicesDialogState();
}

class _MoveDevicesDialogState extends State<_MoveDevicesDialog> {
  late int _selectedId;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.targets.first.id;
  }

  Future<void> _move() async {
    setState(() => _loading = true);
    try {
      await ApiClient.instance.post(
        ApiEndpoints.adminServerMoveDevices(widget.from.id),
        data: {'target_server_id': _selectedId},
      );
      widget.onMoved();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Devices moved. Update DNS A record if IP changed.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.red));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Move Devices from ${widget.from.name}'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.from.deviceCount} device(s) will be moved to the selected server.\n'
                'After moving, update the DNS A record for ${widget.from.subdomain ?? widget.from.host}.',
                style: const TextStyle(fontSize: 13, color: AppColors.text2, height: 1.5),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: _selectedId,
                dropdownColor: AppColors.surface,
                style: const TextStyle(fontSize: 13, color: AppColors.text, fontFamily: 'Inter'),
                decoration: const InputDecoration(labelText: 'Move to server'),
                items: widget.targets
                    .map((s) => DropdownMenuItem(
                          value: s.id,
                          child: Text('${s.flag} ${s.name} (${s.deviceCount} devices)'),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedId = v ?? _selectedId),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            onPressed: _loading ? null : _move,
            child: _loading
                ? const SizedBox(width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Move Devices'),
          ),
        ],
      );
}
