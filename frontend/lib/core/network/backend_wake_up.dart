import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Signature of a fire-and-forget backend warm-up hook.
typedef BackendWarmUp = Future<void> Function();

/// Silently wakes a sleeping cloud backend so the first optional Cloud AI
/// request does not pay the full cold-start latency.
///
/// Guarantees:
/// - Pings only when a cloud (`https`) backend URL is configured: an explicit
///   `BACKEND_BASE_URL` define, or the hosted default in release builds.
///   Debug and test builds without a define never touch the network.
/// - Sends a bare `GET /health` with no user data, tokens, or identifiers.
/// - Never throws and never blocks startup: every error and timeout is
///   swallowed, and the request is capped by [timeout] (<= 4 seconds).
class BackendWakeUp {
  const BackendWakeUp._();

  static const String hostedBaseUrl = 'https://trustcue-backend.onrender.com';
  static const Duration defaultTimeout = Duration(seconds: 4);

  /// Resolves the configured cloud base URL, or `null` when none applies.
  static String? resolveCloudBaseUrl({
    String define = const String.fromEnvironment('BACKEND_BASE_URL'),
    bool releaseMode = kReleaseMode,
  }) {
    final trimmed = define.trim().replaceAll(RegExp(r'/+$'), '');
    final candidate = trimmed.isNotEmpty
        ? trimmed
        : (releaseMode ? hostedBaseUrl : '');
    final uri = Uri.tryParse(candidate);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return candidate;
  }

  /// Pings `<baseUrl>/health` when a cloud URL is configured.
  ///
  /// Returns `true` only when the backend answered with a 2xx status; the
  /// result is informational and callers are expected to ignore it.
  static Future<bool> ping({
    String? baseUrl,
    http.Client? client,
    Duration timeout = defaultTimeout,
  }) async {
    final resolved = baseUrl ?? resolveCloudBaseUrl();
    if (resolved == null) return false;
    final effectiveTimeout = timeout > defaultTimeout
        ? defaultTimeout
        : timeout;
    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient
          .get(Uri.parse('$resolved/health'))
          .timeout(effectiveTimeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      if (client == null) httpClient.close();
    }
  }

  /// Default startup hook: pings the configured cloud backend, if any.
  static Future<void> warmUpIfConfigured() async {
    await ping();
  }
}
