/// Links that open documents in the Lexware Office web app.
///
/// Edit links of finalized vouchers redirect to the view page; unknown ids
/// redirect to the voucher list.
final class LexwareDeepLinks {
  /// Creates links for the app at [appBaseUri].
  new({Uri? appBaseUri}) : appBaseUri = appBaseUri ?? defaultAppBaseUri;

  /// Base URI of the Lexware Office web app.
  static final Uri defaultAppBaseUri = Uri.parse('https://app.lexware.de');

  /// Base URI used for the links.
  final Uri appBaseUri;

  Uri _link(String resource, String action, String id) => appBaseUri.replace(
    pathSegments: [
      ...appBaseUri.pathSegments.where((s) => s.isNotEmpty),
      'permalink',
      resource,
      action,
      id,
    ],
  );

  /// Opens the invoice with [id].
  Uri invoiceView(String id) => _link('invoices', 'view', id);

  /// Opens the invoice draft with [id] for editing.
  Uri invoiceEdit(String id) => _link('invoices', 'edit', id);

  /// Opens the quotation with [id].
  Uri quotationView(String id) => _link('quotations', 'view', id);

  /// Opens the quotation draft with [id] for editing.
  Uri quotationEdit(String id) => _link('quotations', 'edit', id);

  /// Opens the contact with [id].
  Uri contactView(String id) => _link('contacts', 'view', id);
}
