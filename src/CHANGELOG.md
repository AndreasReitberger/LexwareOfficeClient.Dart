## 0.0.5

- `uploadVoucherFile` (`POST /v1/files`, multipart, `type=voucher`) with
  checks for empty files, the 5 MB limit and the content type (PDF, JPEG,
  PNG, XML).
- `renderInvoiceDocument`, `renderQuotationDocument`, `downloadFile`
  (`LexwareFile`, progress) and the shortcuts `invoicePdf`, `quotationPdf`.

## 0.0.4

- Quotations and invoices: `createQuotation`, `createInvoice` (drafts unless
  `finalize: true` is passed explicitly), `quotation(id)`, `invoice(id)`.
- Models `Quotation`, `Invoice`, `VoucherAddress` (contact or manual),
  `VoucherLineItem` (custom, text), `UnitPrice` (net/gross), `TotalPrice`,
  `TaxAmount`, `TaxConditions` (`TaxType`), `PaymentConditions`,
  `ShippingConditions` with `validate()` before sending.
- `voucherList()` filtered by `VoucherType` and `VoucherStatus`.
- `LexwareDeepLinks` to open vouchers and contacts in the web app.

## 0.0.3

- Contacts: `contacts()` (filters email, name, number, customer, vendor;
  paged), `contact(id)`, `createContact`, `updateContact` with optimistic
  locking. No delete, the API does not allow it.
- Models `Contact`, `ContactRoles`, `ContactCompany`,
  `CompanyContactPerson`, `ContactPerson`, `ContactAddress(es)`,
  `ContactXRechnung`, `ContactEmailAddresses`, `ContactPhoneNumbers` with
  `validate()` for the API's write rules.
- `LexwareResource` (result of create/update), `sendObject`,
  `LexwareException.isConflict` and `isNotFound`.

## 0.0.2

- `LexwareOfficeClient` on `ar_rest_api_client`: bearer API key, base URL
  `https://api.lexware.io/v1/`, token bucket with 2 requests per second, retry
  of 429/502/503/504 for reading requests.
- `profile()`, `getObject`, `getPage` (`LexwarePage`).
- `LexwareException` with the `RestException` cause and the parsed Lexware
  error body (`LexwareApiError`, regular and legacy `IssueList`).

## 0.0.1

- Package structure, CI and repository conventions.
