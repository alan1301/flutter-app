import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:http/http.dart' as http;

/// Server-Sent Events (SSE) client built on `package:http` for `/api/public/notifications/stream`.
///
/// Mirrors `ApiService.subscribeNotifications` and `useHotelController.js`:
/// - Sends `Accept: text/event-stream` and `Authorization: Bearer <token>`.
/// - Splits frames on `\n\n`, ignores `ping` and `connected` events, and decodes JSON payloads.
/// - Reconnects automatically after [reconnectDelay] (default 3.5 seconds).
class SseClient {
  SseClient({
    this.url = ApiConstants.sseNotificationsUrl,
    this.reconnectDelay = const Duration(milliseconds: 3500),
    http.Client Function()? clientFactory,
  }) : _clientFactory = clientFactory ?? http.Client.new;

  final String url;
  final Duration reconnectDelay;
  final http.Client Function() _clientFactory;

  http.Client? _activeClient;
  StreamSubscription<String>? _streamSub;
  Timer? _reconnectTimer;
  int _connectionGeneration = 0;
  bool _isStopped = true;
  bool _isDisposed = false;

  bool get isConnected => !_isStopped && !_isDisposed && _streamSub != null;

  /// Connects to the SSE endpoint and listens for `notification` JSON events.
  void connect({
    required String? token,
    required void Function(Map<String, dynamic> eventJson) onEvent,
    void Function()? onOpen,
    void Function(Object error)? onError,
    void Function()? onUnauthorized,
  }) {
    if (_isDisposed) return;

    _cleanupCurrentConnection();
    _isStopped = false;
    final generation = ++_connectionGeneration;

    _openStream(
      generation: generation,
      token: token,
      onEvent: onEvent,
      onOpen: onOpen,
      onError: onError,
      onUnauthorized: onUnauthorized,
    );
  }

  Future<void> _openStream({
    required int generation,
    required String? token,
    required void Function(Map<String, dynamic> eventJson) onEvent,
    void Function()? onOpen,
    void Function(Object error)? onError,
    void Function()? onUnauthorized,
  }) async {
    if (_isInvalidGeneration(generation)) return;

    final client = _clientFactory();
    _activeClient = client;

    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers['Accept'] = 'text/event-stream';
      request.headers['Cache-Control'] = 'no-cache';
      final trimmedToken = token?.trim();
      if (trimmedToken != null && trimmedToken.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $trimmedToken';
      }

      final response = await client.send(request);
      if (_isInvalidGeneration(generation)) {
        client.close();
        return;
      }

      if (response.statusCode == 401) {
        client.close();
        if (identical(_activeClient, client)) {
          _activeClient = null;
        }
        disconnect();
        onError?.call(StateError('SSE HTTP 401'));
        onUnauthorized?.call();
        return;
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        client.close();
        if (identical(_activeClient, client)) {
          _activeClient = null;
        }
        _handleDisconnect(
          generation: generation,
          error: StateError('SSE HTTP ${response.statusCode}'),
          token: token,
          onEvent: onEvent,
          onOpen: onOpen,
          onError: onError,
          onUnauthorized: onUnauthorized,
        );
        return;
      }

      onOpen?.call();

      var buffer = '';
      _streamSub = response.stream
          .transform(utf8.decoder)
          .listen(
            (chunk) {
              if (_isInvalidGeneration(generation)) return;
              buffer += chunk.replaceAll('\r\n', '\n');
              var sepIdx = buffer.indexOf('\n\n');
              while (sepIdx != -1) {
                final rawEvent = buffer.substring(0, sepIdx);
                buffer = buffer.substring(sepIdx + 2);
                sepIdx = buffer.indexOf('\n\n');
                _processRawFrame(rawEvent, onEvent);
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              _handleDisconnect(
                generation: generation,
                error: error,
                token: token,
                onEvent: onEvent,
                onOpen: onOpen,
                onError: onError,
                onUnauthorized: onUnauthorized,
              );
            },
            onDone: () {
              _handleDisconnect(
                generation: generation,
                error: StateError('SSE stream closed'),
                token: token,
                onEvent: onEvent,
                onOpen: onOpen,
                onError: onError,
                onUnauthorized: onUnauthorized,
              );
            },
            cancelOnError: true,
          );
    } catch (error) {
      _handleDisconnect(
        generation: generation,
        error: error,
        token: token,
        onEvent: onEvent,
        onOpen: onOpen,
        onError: onError,
        onUnauthorized: onUnauthorized,
      );
    }
  }

  void _processRawFrame(
    String rawEvent,
    void Function(Map<String, dynamic> eventJson) onEvent,
  ) {
    var eventName = 'message';
    final dataLines = <String>[];

    for (final line in rawEvent.split('\n')) {
      if (line.isEmpty || line.startsWith(':')) continue;
      if (line.startsWith('event:')) {
        eventName = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trim());
      }
    }

    if (dataLines.isEmpty ||
        eventName == 'ping' ||
        eventName == 'connected') {
      return;
    }

    // Accept `event: notification` and unnamed `message` frames carrying JSON.
    if (eventName != 'notification' && eventName != 'message') {
      return;
    }

    final rawData = dataLines.join('\n');
    try {
      final decoded = jsonDecode(rawData);
      if (decoded is Map<String, dynamic>) {
        onEvent(decoded);
      } else if (decoded is Map) {
        onEvent(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Ignore non-JSON SSE chunks
    }
  }

  void _handleDisconnect({
    required int generation,
    required Object error,
    required String? token,
    required void Function(Map<String, dynamic> eventJson) onEvent,
    void Function()? onOpen,
    void Function(Object error)? onError,
    void Function()? onUnauthorized,
  }) {
    if (_isInvalidGeneration(generation)) return;

    _cleanupCurrentConnection();
    onError?.call(error);

    if (_isInvalidGeneration(generation)) return;
    _reconnectTimer = Timer(reconnectDelay, () {
      if (_isInvalidGeneration(generation)) return;
      _openStream(
        generation: generation,
        token: token,
        onEvent: onEvent,
        onOpen: onOpen,
        onError: onError,
        onUnauthorized: onUnauthorized,
      );
    });
  }

  bool _isInvalidGeneration(int generation) =>
      _isDisposed || _isStopped || generation != _connectionGeneration;

  void _cleanupCurrentConnection() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    final sub = _streamSub;
    _streamSub = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }

    final client = _activeClient;
    _activeClient = null;
    client?.close();
  }

  /// Stops the current SSE stream and cancels any pending reconnect timer.
  void disconnect() {
    _isStopped = true;
    _connectionGeneration++;
    _cleanupCurrentConnection();
  }

  /// Permanently tears down the SSE client.
  void dispose() {
    _isDisposed = true;
    disconnect();
  }
}

/// Factory provider creating [SseClient] instances (overridable in tests).
final sseClientFactoryProvider = Provider<SseClient Function()>(
  (ref) => () => SseClient(),
);
