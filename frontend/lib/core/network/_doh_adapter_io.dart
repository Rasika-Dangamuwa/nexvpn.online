import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

// Mobile/desktop: accept the server's cert even when connecting by bare IP.
// Safe because we obtained the IP via encrypted DoH (1.1.1.1), not from
// a potentially poisoned local DNS resolver.
HttpClientAdapter? createIpFallbackAdapter(String ip) {
  return IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient();
      client.badCertificateCallback = (cert, host, port) => host == ip;
      return client;
    },
  );
}
