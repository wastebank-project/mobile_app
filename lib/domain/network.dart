import 'dart:async';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Thrown instead of the raw `SocketException` / `ClientException` when a
/// request fails because the device cannot reach the network (no WiFi / data,
/// DNS lookup failed, network unreachable).
class NoInternetException implements Exception {
  const NoInternetException();

  static const String message = 'Tidak ada koneksi internet';

  @override
  String toString() => message;
}

/// HTTP client used for every `http.get/post/...` and `MultipartRequest.send()`
/// in the app (installed in `main()` via `http.runWithClient`).
///
/// When a request fails at the socket level it calls [onNoInternet] (shows the
/// dialog) and rethrows a [NoInternetException], so existing `catch (e)` blocks
/// that display `e.toString()` show a readable message.
class NetworkAwareClient extends http.BaseClient {
  NetworkAwareClient({required this.onNoInternet, http.Client? inner})
      // IOClient, not http.Client(): inside runWithClient, http.Client()
      // would return this class again.
      : _inner = inner ?? IOClient();

  final http.Client _inner;
  final void Function() onNoInternet;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    try {
      return await _inner.send(request);
    } on SocketException {
      // IOClient wraps SocketException in a ClientException that also
      // implements SocketException, so this catches both.
      onNoInternet();
      throw const NoInternetException();
    }
  }

  @override
  void close() => _inner.close();
}

/// Checks whether the backend host can be resolved, without going through
/// [NetworkAwareClient] (so it never opens the dialog by itself).
Future<bool> hasInternetConnection() async {
  final backendHost =
      Uri.tryParse(dotenv.maybeGet('BASE_URL_BACKEND')?.trim() ?? '')?.host;
  final host =
      (backendHost == null || backendHost.isEmpty) ? 'google.com' : backendHost;
  try {
    final result =
        await InternetAddress.lookup(host).timeout(const Duration(seconds: 5));
    return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
  } on SocketException {
    return false;
  } on TimeoutException {
    return false;
  }
}
