import 'dart:io';

import 'package:dio/dio.dart';

/// Whether [error] means the connection failed or dropped, rather than the
/// server rejecting the request.
bool isConnectionFailure(DioException error) => switch (error.type) {
  DioExceptionType.connectionError ||
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout => true,
  _ => isTransferDropped(error),
};

/// Whether [error] is a transfer cut off by the socket, HTTP or TLS layer,
/// which Dio surfaces as an `unknown` type wrapping that error. Unlike a
/// failed connection, it may affect only one host.
bool isTransferDropped(DioException error) =>
    error.type == DioExceptionType.unknown &&
    (error.error is SocketException ||
        error.error is HttpException ||
        error.error is TlsException);

/// Describes [error] for logs and stored error messages. Dio leaves
/// `message` null when it wraps a lower-level error, which would otherwise
/// hide the actual cause.
String describeDioError(DioException error) =>
    error.message ?? error.error?.toString() ?? error.type.name;
