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
