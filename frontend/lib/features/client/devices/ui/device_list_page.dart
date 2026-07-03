import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/models/device_model.dart';
import '../../../../shared/widgets/nx_card.dart';
import '../providers/device_provider.dart';

enum _Filter { all, active, pending, suspended, noPlan }
enum _Sort { expiry, name, status }

class DeviceListPage extends ConsumerStatefulWidget {
  const DeviceListPage({super.key});

  @override
  ConsumerState<DeviceListPage> createState() => _DeviceListPageState();
}

class _DeviceListPageState extends ConsumerState<DeviceListPage> {
  _Filter _filter = _Filter.all;
  _Sort _sort = _Sort.expiry;
  bool _sortAsc = true;

  List<DeviceModel> _process(List<DeviceModel> all) {
    final filtered = all.where((d) {
      switch (_filter) {
        case _Filter.active:
          return d.paymentStatus == 'confirmed' && !d.isExpired;
        case _Filter.pending:
          return d.paymentStatus == 'pending';
        case _Filter.suspended:
          return d.paymentStatus == 'rejected' || d.isExpired;
        case _Filter.noPlan:
          return d.paymentStatus == 'none';
        case _Filter.all:
          return true;
      }
    }).toList();

    filtered.sort((a, b) {
      int c;
      switch (_sort) {
        case _Sort.name:
          c = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case _Sort.expiry:
          final ae = a.subscriptionExpiresAt;
          final be = b.subscriptionExpiresAt;
          if (ae == null && be == null) c = 0;
          else if (ae == null) c = 1;
          else if (be == null) c = -1;
          else c = ae.compareTo(be);
          break;
        case _Sort.status:
          const order = {'confirmed': 0, 'pending': 1, 'rejected': 2, 'none': 3};
          c = (order[a.paymentStatus] ?? 9)
              .compareTo(order[b.paymentStatus] ?? 9);
          break;
      }
      return _sortAsc ? c : -c;
    });
    return filtered;
  }

  int _count(_Filter f, List<DeviceModel> all) => all.where((d) {
        switch (f) {
          case _Filter.active:
            return d.paymentStatus == 'confirmed' && !d.isExpired;
          case _Filter.pending:
            return d.paymentStatus == 'pending';
          case _Filter.suspended:
            return d.paymentStatus == 'rejected' || d.isExpired;
          case _Filter.noPlan:
            return d.paymentStatus == 'none';
          case _Filter.all:
            return true;
        }
      }).length;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(devicesProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: async.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: AppColors.red, size: 40),
              const SizedBox(height: 12),
              const Text('Failed to load devices'),
              TextButton(
                  onPressed: () => ref.refresh(devicesProvider),
                  child: const Text('Retry')),
            ],
          ),
        ),
        data: (devices) {
          final list = _process(devices);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('My VPNs',
                              style: TextStyle(
                                  fontSize: 28, fontWeight: FontWeight.w800)),
                          SizedBox(height: 4),
                          Text('Manage your VPN devices and subscriptions.',
                              style: TextStyle(
                                  fontSize: 14, color: AppColors.text2)),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add VPN'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent2,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9)),
                        elevation: 0,
                      ),
                      onPressed: () => context.go('/store'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                if (devices.isEmpty)
                  _EmptyState()
                else ...[
                  _FilterTabs(
                    current: _filter,
                    counts: {
                      for (final f in _Filter.values) f: _count(f, devices)
                    },
                    onSelect: (f) => setState(() => _filter = f),
                  ),
                  const SizedBox(height: 12),
                  _SortBar(
                    current: _sort,
                    asc: _sortAsc,
                    onTap: (s) => setState(() {
                      if (_sort == s) {
                        _sortAsc = !_sortAsc;
                      } else {
                        _sort = s;
                        _sortAsc = true;
                      }
                    }),
                  ),
                  const SizedBox(height: 16),
                  if (list.isEmpty)
                    _EmptyFilter(filter: _filter)
                  else
                    LayoutBuilder(builder: (ctx, constraints) {
                      final wide = constraints.maxWidth > 680;
                      if (wide) {
                        return Wrap(
                          spacing: 14,
                          runSpacing: 14,
                          children: list
                              .map((d) => SizedBox(
                                    width:
                                        (constraints.maxWidth - 14) / 2,
                                    child: _DeviceCard(
                                      device: d,
                                      onToggle: (newVal) async {
                                        await toggleDevice(d.id, newVal);
                                        ref.refresh(devicesProvider);
                                      },
                                    ),
                                  ))
                              .toList(),
                        );
                      }
                      return Column(
                        children: list
                            .map((d) => Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 14),
                                  child: _DeviceCard(
                                    device: d,
                                    onToggle: (newVal) async {
                                      await toggleDevice(d.id, newVal);
                                      ref.refresh(devicesProvider);
                                    },
                                  ),
                                ))
                            .toList(),
                      );
                    }),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Filter tabs ────────────────────────────────────────────────────────────────

