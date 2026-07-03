import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';

void main() {
  runApp(const ProviderScope(child: NexVPNApp()));
}

class NexVPNApp extends ConsumerStatefulWidget {
  const NexVPNApp({super.key});
  @override
  ConsumerState<NexVPNApp> createState() => _NexVPNAppState();
}

class _NexVPNAppState extends ConsumerState<NexVPNApp> {
  @override
  void initState() {
    super.initState();
    // Restore session from stored tokens on startup
    Future.microtask(() => ref.read(authProvider.notifier).loadFromStorage());
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'NexVPN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
    );
  }
}
