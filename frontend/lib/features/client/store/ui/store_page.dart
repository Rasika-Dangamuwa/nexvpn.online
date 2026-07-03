import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/models/device_plan_model.dart';
import '../../../../shared/widgets/nx_card.dart';
import '../../../client/devices/providers/device_provider.dart';

class StorePage extends ConsumerStatefulWidget {
  const StorePage({super.key});

  @override
  ConsumerState<StorePage> createState() => _StorePageState();
}

class _StorePageState extends ConsumerState<StorePage> {
  String _selectedCategory = 'ALL';

  @override
  Widget build(BuildContext context) {
    final plansAsync = ref.watch(subscriptionPlansProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: plansAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(
            child: Text('Error: $e',
                style: const TextStyle(color: AppColors.red))),
        data: (plans) {
          final categories = _buildCategories(plans);
          if (_selectedCategory != 'ALL' &&
              !categories.contains(_selectedCategory)) {
            _selectedCategory = 'ALL';
          }
          final filtered = _selectedCategory == 'ALL'
              ? plans
              : plans
                  .where((p) => p.category == _selectedCategory)
                  .toList();

          final w = MediaQuery.of(context).size.width;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: w < 600 ? 14 : 28,
              vertical: w < 600 ? 16 : 28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Buy VPN',
                    style:
                        TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Choose a plan for your device.',
                    style:
                        TextStyle(fontSize: 14, color: AppColors.text2)),
                const SizedBox(height: 20),

                // Category tabs
                if (categories.length > 1) ...[
                  _CategoryTabs(
                    categories: ['ALL', ...categories],
                    selected: _selectedCategory,
                    onSelect: (c) => setState(() => _selectedCategory = c),
                  ),
                  const SizedBox(height: 20),
                ],

                // Plan grid
                if (filtered.isEmpty)
                  _EmptyState(category: _selectedCategory)
                else
                  LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth > 640;
                      if (wide) {
                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: filtered
                              .map((p) => SizedBox(
                                    width: filtered.length == 1
                                        ? constraints.maxWidth
                                        : (constraints.maxWidth - 16) / 2,
                                    child: _PlanCard(plan: p),
                                  ))
                              .toList(),
                        );
                      }
                      return Column(
                        children: filtered
                            .map((p) => Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _PlanCard(plan: p),
                                ))
                            .toList(),
                      );
                    },
                  ),

                const SizedBox(height: 32),

                // Bank details
                NxCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.account_balance_rounded,
                              size: 16, color: AppColors.accent2),
                          SizedBox(width: 8),
                          Text('Bank Transfer Details',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _BankRow('Bank', 'Commercial Bank', false),
                      const SizedBox(height: 6),
                      _BankRow('Account Name', 'D R Udara', false),
                      const SizedBox(height: 6),
                      _BankRow('Account No.', '8270070743', true),
                      const SizedBox(height: 6),
                      _BankRow('Branch', 'Galle City Branch', false),
                      const SizedBox(height: 12),
                      const Text(
                        'After transferring, click "Buy Now" on any plan, select your device and upload the bank slip screenshot.',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppColors.text2,
                            fontFamily: 'Inter'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<String> _buildCategories(List<DevicePlanModel> plans) {
    final seen = <String>{};
    final result = <String>[];
    for (final p in plans) {
      if (seen.add(p.category)) result.add(p.category);
    }
    return result;
  }
}

// ── Category tab bar ───────────────────────────────────────────────────────────

class _CategoryTabs extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final void Function(String) onSelect;

  const _CategoryTabs(
      {required this.categories,
      required this.selected,
      required this.onSelect});

  String _label(String cat) {
    if (cat == 'ALL') return 'All Plans';
    return '${cat[0]}${cat.substring(1).toLowerCase()} Plans';
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: categories.map((cat) {
            final active = cat == selected;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => onSelect(cat),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.accent2
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: active
                          ? AppColors.accent2
                          : AppColors.border,
                    ),
                  ),
                  child: Text(
                    _label(cat),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppColors.text2,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
}

// ── Plan card ──────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final DevicePlanModel plan;
  const _PlanCard({required this.plan});

  void _buyNow(BuildContext context) =>
      context.go('/store/checkout/${plan.id}');

  Color get _accentColor {
    switch (plan.category) {
      case 'ROUTER':
        return AppColors.accent2;
      case 'SIM':
        return AppColors.green;
      case 'TEST':
        return AppColors.amber;
      default:
        return const Color(0xFF6C63FF);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _accentColor;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top section with color accent
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.07),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
              border: Border(
                  bottom: BorderSide(color: color.withOpacity(0.15))),
            ),
            child: Row(
              children: [
                // Category badge
                _Badge(
                  text: plan.category,
                  color: color,
                  filled: true,
                ),
                const SizedBox(width: 8),
                // Provider badge
                if (plan.provider != null && plan.provider!.isNotEmpty)
                  _Badge(
                    text: plan.provider!,
                    color: AppColors.text2,
                    filled: false,
                  ),
                const Spacer(),
                // Auto/Manual badge
                _Badge(
                  text: plan.isAuto ? 'Auto' : 'Manual',
                  color: plan.isAuto ? AppColors.green : AppColors.amber,
                  filled: false,
                  icon: plan.isAuto
                      ? Icons.flash_on_rounded
                      : Icons.touch_app_rounded,
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.name,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800),
                ),
                if (plan.description != null &&
                    plan.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    plan.description!,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.text2),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 14),

                // Price + Duration row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'LKR ${plan.price.toStringAsFixed(0)}',
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: color),
                    ),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        '/ ${plan.durationDays} days',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.text3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    onPressed: () => _buyNow(context),
                    child: const Text('Buy Now',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  final IconData? icon;

  const _Badge(
      {required this.text,
      required this.color,
      required this.filled,
      this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: filled ? color : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(5),
          border: filled
              ? null
              : Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 10, color: filled ? Colors.white : color),
              const SizedBox(width: 3),
            ],
            Text(
              text,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: filled ? Colors.white : color,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      );
}

class _EmptyState extends StatelessWidget {
  final String category;
  const _EmptyState({required this.category});

  @override
  Widget build(BuildContext context) => NxCard(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.inventory_2_outlined,
                  size: 40, color: AppColors.text3),
              const SizedBox(height: 12),
              Text(
                'No $category plans available',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text2),
              ),
            ],
          ),
        ),
      );
}

class _BankRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _BankRow(this.label, this.value, this.highlight);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.text3)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    highlight ? FontWeight.w700 : FontWeight.w600,
                color: highlight ? AppColors.accent2 : AppColors.text,
                fontFamily: highlight ? 'monospace' : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
}
