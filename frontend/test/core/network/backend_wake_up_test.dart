import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trustcue_mobile/core/network/backend_wake_up.dart';

void main() {
  group('BackendWakeUp', () {
    test('resolves no cloud URL in debug/test builds without a define', () {
      expect(
        BackendWakeUp.resolveCloudBaseUrl(define: '', releaseMode: false),
        isNull,
      );
      expect(BackendWakeUp.resolveCloudBaseUrl(), isNull);
    });

    test('resolves the hosted URL in release and ignores non-https', () {
      expect(
        BackendWakeUp.resolveCloudBaseUrl(define: '', releaseMode: true),
        BackendWakeUp.hostedBaseUrl,
      );
      expect(
        BackendWakeUp.resolveCloudBaseUrl(
          define: 'http://10.0.2.2:8000',
          releaseMode: true,
        ),
        isNull,
      );
      expect(
        BackendWakeUp.resolveCloudBaseUrl(
          define: 'https://api.example.test/',
          releaseMode: false,
        ),
        'https://api.example.test',
      );
    });

    test(
      'skips the network entirely when no cloud URL is configured',
      () async {
        var calls = 0;
        final client = MockClient((_) async {
          calls++;
          return http.Response('ok', 200);
        });
        expect(await BackendWakeUp.ping(client: client), isFalse);
        expect(calls, 0);
      },
    );

    test('sends a bare GET /health to the configured backend', () async {
      Uri? hit;
      final client = MockClient((request) async {
        hit = request.url;
        expect(request.method, 'GET');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response('{"status":"ok"}', 200);
      });
      final ok = await BackendWakeUp.ping(
        baseUrl: 'https://api.example.test',
        client: client,
      );
      expect(ok, isTrue);
      expect(hit.toString(), 'https://api.example.test/health');
    });

    test('swallows errors and times out within the cap', () async {
      final failing = MockClient((_) async => throw http.ClientException('x'));
      expect(
        await BackendWakeUp.ping(
          baseUrl: 'https://api.example.test',
          client: failing,
        ),
        isFalse,
      );

      final hanging = MockClient((_) => Completer<http.Response>().future);
      final watch = Stopwatch()..start();
      expect(
        await BackendWakeUp.ping(
          baseUrl: 'https://api.example.test',
          client: hanging,
          timeout: const Duration(milliseconds: 50),
        ),
        isFalse,
      );
      expect(watch.elapsed, lessThan(const Duration(seconds: 4)));
    });
  });
}
