## 0.0.2

- `LexwareOfficeClient` on `ar_rest_api_client`: bearer API key, base URL
  `https://api.lexware.io/v1/`, token bucket with 2 requests per second, retry
  of 429/502/503/504 for reading requests.
- `profile()`, `getObject`, `getPage` (`LexwarePage`).
- `LexwareException` with the `RestException` cause and the parsed Lexware
  error body (`LexwareApiError`, regular and legacy `IssueList`).

## 0.0.1

- Package structure, CI and repository conventions.
