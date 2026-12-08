# Notes for Claude

- The Dart package `lexware_office_client` is in `src/`. Run all commands
  there: `dart pub get`, `dart format .`, `dart analyze --fatal-infos`,
  `dart test`. CI checks formatting, so format after every edit.
- The repository root holds only README, LICENSE, CLAUDE.md, `.github/` and
  `docs/`. Source code always goes under `src/`.
- Pure Dart, no Flutter dependency. HTTP, auth, rate limiting (about 2
  requests per second) and errors come from `ar_rest_api_client`
  (https://github.com/AndreasReitberger/RestApiClient.Dart, git dependency,
  `path: src`), used by composition.
- API docs: https://developers.lexware.io/docs/ (lexoffice is now Lexware
  Office). Reference implementation:
  https://github.com/AndreasReitberger/LexOfficeClientSharp
- Never delete remote data and create quotations/invoices only as drafts
  unless the caller explicitly asks to finalize.
- Never log or put the API key into exception messages, `toString()` or
  fixtures. Tests use recorded, anonymised fixtures, never a real account.
- Public API is documented with `///` (very_good_analysis). Keep
  `packageVersion` in `lib/src/package_info.dart` in sync with `pubspec.yaml`
  and add an entry to `CHANGELOG.md`.
- Workflow: English GitHub issue first (type Task or Feature, assigned to
  AndreasReitberger, current milestone), branch `<issue number>-<title slug>`,
  PR with `Closes #<n>` assigned to AndreasReitberger. One issue at a time:
  wait for the merge before starting the next one.
