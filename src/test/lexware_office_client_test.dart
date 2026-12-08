import 'dart:convert';

import 'package:ar_rest_api_client/ar_rest_api_client.dart'
    show RestDecodeException, RetryPolicy, TokenBucketRateLimiter;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lexware_office_client/lexware_office_client.dart';
import 'package:test/test.dart';

const Map<String, Object> _profile = {
  'organizationId': 'aa93e8a8-2aa3-470b-b914-caad8a255dd8',
  'companyName': 'Druckerei Beispiel',
  'created': {
    'userId': '1aea30bb-f7e6-4a47-b4b4-5a5d1d6b6e5b',
    'userName': 'Max Muster',
    'userEmail': 'max@example.com',
    'date': '2026-01-15T10:00:00.000+01:00',
  },
  'connectionId': '3dea098b-a0c4-4a5b-8f2a-6b3a1c36f0b4',
  'taxType': 'net',
  'smallBusiness': false,
};

void main() {
  late List<http.Request> requests;

  LexwareOfficeClient client(
    http.Response Function(http.Request request, int call) respond, {
    RetryPolicy? retry,
  }) {
    requests = [];
    return LexwareOfficeClient(
      apiKey: 'test-key',
      retry: retry,
      rateLimiter: TokenBucketRateLimiter.perSecond(100),
      httpClient: MockClient((request) async {
        requests.add(request);
        return respond(request, requests.length);
      }),
    );
  }

  http.Response json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  test('uses the public API base URL', () {
    expect(
      LexwareOfficeClient.defaultBaseUri.toString(),
      'https://api.lexware.io/v1/',
    );
  });

  test('profile sends the API key as bearer token', () async {
    final lex = client((_, _) => json(_profile));
    final profile = await lex.profile();
    final request = requests.single;
    expect(request.url.toString(), 'https://api.lexware.io/v1/profile');
    expect(request.headers['authorization'], 'Bearer test-key');
    expect(request.headers['accept'], 'application/json');
    expect(profile.organizationId, _profile['organizationId']);
    expect(profile.companyName, 'Druckerei Beispiel');
    expect(profile.taxType, 'net');
    expect(profile.smallBusiness, isFalse);
    expect(profile.createdBy, 'Max Muster');
    expect(profile.createdAt, DateTime.utc(2026, 1, 15, 9));
    expect(profile.raw['connectionId'], isNotNull);
  });

  test('getPage sends page and size and parses the page', () async {
    final lex = client(
      (_, _) => json({
        'content': [
          {'id': 'a'},
          {'id': 'b'},
        ],
        'first': false,
        'last': true,
        'totalPages': 3,
        'totalElements': 52,
        'number': 2,
        'size': 25,
      }),
    );
    final page = await lex.getPage(
      'contacts',
      (j) => j['id'] as String,
      page: 2,
      size: 25,
      query: {'customer': true},
    );
    expect(requests.single.url.queryParameters, {
      'customer': 'true',
      'page': '2',
      'size': '25',
    });
    expect(page.content, ['a', 'b']);
    expect(page.isLast, isTrue);
    expect(page.isFirst, isFalse);
    expect(page.totalElements, 52);
  });

  group('errors', () {
    test(
      '401 becomes LexwareException with RestUnauthorizedException',
      () async {
        final lex = client((_, _) => json({'message': 'Unauthorized'}, 401));
        await expectLater(
          lex.profile(),
          throwsA(
            isA<LexwareException>()
                .having(
                  (e) => e.cause,
                  'cause',
                  isA<RestUnauthorizedException>(),
                )
                .having((e) => e.statusCode, 'status', 401)
                .having((e) => '$e', 'text', isNot(contains('test-key'))),
          ),
        );
      },
    );

    test('parses regular error bodies', () async {
      final lex = client(
        (_, _) => json({
          'timestamp': '2026-12-08T08:00:00.000+01:00',
          'status': 406,
          'error': 'Not Acceptable',
          'path': '/v1/contacts',
          'traceId': '90d78d0777be',
          'message': 'Validation failed for request.',
          'details': [
            {
              'violation': 'NOTNULL',
              'field': 'roles',
              'message': 'darf nicht leer sein',
            },
          ],
        }, 406),
      );
      final error = await lex.profile().then<LexwareException?>(
        (_) => null,
        onError: (Object e) => e as LexwareException,
      );
      expect(error!.apiError!.message, 'Validation failed for request.');
      expect(error.apiError!.traceId, '90d78d0777be');
      expect(error.apiError!.issues.single.field, 'roles');
      expect(error.apiError!.issues.single.violation, 'NOTNULL');
    });

    test('parses legacy IssueList bodies', () {
      final error = LexwareApiError.tryParse({
        'requestId': '75d4dad6-6ccb-40fd-8c22-797f2d421d98',
        'IssueList': [
          {
            'i18nKey': 'missing_entity',
            'source': 'company and person',
            'type': 'validation_failure',
          },
        ],
      });
      expect(error!.traceId, '75d4dad6-6ccb-40fd-8c22-797f2d421d98');
      expect(error.issues.single.message, 'missing_entity');
      expect(error.issues.single.field, 'company and person');
      expect(LexwareApiError.tryParse({'id': 'x'}), isNull);
      expect(LexwareApiError.tryParse('text'), isNull);
    });

    test('409 conflict is reported as RestConflictException', () async {
      final lex = client((_, _) => json({'message': 'Conflict'}, 409));
      await expectLater(
        lex.profile(),
        throwsA(
          isA<LexwareException>().having(
            (e) => e.cause,
            'cause',
            isA<RestConflictException>(),
          ),
        ),
      );
    });

    test('unexpected bodies become LexwareException', () async {
      final lex = client((_, _) => json(['not', 'an', 'object']));
      await expectLater(
        lex.profile(),
        throwsA(
          isA<LexwareException>().having(
            (e) => e.cause,
            'cause',
            isA<RestDecodeException>(),
          ),
        ),
      );
    });

    test('network errors become LexwareException', () async {
      final lex = LexwareOfficeClient(
        apiKey: 'k',
        httpClient: MockClient((_) => throw http.ClientException('offline')),
        retry: RetryPolicy.none,
      );
      await expectLater(
        lex.profile(),
        throwsA(
          isA<LexwareException>().having(
            (e) => e.cause,
            'cause',
            isA<RestUnreachableException>(),
          ),
        ),
      );
    });
  });

  test('retries 429 responses of GET requests', () async {
    final lex = client(
      (_, call) => call == 1
          ? http.Response('', 429, headers: {'retry-after': '0'})
          : json(_profile),
      retry: RetryPolicy(baseDelay: Duration.zero, jitter: 0),
    );
    expect((await lex.profile()).companyName, 'Druckerei Beispiel');
    expect(requests, hasLength(2));
  });
}