class _FilterTabs extends StatelessWidget {
  final _Filter current;
  final Map<_Filter, int> counts;
  final void Function(_Filter) onSelect;
  const _FilterTabs(
      {required this.current,
      required this.counts,
      required this.onSelect});

  static const _labels = {
    _Filter.all: 'All',
    _Filter.active: 'Active',
    _Filter.pending: 'Pending',
    _Filter.suspended: 'Suspended',
    _Filter.noPlan: 'No Plan',
  };

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _Filter.values.map((f) {
            final active = f == current;
            final count = counts[f] ?? 0;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => onSelect(f),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.accent2
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: active
                            ? AppColors.accent2
                            : AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_labels[f] ?? '',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? Colors.white
                                : AppColors.text2,
                          )),
                      if (count > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: active
                                ? Colors.white.withOpacity(0.22)
                                : AppColors.surface2,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('$count',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? Colors.white
                                    : AppColors.text3,
                              )),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
}

// ── Sort bar ───────────────────────────────────────────────────────────────────

class _SortBar extends StatelessWidget {
  final _Sort current;
  final bool asc;
  final void Function(_Sort) onTap;
  const _SortBar(
      {required this.current, required this.asc, required this.onTap});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const Text('Sort:',
              style:
                  TextStyle(fontSize: 12, color: AppColors.text3)),
          const SizedBox(width: 10),
          _SortChip('Expiry', Icons.schedule_rounded, _Sort.expiry,
              current, asc, onTap),
          const SizedBox(width: 6),
          _SortChip('Name', Icons.sort_by_alpha_rounded, _Sort.name,
              current, asc, onTap),
          const SizedBox(width: 6),
          _SortChip('Status', Icons.verified_outlined, _Sort.status,
              current, asc, onTap),
        ],
      );
}

