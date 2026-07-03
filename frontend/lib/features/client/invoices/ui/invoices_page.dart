import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../features/auth/providers/auth_provider.dart';
import '../../../../shared/widgets/nx_card.dart';

final _allInvoicesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final userId = ref.watch(authProvider).user?.id;
  if (userId == null) return [];
  final res =
      await ApiClient.instance.get('/api/invoices/?page=1&limit=200');
  final data = res.data['data'] as Map<String, dynamic>;
  return (data['invoices'] as List).cast<Map<String, dynamic>>();
});

class InvoicesPage extends ConsumerStatefulWidget {
  const InvoicesPage({super.key});

  @override
  ConsumerState<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends ConsumerState<InvoicesPage> {
  String _filter = 'all';
  int _page = 1;
  static const _pageSize = 10;

  List<Map<String, dynamic>> _applyFilter(
      List<Map<String, dynamic>> invoices) {
    if (_filter == 'all') return invoices;
    return invoices.where((i) => i['status'] == _filter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_allInvoicesProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: async.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(
            child: Text('Error: $e',
                style: const TextStyle(color: AppColors.red))),
        data: (all) {
          final pending =
              all.where((i) => i['status'] == 'pending').length;
          final paid =
              all.where((i) => i['status'] == 'confirmed').length;
          final rejected =
              all.where((i) => i['status'] == 'rejected').length;

          final filtered = _applyFilter(all);
          final pageCount = filtered.isEmpty
              ? 1
              : (filtered.length / _pageSize).ceil();
          final pageItems = filtered
              .skip((_page - 1) * _pageSize)
              .take(_pageSize)
              .toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('My Invoices',
                    style: TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Your billing and payment history.',
                    style: TextStyle(
                        fontSize: 14, color: AppColors.text2)),
                const SizedBox(height: 24),

                // Filter tabs
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterTab(
                      label: 'All',
                      value: 'all',
                      count: all.length,
                      selected: _filter,
                      onTap: (v) =>
                          setState(() { _filter = v; _page = 1; }),
                    ),
                    _FilterTab(
                      label: 'Pending',
                      value: 'pending',
                      count: pending,
                      selected: _filter,
                      onTap: (v) =>
                          setState(() { _filter = v; _page = 1; }),
                    ),
                    _FilterTab(
                      label: 'Paid',
                      value: 'confirmed',
                      count: paid,
                      selected: _filter,
                      onTap: (v) =>
                          setState(() { _filter = v; _page = 1; }),
                    ),
                    _FilterTab(
                      label: 'Rejected',
                      value: 'rejected',
                      count: rejected,
                      selected: _filter,
                      onTap: (v) =>
                          setState(() { _filter = v; _page = 1; }),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                if (all.isEmpty) ...[
                  NxCard(
                    padding: const EdgeInsets.all(48),
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: AppColors.surface2,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.receipt_long_rounded,
                              color: AppColors.text3, size: 32),
                        ),
                        const SizedBox(height: 20),
                        const Text('No invoices yet',
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        const Text(
                          'Your payment history will appear here after you purchase a plan.',
                          style: TextStyle(
                              fontSize: 14, color: AppColors.text2),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => context.go('/store'),
                          icon: const Icon(Icons.storefront_rounded,
                              size: 16),
                          label: const Text('View Plans'),
                        ),
                      ],
                    ),
                  ),
                ] else if (filtered.isEmpty) ...[
                  NxCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 32),
                    child: Center(
                      child: Text(
                        'No ${_filter == 'confirmed' ? 'paid' : _filter} invoices.',
                        style: const TextStyle(
                            fontSize: 14, color: AppColors.text2),
                      ),
                    ),
                  ),
                ] else ...[
                  ...pageItems.map((inv) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _InvoiceCard(invoice: inv),
                      )),
                  if (pageCount > 1) ...[
                    const SizedBox(height: 8),
                    _Pagination(
                      page: _page,
                      pageCount: pageCount,
                      total: filtered.length,
                      onPrev: _page > 1
                          ? () => setState(() => _page--)
                          : null,
                      onNext: _page < pageCount
                          ? () => setState(() => _page++)
                          : null,
                    ),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  final String label;
  final String value;
  final int count;
  final String selected;
  final ValueChanged<String> onTap;

  const _FilterTab({
    required this.label,
    required this.value,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  Color get _activeColor {
    switch (value) {
      case 'pending':
        return const Color(0xFFFF8C00);
      case 'confirmed':
        return AppColors.green;
      case 'rejected':
        return AppColors.red;
      default:
        return AppColors.accent2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == value;
    final color = _activeColor;
    return GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.12) : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? color : AppColors.text2,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected ? color : AppColors.surface2,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.text3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final Map<String, dynamic> invoice;
  const _InvoiceCard({required this.invoice});

  String _fmtDate(String? iso) {
    if (iso == null) return '-';
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '-';
    return '${d.day} ${_month(d.month)} ${d.year}';
  }

  String _month(int m) => const [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ][m];

  @override
  Widget build(BuildContext context) {
    final status = invoice['status'] as String? ?? 'pending';
    final isExtend = invoice['payment_type'] == 'extend';
    final adminNote = invoice['admin_note'] as String?;
    final newExpiresAt = invoice['new_expires_at'] as String?;
    final reviewedAt = invoice['reviewed_at'] as String?;
    final amount = (invoice['amount'] as num?)?.toStringAsFixed(0) ?? '-';
    final deviceName = invoice['device_name'] as String? ?? '-';
    final planName = invoice['plan_name'] as String? ?? '-';
    final invoiceNum =
        invoice['invoice_number'] as String? ?? 'No invoice #';

    final Color statusColor;
    final String statusLabel;
    final IconData statusIcon;
    switch (status) {
      case 'confirmed':
        statusColor = AppColors.green;
        statusLabel = 'Paid';
        statusIcon = Icons.check_circle_outline;
        break;
      case 'rejected':
        statusColor = AppColors.red;
        statusLabel = 'Rejected';
        statusIcon = Icons.cancel_outlined;
        break;
      default:
        statusColor = const Color(0xFFFF8C00);
        statusLabel = 'Pending';
        statusIcon = Icons.hourglass_top_rounded;
    }

    return NxCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoiceNum,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _fmtDate(invoice['created_at'] as String?),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.text3),
                    ),
                  ],
                ),
              ),
              // Type badge
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isExtend ? AppColors.accent2 : AppColors.green)
                      .withOpacity(0.12),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  isExtend ? 'RENEWAL' : 'NEW VPN',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color:
                        isExtend ? AppColors.accent2 : AppColors.green,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 11, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 20),

          // Device + plan + amount
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.devices_rounded,
                    size: 18, color: AppColors.text3),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deviceName,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      planName,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.text2,
                          fontFamily: 'Inter'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'LKR $amount',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accent2),
                  ),
                ],
              ),
            ],
          ),

          // Confirmed: show subscription period
          if (status == 'confirmed' && newExpiresAt != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.green.withOpacity(0.07),
                borderRadius: BorderRadius.circular(8),
                border:
                    Border.all(color: AppColors.green.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 13, color: AppColors.green),
                  const SizedBox(width: 8),
                  Text(
                    'Subscription active until ${_fmtDate(newExpiresAt)}',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.green,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],

          // Pending: info message
          if (status == 'pending') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFF8C00).withOpacity(0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: const Color(0xFFFF8C00).withOpacity(0.2)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.hourglass_top_rounded,
                      size: 13, color: Color(0xFFFF8C00)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payment under review. Your device will be activated once confirmed.',
                      style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFFF8C00),
                          fontFamily: 'Inter'),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Rejected: admin note
          if (status == 'rejected') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.red.withOpacity(0.07),
                borderRadius: BorderRadius.circular(8),
                border:
                    Border.all(color: AppColors.red.withOpacity(0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline,
                      size: 13, color: AppColors.red),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      adminNote != null && adminNote.isNotEmpty
                          ? adminNote
                          : 'Payment was rejected. Please contact support.',
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.red,
                          fontFamily: 'Inter'),
                    ),
                  ),
                ],
              ),
            ),
            if (reviewedAt != null) ...[
              const SizedBox(height: 4),
              Text(
                'Reviewed on ${_fmtDate(reviewedAt)}',
                style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.text3,
                    fontFamily: 'Inter'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Pagination extends StatelessWidget {
  final int page;
  final int pageCount;
  final int total;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  const _Pagination({
    required this.page,
    required this.pageCount,
    required this.total,
    this.onPrev,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: Icon(Icons.chevron_left,
                color: onPrev != null
                    ? AppColors.text2
                    : AppColors.text3),
            onPressed: onPrev,
          ),
          Text(
            'Page $page of $pageCount  ·  $total total',
            style: const TextStyle(
                fontSize: 13, color: AppColors.text2),
          ),
          IconButton(
            icon: Icon(Icons.chevron_right,
                color: onNext != null
                    ? AppColors.text2
                    : AppColors.text3),
            onPressed: onNext,
          ),
        ],
      );
}
