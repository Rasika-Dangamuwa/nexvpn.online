import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/user_model.dart';
import '../../../../shared/widgets/nx_badge.dart';
import '../../../../shared/widgets/nx_card.dart';

final adminUsersProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, query) async {
  final res = await ApiClient.instance.get('${ApiEndpoints.adminUsers}?$query');
  return res.data['data'] as Map<String, dynamic>;
});

class AdminUsersPage extends ConsumerStatefulWidget {
  const AdminUsersPage({super.key});
  @override
  ConsumerState<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends ConsumerState<AdminUsersPage> {
  int _page = 1;
  String _search = '';
  String _status = '';
  final _searchCtrl = TextEditingController();

  String get _query => 'page=$_page&limit=20&search=$_search&status=$_status';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider(_query));

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Users'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('New user'),
              onPressed: () => _showUserDialog(context, null),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filters
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    style: const TextStyle(fontSize: 13, color: AppColors.text, fontFamily: 'Inter'),
                    decoration: InputDecoration(
                      hintText: 'Search by name or email...',
                      prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.text3),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                      isDense: true,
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
                        borderSide: const BorderSide(color: AppColors.accent),
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    onChanged: (v) => setState(() { _search = v; _page = 1; }),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: _status.isEmpty ? 'all' : _status,
                  dropdownColor: AppColors.surface,
                  style: const TextStyle(fontSize: 13, color: AppColors.text2),
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'all',       child: Text('All statuses')),
                    DropdownMenuItem(value: 'active',    child: Text('Active')),
                    DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                    DropdownMenuItem(value: 'expired',   child: Text('Expired')),
                  ],
                  onChanged: (v) => setState(() { _status = v == 'all' ? '' : (v ?? ''); _page = 1; }),
                ),
              ],
            ),
          ),

          // Table
          Expanded(
            child: usersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (data) {
                final users = (data['users'] as List)
                    .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
                    .toList();
                final total = data['total'] as int? ?? 0;

                if (users.isEmpty) {
                  return const Center(
                    child: Text('No users found.', style: TextStyle(color: AppColors.text2, fontFamily: 'Inter')));
                }

                return Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final u = users[i];
                          return NxCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.surface2,
                                  child: Text(
                                    (u.fullName?.isNotEmpty == true ? u.fullName![0] : u.email[0]).toUpperCase(),
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                        color: AppColors.accent2),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(u.fullName ?? u.email,
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                                      Text(u.email,
                                          style: const TextStyle(fontSize: 12, color: AppColors.text2,
                                              fontFamily: 'Inter')),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    NxBadge.fromStatus(u.status),
                                    if (u.planName != null) ...[
                                      const SizedBox(height: 4),
                                      Text(u.planName!,
                                          style: const TextStyle(fontSize: 11, color: AppColors.accent2,
                                              fontWeight: FontWeight.w600)),
                                    ],
                                    if (u.planExpiresAt != null) ...[
                                      const SizedBox(height: 2),
                                      Text(DateFormat('MMM d').format(u.planExpiresAt!),
                                          style: const TextStyle(fontSize: 11, color: AppColors.text3,
                                              fontFamily: 'Inter')),
                                    ],
                                  ],
                                ),
                                const SizedBox(width: 8),
                                PopupMenuButton<String>(
                                  color: AppColors.surface,
                                  iconColor: AppColors.text3,
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(value: 'edit',     child: Text('Edit')),
                                    PopupMenuItem(
                                      value: u.status == 'suspended' ? 'activate' : 'suspend',
                                      child: Text(u.status == 'suspended' ? 'Activate' : 'Suspend',
                                          style: TextStyle(
                                              color: u.status == 'suspended' ? AppColors.green : AppColors.amber)),
                                    ),
                                    const PopupMenuItem(value: 'delete',
                                        child: Text('Delete', style: TextStyle(color: AppColors.red))),
                                  ],
                                  onSelected: (action) => _handleAction(context, ref, action, u),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    // Pagination
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left, color: AppColors.text2),
                            onPressed: _page > 1 ? () => setState(() => _page--) : null,
                          ),
                          Text('Page $_page of ${(total / 20).ceil()}',
                              style: const TextStyle(fontSize: 13, color: AppColors.text2,
                                  fontFamily: 'Inter')),
                          IconButton(
                            icon: const Icon(Icons.chevron_right, color: AppColors.text2),
                            onPressed: _page * 20 < total ? () => setState(() => _page++) : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleAction(BuildContext ctx, WidgetRef ref, String action, UserModel user) async {
    if (action == 'edit') return _showUserDialog(ctx, user);
    if (action == 'delete') {
      final ok = await showDialog<bool>(
        context: ctx,
        useRootNavigator: false,
        builder: (dlg) => AlertDialog(
          title: const Text('Delete user?'),
          content: Text('Delete ${user.email}? All their devices will also be deleted.',
              style: const TextStyle(fontFamily: 'Inter')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dlg, false), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(dlg, true),
              child: const Text('Delete', style: TextStyle(color: AppColors.red)),
            ),
          ],
        ),
      );
      if (ok == true) {
        await ApiClient.instance.delete(ApiEndpoints.adminUserById(user.id));
        ref.refresh(adminUsersProvider(_query));
      }
      return;
    }
    final url = action == 'suspend'
        ? ApiEndpoints.adminSuspend(user.id)
        : ApiEndpoints.adminActivate(user.id);
    await ApiClient.instance.post(url);
    ref.refresh(adminUsersProvider(_query));
  }

  Future<void> _showUserDialog(BuildContext ctx, UserModel? user) async {
    await showDialog(
      context: ctx,
      useRootNavigator: false,
      builder: (_) => _UserEditDialog(user: user, onSaved: () => ref.refresh(adminUsersProvider(_query))),
    );
  }
}

