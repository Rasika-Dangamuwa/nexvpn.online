import 'dart:io';
import 'package:shelf/shelf_io.dart' as shelf_io;
import '../lib/config/app_config.dart';
import '../lib/router.dart';

void main(List<String> args) async {
  AppConfig.load();

  final handler = await buildApp();
  final port = AppConfig.port;
  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);

  print('NexVPN API running on http://0.0.0.0:$port');

  // Graceful shutdown
  ProcessSignal.sigterm.watch().listen((_) async {
    await server.close(force: false);
    exit(0);
  });
}