class _SortChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final _Sort value;
  final _Sort current;
  final bool asc;
  final void Function(_Sort) onTap;
  const _SortChip(this.label, this.icon, this.value, this.current,
      this.asc, this.onTap);

  @override
  Widget build(BuildContext context) {
    final active = value == current;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? AppColors.accent2.withOpacity(0.1)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: active
                  ? AppColors.accent2.withOpacity(0.35)
                  : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 12,
                color: active
                    ? AppColors.accent2
                    : AppColors.text3),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      active ? FontWeight.w700 : FontWeight.w500,
                  color: active
                      ? AppColors.accent2
                      : AppColors.text3,
                )),
            if (active) ...[
              const SizedBox(width: 3),
              Icon(
                  asc
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 10,
                  color: AppColors.accent2),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Device card ────────────────────────────────────────────────────────────────

class _DeviceCard extends StatefulWidget {
  final DeviceModel device;
  final Future<void> Function(bool newVal) onToggle;
  const _DeviceCard({required this.device, required this.onToggle});

  @override
  State<_DeviceCard> createState() => _DeviceCardState();
}

class _DeviceCardState extends State<_DeviceCard> {
  bool _toggling = false;
  late bool _localIsActive;

  @override
  void initState() {
    super.initState();
    _localIsActive = widget.device.isActive;
  }

  @override
  void didUpdateWidget(_DeviceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_toggling) _localIsActive = widget.device.isActive;
  }

  Color get _statusColor {
    if (!_localIsActive) return AppColors.text3;
    if (widget.device.paymentStatus == 'confirmed' &&
        !widget.device.isExpired) return AppColors.green;
    if (widget.device.paymentStatus == 'pending') return AppColors.amber;
    if (widget.device.paymentStatus == 'rejected' ||
        widget.device.isExpired) return AppColors.red;
    return AppColors.text3;
  }

  String get _statusLabel {
    if (!_localIsActive) return 'Disabled';
    if (widget.device.paymentStatus == 'confirmed' &&
        !widget.device.isExpired) return 'Active';
    if (widget.device.paymentStatus == 'pending') return 'Pending';
    if (widget.device.isExpired) return 'Expired';
    if (widget.device.paymentStatus == 'rejected') return 'Suspended';
    return 'No Plan';
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.device;
    final color = _statusColor;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top strip (tappable → detail) ─────────────────────
          GestureDetector(
            onTap: () => context.go('/my-vpns/${d.id}'),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
              decoration: BoxDecoration(
                color: color.withOpacity(0.07),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(13)),
                border: Border(
                    bottom:
                        BorderSide(color: color.withOpacity(0.15))),
              ),
              child: Row(
                children: [
                  Text(d.serverFlag,
                      style: const TextStyle(fontSize: 15)),
                  const SizedBox(width: 7),
                  Text(d.serverLabel,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text2)),
                  const SizedBox(width: 6),
                  if (d.serverProtocol != null)
                    _Tag(d.serverProtocol!.toUpperCase(),
                        AppColors.text3,
                        filled: false),
                  const Spacer(),
                  if (d.isOnline) ...[
                    _Tag('Online', AppColors.green, filled: false),
                    const SizedBox(width: 6),
                  ],
                  _Tag(_statusLabel, color, filled: true),
                ],
              ),
            ),
          ),

          // ── Body ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Device name
                Text(d.name,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),

                // Plan type badges (no SNI)
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  children: [
                    _Tag(
                      _planLabel(d),
                      _categoryColor(d.planCategory),
                      filled: d.planCategory != null,
                    ),
                    if (d.planProvider != null &&
                        d.planProvider!.isNotEmpty)
                      _Tag(d.planProvider!, AppColors.text2,
                          filled: false),
                  ],
                ),

                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 12),

                // Connection code
                const Text('CONNECTION CODE',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text3,
                        letterSpacing: 0.8)),
                const SizedBox(height: 6),
                _ConnectionCode(link: d.vlessLink),

                const SizedBox(height: 14),

                // Expiry + Sessions row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _ExpiryInfo(device: d)),
                    const SizedBox(width: 16),
                    _SessionsInfo(count: d.connectionCount),
                  ],
                ),

                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.border),

                // Toggle row
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        _localIsActive
                            ? Icons.power_settings_new_rounded
                            : Icons.power_off_rounded,
                        size: 14,
                        color: _localIsActive
                            ? AppColors.green
                            : AppColors.text3,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _localIsActive ? 'VPN Enabled' : 'VPN Disabled',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _localIsActive
                              ? AppColors.green
                              : AppColors.text3,
                        ),
                      ),
                      const Spacer(),
                      if (_toggling)
                        const SizedBox(
                          width: 48,
                          height: 28,
                          child: Center(
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.accent2),
                            ),
                          ),
                        )
                      else
                        _ToggleButton(
                          value: _localIsActive,
                          // Only allow toggling if subscription is confirmed & not expired
                          canToggle: widget.device.paymentStatus == 'confirmed' &&
                              !widget.device.isExpired,
                          onTap: () async {
                            final newVal = !_localIsActive;
                            setState(() {
                              _toggling = true;
                              _localIsActive = newVal;
                            });
                            try {
                              await widget.onToggle(newVal);
                            } catch (_) {
                              if (mounted) {
                                setState(() => _localIsActive = !newVal);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Failed to update VPN status'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _toggling = false);
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _planLabel(DeviceModel d) {
    if (d.planName != null && d.planName!.isNotEmpty) return d.planName!;
    if (d.planCategory != null) return d.planCategory!;
    return 'VPN Plan';
  }

  Color _categoryColor(String? cat) {
    switch (cat) {
      case 'ROUTER':
        return AppColors.accent2;
      case 'SIM':
        return AppColors.green;
      case 'TEST':
        return AppColors.amber;
      case null:
        return AppColors.text3;
      default:
        return const Color(0xFF6C63FF);
    }
  }
}

// ── Toggle button ──────────────────────────────────────────────────────────────

class _ToggleButton extends StatelessWidget {
  final bool value;
  final bool canToggle;
  final VoidCallback onTap;
  const _ToggleButton(
      {required this.value, required this.canToggle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final trackColor = !canToggle
        ? AppColors.surface2
        : value
            ? AppColors.accent2
            : AppColors.surface2;
    final borderColor = !canToggle
        ? AppColors.border
        : value
            ? AppColors.accent2
            : AppColors.border;

    return MouseRegion(
      cursor:
          canToggle ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: canToggle ? onTap : null,
        child: Opacity(
          opacity: canToggle ? 1.0 : 0.45,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 48,
            height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: trackColor,
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              alignment:
                  value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 20,
                height: 20,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Connection code ────────────────────────────────────────────────────────────

class _ConnectionCode extends StatelessWidget {
  final String? link;
  const _ConnectionCode({required this.link});

  @override
  Widget build(BuildContext context) {
    if (link == null || link!.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.bg3,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: AppColors.border),
        ),
        child: const Text('No config available',
            style:
                TextStyle(fontSize: 11, color: AppColors.text3)),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bg3,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              link!,
              style: const TextStyle(
                  fontSize: 10,
                  fontFamily: 'monospace',
                  color: AppColors.text2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: link!));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Copied!'),
                    duration: Duration(seconds: 1)),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accent2.withOpacity(0.12),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                    color: AppColors.accent2.withOpacity(0.3)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.copy_rounded,
                      size: 10, color: AppColors.accent2),
                  SizedBox(width: 3),
                  Text('Copy',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent2)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Expiry info ────────────────────────────────────────────────────────────────

class _ExpiryInfo extends StatelessWidget {
  final DeviceModel device;
  const _ExpiryInfo({required this.device});

  String _fmtDate(DateTime d) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final local = d.toLocal();
    return '${local.day} ${months[local.month]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final expiry = device.subscriptionExpiresAt;

    if (expiry == null || device.paymentStatus == 'none') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('EXPIRES',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text3,
                  letterSpacing: 0.8)),
          const SizedBox(height: 4),
          const Text('—',
              style:
                  TextStyle(fontSize: 13, color: AppColors.text3)),
        ],
      );
    }

    final now = DateTime.now().toUtc();
    final diff = expiry.toUtc().difference(now);
    final expired = diff.isNegative;
    final days = expired ? 0 : diff.inDays;
    final color = expired
        ? AppColors.red
        : days < 3
            ? AppColors.red
            : days < 7
                ? AppColors.amber
                : AppColors.green;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('EXPIRES',
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.text3,
                letterSpacing: 0.8)),
        const SizedBox(height: 4),
        Text(_fmtDate(expiry),
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            expired
                ? 'Expired'
                : days == 0
                    ? 'Today'
                    : '$days Days Left',
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color),
          ),
        ),
      ],
    );
  }
}

