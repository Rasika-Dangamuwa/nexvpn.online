import 'package:dio/dio.dart';

// Web stub — browsers enforce certificate validation, so IP-based retry is skipped.
HttpClientAdapter? createIpFallbackAdapter(String ip) => null;
