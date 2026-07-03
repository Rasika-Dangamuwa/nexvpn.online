import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/widgets/nx_card.dart';

final _paymentsProvider = FutureProvider.family<Map<String, dynamic>, String>(
    (ref, query) async {
  final res = await ApiClient.instance.get('/api/admin/payments/?$query');
  return res.data['data'] as Map<String, dynamic>;
});

class AdminPaymentsPage extends ConsumerStatefulWidget {
  const AdminPaymentsPage({super.key});
  @override
  ConsumerState<AdminPaymentsPage> createState() => _AdminPaymentsPageState();
}

class _AdminPaymentsPageState extends ConsumerState<AdminPaymentsPage> {
  String _filter = 'pending';
  int _page = 1;

  String get _query => 'status=$_filter&page=$_page&limit=20';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_paymentsProvider(_query));

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Payments'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: _FilterBar(
            selected: _filter,
            onSelect: (f) => setState(() { _filter = f; _page = 1; }),
          ),
        ),
      ),
      body: async.when(
        skipLoadingOnRefresh: true,
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.red))),
        data: (data) {
          final payments = data['payments'] as List;
          final total = data['total'] as int? ?? 0;
          if (payments.isEmpty) {
            return Center(
              child: Text('No $_filter payments.',
                  style: const TextStyle(color: AppColors.text2)),
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: payments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _PaymentCard(
                    payment: payments[i] as Map<String, dynamic>,
                    onAction: () {
                      ref.invalidate(_paymentsProvider(_query));
                    },
                  ),
                ),
              ),
              _Pagination(
                page: _page,
                total: total,
                onPrev: _page > 1 ? () => setState(() => _page--) : null,
                onNext: _page * 20 < total ? () => setState(() => _page++) : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  const _FilterBar({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: ['pending', 'confirmed', 'rejected'].map((f) {
            final active = f == selected;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => onSelect(f),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: active ? AppColors.accent2.withOpacity(0.15) : AppColors.surface2,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: active ? AppColors.accent2 : AppColors.border,
                    ),
                  ),
                  child: Text(
                    f[0].toUpperCase() + f.substring(1),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      color: active ? AppColors.accent2 : AppColors.text2,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
}

class _PaymentCard extends StatefulWidget {
  final Map<String, dynamic> payment;
  final VoidCallback onAction;
  const _PaymentCard({required this.payment, required this.onAction});

  @override
  State<_PaymentCard> createState() => _PaymentCardState();
}

class _PaymentCardState extends State<_PaymentCard> {
  // inline confirmation modes — avoids navigator/dialog entirely
  bool _confirmMode = false;
  bool _rejectMode = false;
  bool _loading = false;
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> get payment => widget.payment;

  Color get _statusColor {
    switch (payment['status']) {
      case 'confirmed': return AppColors.green;
      case 'rejected':  return AppColors.red;
      default:          return const Color(0xFFFF8C00);
    }
  }

  String _fmtDate(String? iso) {
    if (iso == null) return '-';
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '-';
    return '${d.day}/${d.month}/${d.year}';
  }

  Future<void> _doConfirm() async {
    setState(() => _loading = true);
    try {
      await ApiClient.instance.post('/api/admin/payments/${payment['id']}/confirm');
      widget.onAction();
      if (mounted) setState(() { _confirmMode = false; });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _confirmMode = false);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _doReject() async {
    setState(() => _loading = true);
    try {
      final note = _noteCtrl.text.trim();
      await ApiClient.instance.post(
        '/api/admin/payments/${payment['id']}/reject',
        data: {'note': note.isEmpty ? null : note},
      );
      widget.onAction();
      if (mounted) setState(() { _rejectMode = false; _noteCtrl.clear(); });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _rejectMode = false);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _viewSlip(String id) async {
    try {
      final res = await ApiClient.instance.get('/api/admin/payments/$id/slip');
      final data = res.data['data']['bank_slip_data'] as String?;
      if (data == null || !mounted) return;
      showDialog(
        context: context,
        useRootNavigator: true,
        builder: (ctx) => Dialog(
          backgroundColor: AppColors.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: const Text('Bank Slip'),
                automaticallyImplyLeading: false,
                actions: [IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx, rootNavigator: true).pop(),
                )],
              ),
              Flexible(
                child: Image.memory(
                  base64Decode(data.contains(',') ? data.split(',').last : data),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Cannot display image', style: TextStyle(color: AppColors.red)),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load slip: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPending = payment['status'] == 'pending';
    final type = payment['payment_type'] == 'extend' ? 'EXTEND' : 'NEW';
    final typeColor = payment['payment_type'] == 'extend'
        ? AppColors.accent2
        : AppColors.green;

    return NxCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: typeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(type,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: typeColor)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${payment['device_name'] ?? 'Device'} · ${payment['user_email'] ?? ''}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  (payment['status'] as String).toUpperCase(),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Info(label: 'Plan', value: payment['plan_name'] ?? '-'),
              const SizedBox(width: 20),
              _Info(label: 'Amount', value: 'LKR ${payment['amount']}'),
              const SizedBox(width: 20),
              _Info(label: 'Submitted', value: _fmtDate(payment['created_at'] as String?)),
              const SizedBox(width: 20),
              _Info(label: 'Expiry set to', value: _fmtDate(payment['new_expires_at'] as String?)),
            ],
          ),
          if (payment['admin_note'] != null) ...[
            const SizedBox(height: 6),
            Text('Note: ${payment['admin_note']}',
                style: const TextStyle(fontSize: 11, color: AppColors.red, fontFamily: 'Inter')),
          ],
          if (isPending) ...[
            const SizedBox(height: 12),
            if (_confirmMode) ...[
              // ── Inline confirm ──────────────────────────────────
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.green.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.green.withOpacity(0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, size: 16, color: AppColors.green),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Confirm this payment and keep the device active?',
                          style: TextStyle(fontSize: 12, fontFamily: 'Inter')),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _loading ? null : () => setState(() => _confirmMode = false),
                      child: const Text('Cancel', style: TextStyle(fontSize: 12)),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
                      onPressed: _loading ? null : _doConfirm,
                      child: _loading
                          ? const SizedBox(width: 14, height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Yes, Confirm',
                              style: TextStyle(fontSize: 12, color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ] else if (_rejectMode) ...[
              // ── Inline reject ───────────────────────────────────
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.red.withOpacity(0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.block, size: 16, color: AppColors.red),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text('Reject & suspend the device immediately?',
                              style: TextStyle(fontSize: 12, fontFamily: 'Inter')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _noteCtrl,
                      enabled: !_loading,
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'Reason (optional)',
                        hintStyle: const TextStyle(fontSize: 12, color: AppColors.text3),
                        filled: true,
                        fillColor: AppColors.bg3,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _loading ? null : () => setState(() {
                            _rejectMode = false;
                            _noteCtrl.clear();
                          }),
                          child: const Text('Cancel', style: TextStyle(fontSize: 12)),
                        ),
                        const SizedBox(width: 4),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
                          onPressed: _loading ? null : _doReject,
                          child: _loading
                              ? const SizedBox(width: 14, height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Reject & Suspend',
                                  style: TextStyle(fontSize: 12, color: Colors.white)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else ...[
              // ── Default action row ──────────────────────────────
              Row(
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.image_outlined, size: 14),
                    label: const Text('View Slip', style: TextStyle(fontSize: 12)),
                    onPressed: () => _viewSlip(payment['id'] as String),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
                    onPressed: () => setState(() => _confirmMode = true),
                    child: const Text('Confirm', style: TextStyle(fontSize: 12, color: Colors.white)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
                    onPressed: () => setState(() => _rejectMode = true),
                    child: const Text('Reject', style: TextStyle(fontSize: 12, color: Colors.white)),
                  ),
                ],
              ),
            ],
          ] else if (payment['bank_slip_name'] != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.image_outlined, size: 14),
              label: const Text('View Slip', style: TextStyle(fontSize: 12)),
              onPressed: () => _viewSlip(payment['id'] as String),
            ),
          ],
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  final String label;
  final String value;
  const _Info({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.text3, letterSpacing: 0.4)),
          Text(value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      );
}

class _Pagination extends StatelessWidget {
  final int page;
  final int total;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  const _Pagination({required this.page, required this.total, this.onPrev, this.onNext});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
                icon: const Icon(Icons.chevron_left, color: AppColors.text2), onPressed: onPrev),
            Text('Page $page · $total total',
                style: const TextStyle(fontSize: 13, color: AppColors.text2)),
            IconButton(
                icon: const Icon(Icons.chevron_right, color: AppColors.text2), onPressed: onNext),
          ],
        ),
      );
}