// ── Sessions info ──────────────────────────────────────────────────────────────

class _SessionsInfo extends StatelessWidget {
  final int count;
  const _SessionsInfo({required this.count});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('DATA USAGE',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text3,
                  letterSpacing: 0.8)),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.wifi_rounded,
                  size: 14, color: AppColors.accent2),
              const SizedBox(width: 5),
              Text(
                '$count',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accent2),
              ),
            ],
          ),
          const Text('Sessions',
              style: TextStyle(
                  fontSize: 10,
                  color: AppColors.text3,
                  fontFamily: 'Inter')),
        ],
      );
}

// ── Tag ────────────────────────────────────────────────────────────────────────

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  const _Tag(this.text, this.color, {required this.filled});

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: filled ? color : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(5),
          border:
              filled ? null : Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: filled ? Colors.white : color,
                letterSpacing: 0.3)),
      );
}

// ── Empty states ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => NxCard(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                  color: AppColors.surface2, shape: BoxShape.circle),
              child: const Icon(Icons.devices_other_rounded,
                  color: AppColors.text3, size: 32),
            ),
            const SizedBox(height: 20),
            const Text('No VPN devices yet',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'Buy a plan to get your first VPN device.',
              style: TextStyle(fontSize: 14, color: AppColors.text2),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.go('/store'),
              icon: const Icon(Icons.storefront_rounded, size: 16),
              label: const Text('Browse Plans'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent2,
                  foregroundColor: Colors.white),
            ),
          ],
        ),
      );
}

class _EmptyFilter extends StatelessWidget {
  final _Filter filter;
  const _EmptyFilter({required this.filter});

  static const _msgs = {
    _Filter.active: 'No active devices',
    _Filter.pending: 'No pending payments',
    _Filter.suspended: 'No suspended devices',
    _Filter.noPlan: 'All devices have plans',
    _Filter.all: 'No devices',
  };

  @override
  Widget build(BuildContext context) => NxCard(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.search_off_rounded,
                  size: 36, color: AppColors.text3),
              const SizedBox(height: 12),
              Text(_msgs[filter] ?? 'No devices',
                  style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.text2,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
}
