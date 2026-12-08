# LexwareOfficeClient.Dart

The Dart version of our [`LexOfficeClientSharp`](https://github.com/AndreasReitberger/LexOfficeClientSharp):
a client for the [Lexware Office](https://developers.lexware.io/docs/) (formerly lexoffice) Public API.

| Package | Path | Description |
| --- | --- | --- |
| `lexware_office_client` | [`src/`](src/) | Contacts, quotation and invoice drafts, files |

Built on [RestApiClient.Dart](https://github.com/AndreasReitberger/RestApiClient.Dart) (`ar_rest_api_client`).

## Status

Work in progress, see the [0.1.0 milestone](https://github.com/AndreasReitberger/LexwareOfficeClient.Dart/milestone/1).

## Usage

Create an API key in Lexware Office under "Public API". Until the package is published on pub.dev, add it as a git dependency:

```yaml
dependencies:
  lexware_office_client:
    git:
      url: https://github.com/AndreasReitberger/LexwareOfficeClient.Dart.git
      path: src
      ref: main
```

### Example

```dart
final lex = LexwareOfficeClient(apiKey: apiKey);
try {
  final profile = await lex.profile();
  print(profile.companyName);
} on LexwareException catch (e) {
  switch (e.cause) {
    case RestUnauthorizedException(): // wrong or revoked API key
    case RestRateLimitedException(): // more than 2 requests per second
    default:
  }
}
lex.close();
```

### Contacts

```dart
final page = await lex.contacts(customer: true, name: 'Druck');
final contact = await lex.contact(page.content.first.id!);
try {
  await lex.updateContact(contact.copyWith(note: 'Abholung im Laden'));
} on LexwareException catch (e) when (e.isConflict) {
  // Changed in Lexware Office in the meantime: read again and retry.
}
```

Contacts cannot be deleted through the API, so the package offers no delete.

### Quotation and invoice drafts

```dart
final draft = await lex.createInvoice(
  Invoice(
    voucherDate: DateTime.now(),
    address: VoucherAddress.contact(contactId),
    lineItems: [
      VoucherLineItem.custom(
        name: '3D print',
        quantity: 1,
        unitName: 'Stück',
        unitPrice: const UnitPrice.net(42.0, taxRatePercentage: 19),
      ),
    ],
    taxConditions: const TaxConditions(TaxType.net),
    shippingConditions: ShippingConditions(ShippingType.delivery, shippingDate: DateTime.now()),
  ),
);
final link = LexwareDeepLinks().invoiceEdit(draft.id); // open in Lexware Office
```

Upload the detailed calculation as a voucher file, or download the PDF of a finalized voucher:

```dart
final fileId = await lex.uploadVoucherFile(pdfBytes, filename: 'Kalkulation.pdf');
final pdf = await lex.invoicePdf(invoiceId); // finalized invoices only
```

Vouchers are created as drafts. `finalize: true` assigns a number and locks the voucher, so pass it only when the user explicitly asks for it.

The client keeps to the documented limit of 2 requests per second (token bucket) and retries `429` for reading requests.

## Development

```sh
cd src
dart pub get
dart format .
dart analyze --fatal-infos
dart test
```

## License

Apache License 2.0, see [LICENSE](LICENSE).
