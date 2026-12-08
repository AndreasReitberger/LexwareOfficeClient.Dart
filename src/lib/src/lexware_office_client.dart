import 'package:ar_rest_api_client/ar_rest_api_client.dart'
    hide packageName, packageVersion;
import 'package:http/http.dart' as http;
import 'package:lexware_office_client/src/lexware_error.dart';
import 'package:lexware_office_client/src/lexware_page.dart';
import 'package:lexware_office_client/src/lexware_profile.dart';
import 'package:lexware_office_client/src/package_info.dart';

/// Client for the Lexware Office Public API.
///
/// Authenticates with the user's API key (created in Lexware Office under
/// "Public API") and keeps to the documented limit of 2 requests per second
/// with a token bucket; `429` and `5xx` gateway errors of reading requests
/// are retried with backoff. Errors are thrown as [LexwareException].
class LexwareOfficeClient {
  /// Creates a client for [apiKey].
  ///
  /// [httpClient], [retry] and [rateLimiter] can be replaced, for example in
  /// tests. A [rateLimiter] shared by several clients of the same account
  /// keeps the account-wide limit.
  new({
    required String apiKey,
    Uri? baseUri,
    http.Client? httpClient,
    RetryPolicy? retry,
    RestRateLimiter? rateLimiter,
    Duration timeout = const Duration(seconds: 30),
  }) : rest = RestApiClient(
         baseUri: baseUri ?? defaultBaseUri,
         httpClient: httpClient,
         auth: BearerAuth(apiKey),
         retry: retry ?? RetryPolicy(),
         rateLimiter: rateLimiter ?? TokenBucketRateLimiter.perSecond(2),
         timeout: timeout,
         userAgent: '$packageName/$packageVersion',
       );

  /// Base URI of the public API.
  static final Uri defaultBaseUri = Uri.parse('https://api.lexware.io/v1/');

  /// The underlying REST client, for endpoints this package does not cover.
  final RestApiClient rest;

  /// Reads the organisation profile; use it to test the API key.
  Future<LexwareProfile> profile({RestCancelToken? cancelToken}) =>
      getObject('profile', LexwareProfile.fromJson, cancelToken: cancelToken);

  /// `GET` [path] and converts the JSON object with [fromJson].
  ///
  /// Throws a [LexwareException] for error responses, network errors and
  /// unexpected bodies.
  Future<T> getObject<T>(
    String path,
    T Function(Map<String, dynamic> json) fromJson, {
    Map<String, Object?>? query,
    RestCancelToken? cancelToken,
  }) => guard<T>(() async {
    final response = await rest.get(
      path,
      query: query,
      cancelToken: cancelToken,
    );
    return checked(response).decodeObject<T>(fromJson);
  });

  /// Sends [body] as JSON with [method] to [path] and converts the JSON
  /// object of the response with [fromJson].
  ///
  /// Writing requests are not retried, so a resource is never created
  /// twice.
  Future<T> sendObject<T>(
    RestMethod method,
    String path,
    Object body,
    T Function(Map<String, dynamic> json) fromJson, {
    Map<String, Object?>? query,
    RestCancelToken? cancelToken,
  }) => guard<T>(() async {
    final response = await rest.send(
      method,
      path,
      body: RestBody.json(body),
      query: query,
      cancelToken: cancelToken,
    );
    return checked(response).decodeObject<T>(fromJson);
  });

  /// `GET` a paged list at [path] (`page` starts at 0).
  Future<LexwarePage<T>> getPage<T>(
    String path,
    T Function(Map<String, dynamic> json) item, {
    int page = 0,
    int? size,
    Map<String, Object?>? query,
    RestCancelToken? cancelToken,
  }) => getObject(
    path,
    (json) => LexwarePage.fromJson(json, item),
    query: {...?query, 'page': page, 'size': ?size},
    cancelToken: cancelToken,
  );

  /// Returns [response] if it is a 2xx response, otherwise throws a
  /// [LexwareException] with the parsed Lexware error body.
  RestResponse checked(RestResponse response) {
    final error = RestException.fromResponse(response);
    if (error == null) return response;
    LexwareApiError? apiError;
    try {
      apiError = LexwareApiError.tryParse(response.json);
    } on RestDecodeException {
      apiError = null;
    }
    throw LexwareException(error, apiError: apiError);
  }

  /// Runs [call] and wraps [RestException]s in [LexwareException]s.
  Future<T> guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on RestException catch (error) {
      throw LexwareException(error);
    }
  }

  /// Closes the underlying HTTP client if this instance created it.
  void close() => rest.close();
}
