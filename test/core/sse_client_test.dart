import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:http/http.dart' as http;

class _FakeStreamingHttpClient extends http.BaseClient {
  _FakeStreamingHttpClient(this.onSend);

  final Future<http.StreamedResponse> Function(http.BaseRequest request) onSend;
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return onSend(request);
  }

  @override
  void close() {
    closed = true;
    super.close();
  }
}

void main() {
  group('SseClient', () {
    test(
      'sends Bearer + Accept headers, splits on \\n\\n, ignores ping/connected, and parses notification JSON',
      () async {
        late http.BaseRequest capturedRequest;
        final controller = StreamController<List<int>>();
        final fakeClient = _FakeStreamingHttpClient((request) async {
          capturedRequest = request;
          return http.StreamedResponse(controller.stream, 200);
        });

        final sse = SseClient(
          url: 'http://example.test/api/public/notifications/stream',
          reconnectDelay: const Duration(milliseconds: 50),
          clientFactory: () => fakeClient,
        );

        var opened = false;
        final received = <Map<String, dynamic>>[];

        sse.connect(
          token: 'my-jwt-token',
          onOpen: () => opened = true,
          onEvent: received.add,
        );

        await Future<void>.delayed(Duration.zero);

        expect(opened, isTrue);
        expect(capturedRequest.method, 'GET');
        expect(
          capturedRequest.headers['Authorization'],
          'Bearer my-jwt-token',
        );
        expect(
          capturedRequest.headers['Accept'],
          'text/event-stream',
        );

        // Emit connected + ping (both must be ignored) and a split notification frame
        controller.add(
          utf8.encode(
            'event: connected\n'
            'data: {"type":"CONNECTED"}\n\n'
            'event: ping\n'
            'data: keepalive\n\n'
            'id: evt-1\r\n'
            'event: notification\r\n'
            'data: {"eventId":"evt-1","type":"BOOKING_CREATED",',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(received, isEmpty);

        controller.add(
          utf8.encode(
            '"data":{"id":"BK-101","customerName":"Nguyễn An"}}\r\n\r\n',
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(received.length, 1);
        expect(received.first['eventId'], 'evt-1');
        expect(received.first['type'], 'BOOKING_CREATED');
        expect((received.first['data'] as Map)['id'], 'BK-101');

        sse.dispose();
        await controller.close();
        expect(fakeClient.closed, isTrue);
      },
    );

    test(
      'auto-reconnects after reconnectDelay when stream closes or fails, and stops on disconnect',
      () async {
        var attemptCount = 0;
        final secondController = StreamController<List<int>>();

        final sse = SseClient(
          url: 'http://example.test/api/public/notifications/stream',
          reconnectDelay: const Duration(milliseconds: 30),
          clientFactory: () => _FakeStreamingHttpClient((_) async {
            attemptCount++;
            if (attemptCount == 1) {
              return http.StreamedResponse(
                Stream<List<int>>.fromIterable([]),
                503,
              );
            }
            return http.StreamedResponse(secondController.stream, 200);
          }),
        );

        final errors = <Object>[];
        var openCount = 0;
        final events = <Map<String, dynamic>>[];

        sse.connect(
          token: 'jwt-1',
          onOpen: () => openCount++,
          onError: errors.add,
          onEvent: events.add,
        );

        // Wait for initial 503 error + 30ms reconnect delay
        await Future<void>.delayed(const Duration(milliseconds: 90));

        expect(attemptCount, 2);
        expect(errors.length, 1);
        expect(openCount, 1);

        secondController.add(
          utf8.encode(
            'event: notification\n'
            'data: {"type":"ROOM_UPDATED","data":{"id":"101","status":"Trống"}}\n\n',
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(events.length, 1);
        expect(events.first['type'], 'ROOM_UPDATED');

        sse.disconnect();
        await secondController.close();

        // Ensure no further reconnect attempts happen after disconnect
        await Future<void>.delayed(const Duration(milliseconds: 70));
        expect(attemptCount, 2);
      },
    );
  });
}
