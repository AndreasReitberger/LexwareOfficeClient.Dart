import 'dart:convert';
import 'dart:typed_data';

import 'package:ar_rest_api_client/ar_rest_api_client.dart'
    show TokenBucketRateLimiter;
import 'package:ar_rest_api_client/testing.dart';
import 'package:http/http.dart' as http;
import 'package:lexware_office_client/lexware_office_client.dart';
import 'package:test/test.dart';

const _invoiceId = 'a1b2c3d4-0000-4000-8000-00000000f1a1';
const _fileId = 'b26e1d73-19ff-46b1-8929-09d8d73fb816';

void main() {
  late FixtureClient fixtures;
  late LexwareOfficeClient lex;

  setUp(() {
    fixtures = FixtureClient.fromDirectory('test/fixtures/files');
    lex = LexwareOfficeClient(
      apiKey: 'test-key',
      httpClient: fixtures,
      rateLimiter: TokenBucketRateLimiter.perSecond(100),
    );
  });

  tearDown(() {
    expect(fixtures.unmatched, isEmpty);
    lex.close();
  });

  final pdf = Uint8List.fromList(utf8.encode('%PDF-1.7 calculation'));

  group('uploadVoucherFile', () {
    test('sends a multipart voucher upload', () async {
      final id = await lex.uploadVoucherFile(pdf, filename: 'Kalkulation.pdf');

      expect(id, '8118c402-1f20-4a1b-9fd8-8c4a8f2d1a01');
      final request = fixtures.requests.single as http.MultipartRequest;
      expect(request.url.path, '/v1/files');
      expect(request.fields, {'type': 'voucher'});
      final file = request.files.single;
      expect(file.field, 'file');
      expect(file.filename, 'Kalkulation.pdf');
      expect(file.contentType.mimeType, 'application/pdf');
      expect(file.length, pdf.length);
    });

    test('derives the content type from the extension', () async {
      await lex.uploadVoucherFile(pdf, filename: 'beleg.JPG');
      final request = fixtures.requests.single as http.MultipartRequest;
      expect(request.files.single.contentType.mimeType, 'image/jpeg');
    });

    test('checks size and type before sending', () {
      expect(
        () => lex.uploadVoucherFile(Uint8List(0), filename: 'leer.pdf'),
        throwsArgumentError,
      );
      expect(
        () => lex.uploadVoucherFile(
          Uint8List(LexwareFiles.maxUploadBytes + 1),
          filename: 'gross.pdf',
        ),
        throwsArgumentError,
      );
      expect(
        () => lex.uploadVoucherFile(pdf, filename: 'notiz.txt'),
        throwsArgumentError,
      );
      expect(
        () => lex.uploadVoucherFile(
          pdf,
          filename: 'x.pdf',
          contentType: 'text/plain',
        ),
        throwsArgumentError,
      );
      expect(fixtures.requests, isEmpty);
    });
  });

  test('invoicePdf renders and downloads the document', () async {
    final file = await lex.invoicePdf(_invoiceId);

    expect(fixtures.requests.map((r) => r.url.path), [
      '/v1/invoices/$_invoiceId/document',
      '/v1/files/$_fileId',
    ]);
    expect(fixtures.requests.last.headers['accept'], 'application/pdf');
    expect(file.id, _fileId);
    expect(file.contentType, 'application/pdf');
    expect(utf8.decode(file.bytes), startsWith('%PDF-1.7'));
  });

  test('downloadFile reports progress', () async {
    final progress = <int>[];
    await lex.downloadFile(
      _fileId,
      onProgress: (done, _) => progress.add(done),
    );
    expect(progress.last, greaterThan(0));
  });

  test('a missing document is reported as not found', () async {
    await expectLater(
      lex.quotationPdf('00000000-0000-0000-0000-000000000000'),
      throwsA(
        isA<LexwareException>().having((e) => e.isNotFound, 'isNotFound', true),
      ),
    );
  });
}