class _UserEditDialog extends ConsumerStatefulWidget {
  final UserModel? user;
  final VoidCallback onSaved;
  const _UserEditDialog({this.user, required this.onSaved});

  @override
  ConsumerState<_UserEditDialog> createState() => _UserEditDialogState();
}

class _UserEditDialogState extends ConsumerState<_UserEditDialog> {
  final _name  = TextEditingController();
  final _email = TextEditingController();
  final _pass  = TextEditingController();
  int? _planId;
  DateTime? _expires;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.user != null) {
      _name.text  = widget.user!.fullName ?? '';
      _email.text = widget.user!.email;
      _planId     = widget.user!.planId;
      _expires    = widget.user!.planExpiresAt;
    }
  }

  @override
  void dispose() {
    _name.dispose(); _email.dispose(); _pass.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final body = <String, dynamic>{
        'full_name': _name.text.trim(),
        if (_planId != null) 'plan_id': _planId,
        if (_expires != null) 'plan_expires_at': _expires!.toIso8601String(),
      };
      if (widget.user == null) {
        body['email']    = _email.text.trim();
        body['password'] = _pass.text;
        await ApiClient.instance.post(ApiEndpoints.adminUsers, data: body);
      } else {
        await ApiClient.instance.patch(ApiEndpoints.adminUserById(widget.user!.id), data: body);
      }
      widget.onSaved();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.user == null;

    return AlertDialog(
      title: Text(isNew ? 'New User' : 'Edit User'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isNew) ...[
                TextField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'Email'),
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 14),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pass,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 14),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name'),
                style: const TextStyle(fontFamily: 'Inter', fontSize: 14),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: _planId,
                dropdownColor: AppColors.surface,
                decoration: const InputDecoration(labelText: 'Plan'),
                style: const TextStyle(fontSize: 13, color: AppColors.text, fontFamily: 'Inter'),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Sim — Rs.300')),
                  DropdownMenuItem(value: 2, child: Text('Fiber — Rs.600')),
                  DropdownMenuItem(value: 3, child: Text('Router — Rs.500')),
                ],
                onChanged: (v) => setState(() => _planId = v),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _expires == null
                      ? 'Set plan expiry date'
                      : 'Expires: ${DateFormat('MMM d, yyyy').format(_expires!)}',
                  style: const TextStyle(fontSize: 13, fontFamily: 'Inter'),
                ),
                trailing: const Icon(Icons.calendar_today, size: 16, color: AppColors.text3),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _expires ?? DateTime.now().add(const Duration(days: 30)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
                  );
                  if (picked != null) setState(() => _expires = picked);
                },
              ),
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
              : const Text('Save'),
        ),
      ],
    );
  }
}
