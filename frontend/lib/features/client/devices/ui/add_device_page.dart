import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/models/server_model.dart';
import '../providers/device_provider.dart';

class AddDevicePage extends ConsumerStatefulWidget {
  const AddDevicePage({super.key});
  @override
  ConsumerState<AddDevicePage> createState() => _AddDevicePageState();
}

class _AddDevicePageState extends ConsumerState<AddDevicePage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  ServerModel? _selectedServer;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_selectedServer == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please select a server')));
      return;
    }
    setState(() => _saving = true);
    try {
      await addDevice(_name.text.trim(), _selectedServer!.id);
      ref.refresh(devicesProvider);
      if (mounted) context.go('/my-vpns');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final serversAsync = ref.watch(clientServersProvider);
    final w = MediaQuery.of(context).size.width;
    final isNarrow = w < 480;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg2,
        elevation: 0,
        title: const Text('Add Device', style: TextStyle(fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/my-vpns'),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isNarrow ? 16 : 24,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(isNarrow ? 16 : 28),
              decoration: BoxDecoration(
                color: AppColors.bg2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border2),
              ),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('New Device',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    const Text('A unique UUID will be generated automatically.',
                        style: TextStyle(fontSize: 13, color: AppColors.text2, fontFamily: 'Inter')),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _name,
                      style: const TextStyle(color: AppColors.text, fontFamily: 'Inter', fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'Device name',
                        hintText: 'e.g. My Phone, Home Laptop',
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Name required' : null,
                    ),
                    const SizedBox(height: 20),
                    const Text('Select Server',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600,
                            color: AppColors.text3, letterSpacing: 0.8)),
                    const SizedBox(height: 8),
                    serversAsync.when(
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(color: AppColors.accent),
                        ),
                      ),
                      error: (e, _) => Text('Could not load servers: $e',
                          style: const TextStyle(color: AppColors.red, fontFamily: 'Inter')),
                      data: (servers) {
                        if (servers.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Text(
                              'No servers available. Contact admin.',
                              style: TextStyle(color: AppColors.text2, fontFamily: 'Inter', fontSize: 13),
                            ),
                          );
                        }
                        return Column(
                          children: servers.map((s) {
                            final selected = _selectedServer?.id == s.id;
                            return GestureDetector(
                              onTap: () => setState(() => _selectedServer = s),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0x126C63FF)
                                      : AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: selected ? AppColors.accent : AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Text(s.flag, style: const TextStyle(fontSize: 22)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(s.name,
                                              style: const TextStyle(
                                                  fontSize: 14, fontWeight: FontWeight.w500),
                                              overflow: TextOverflow.ellipsis),
                                          Text('${s.protocol.toUpperCase()} · Port ${s.port}',
                                              style: const TextStyle(
                                                  fontSize: 12, color: AppColors.text2,
                                                  fontFamily: 'Inter')),
                                        ],
                                      ),
                                    ),
                                    if (selected)
                                      const Icon(Icons.check_circle,
                                          color: AppColors.accent, size: 20),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: _saving
                          ? const SizedBox(
                              width: 20, height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Create Device'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
