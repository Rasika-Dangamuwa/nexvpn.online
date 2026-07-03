import 'dart:convert';
import 'package:shelf/shelf.dart';

Response ok(dynamic data) => Response.ok(
      jsonEncode({'status': 'ok', 'data': data}),
      headers: {'content-type': 'application/json'},
    );

Response created(dynamic data) => Response(
      201,
      body: jsonEncode({'status': 'ok', 'data': data}),
      headers: {'content-type': 'application/json'},
    );

Response noContent() => Response(204);

Response badRequest(String message) => Response(
      400,
      body: jsonEncode({'status': 'error', 'message': message}),
      headers: {'content-type': 'application/json'},
    );

Response unauthorized([String message = 'Unauthorized']) => Response(
      401,
      body: jsonEncode({'status': 'error', 'message': message}),
      headers: {'content-type': 'application/json'},
    );

Response forbidden([String message = 'Forbidden']) => Response(
      403,
      body: jsonEncode({'status': 'error', 'message': message}),
      headers: {'content-type': 'application/json'},
    );

Response notFound([String message = 'Not found']) => Response(
      404,
      body: jsonEncode({'status': 'error', 'message': message}),
      headers: {'content-type': 'application/json'},
    );

Response conflict(String message) => Response(
      409,
      body: jsonEncode({'status': 'error', 'message': message}),
      headers: {'content-type': 'application/json'},
    );

Response serverError(String message) => Response(
      500,
      body: jsonEncode({'status': 'error', 'message': message}),
      headers: {'content-type': 'application/json'},
    );
