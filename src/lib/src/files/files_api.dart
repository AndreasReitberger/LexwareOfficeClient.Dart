import 'dart:typed_data';

import 'package:ar_rest_api_client/ar_rest_api_client.dart'
    show ProgressCallback, RestCancelToken, RestFile;
import 'package:lexware_office_client/src/lexware_office_client.dart';

/// A file downloaded from Lexware Office.
final class LexwareFile {
  /// Creates a file.
  const new({required this.id, required this.bytes, this.contentType});

  /// File id.
  final String id;

  /// Content.
  final Uint8List bytes;

  /// Content type, for example `application/pdf`.
  final String? contentType;

  @override
  String toString() => 'LexwareFile($id, $contentType, ${bytes.length} B)';
}

/// Files endpoint (`/v1/files`) and voucher documents.
extension LexwareFiles on LexwareOfficeClient {
  /// Largest file the API accepts (5 MB).
  static const int maxUploadBytes = 5 * 1024 * 1024;

  /// Content types the API accepts for vouchers, by file extension.
  static const uploadContentTypes = {
    'pdf': 'application/pdf',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'xml': 'application/xml',
  };

  /// Uploads [bytes] as a voucher file (`type=voucher`) and returns its id.
  ///
  /// The content type comes from [contentType] or the extension of
  /// [filename]. Throws an [ArgumentError] for empty files, files over
  /// [maxUploadBytes] and unsupported types, before any request is sent.
  Future<String> uploadVoucherFile(
    Uint8List bytes, {
    required String filename,
    String? contentType,
    RestCancelToken? cancelToken,
  }) {
    if (bytes.isEmpty) throw ArgumentError.value(filename, 'bytes', 'empty');
    if (bytes.length > maxUploadBytes) {
      throw ArgumentError.value(
        bytes.length,
        'bytes',
        'larger than $maxUploadBytes bytes',
      );
    }
    final extension = filename.contains('.')
        ? filename.substring(filename.lastIndexOf('.') + 1).toLowerCase()
        : '';
    final type = contentType ?? uploadContentTypes[extension];
    if (type == null || !uploadContentTypes.containsValue(type)) {
      throw ArgumentError.value(
        contentType ?? filename,
        'contentType',
        'must be one of ${uploadContentTypes.values.toSet().join(', ')}',
      );
    }
    return guard<String>(() async {
      final response = await rest.upload(
        'files',
        files: [
          RestFile.bytes('file', bytes, filename: filename, contentType: type),
        ],
        fields: const {'type': 'voucher'},
        cancelToken: cancelToken,
      );
      return checked(response)
          .decodeObject<String>((json) => json['id'] as String);
    });
  }

  /// Renders the PDF of the invoice [id] and returns its file id.
  ///
  /// Only finalized invoices have a document; drafts fail.
  Future<String> renderInvoiceDocument(
    String id, {
    RestCancelToken? cancelToken,
  }) => _render('invoices', id, cancelToken);

  /// Renders the PDF of the quotation [id] and returns its file id.
  ///
  /// Only finalized quotations have a document; drafts fail.
  Future<String> renderQuotationDocument(
    String id, {
    RestCancelToken? cancelToken,
  }) => _render('quotations', id, cancelToken);

  /// Downloads the file [id], by default as PDF.
  Future<LexwareFile> downloadFile(
    String id, {
    String accept = 'application/pdf',
    ProgressCallback? onProgress,
    RestCancelToken? cancelToken,
  }) => guard<LexwareFile>(() async {
    final response = checked(
      await rest.download(
        'files/${Uri.encodeComponent(id)}',
        headers: {'accept': accept},
        onProgress: onProgress,
        cancelToken: cancelToken,
      ),
    );
    return LexwareFile(
      id: id,
      bytes: response.bodyBytes,
      contentType: response.contentType,
    );
  });

  /// Renders and downloads the PDF of the invoice [id].
  Future<LexwareFile> invoicePdf(String id, {RestCancelToken? cancelToken}) =>
      renderInvoiceDocument(
        id,
        cancelToken: cancelToken,
      ).then((fileId) => downloadFile(fileId, cancelToken: cancelToken));

  /// Renders and downloads the PDF of the quotation [id].
  Future<LexwareFile> quotationPdf(String id, {RestCancelToken? cancelToken}) =>
      renderQuotationDocument(
        id,
        cancelToken: cancelToken,
      ).then((fileId) => downloadFile(fileId, cancelToken: cancelToken));

  Future<String> _render(
    String resource,
    String id,
    RestCancelToken? cancelToken,
  ) => getObject(
    '$resource/${Uri.encodeComponent(id)}/document',
    (json) => json['documentFileId'] as String,
    cancelToken: cancelToken,
  );
}
