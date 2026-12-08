import 'dart:convert';

import 'package:ar_rest_api_client/ar_rest_api_client.dart'
    show TokenBucketRateLimiter;
import 'package:ar_rest_api_client/testing.dart';
import 'package:http/http.dart' as http;
import 'package:lexware_office_client/lexware_office_client.dart';
import 'package:test/test.dart';

const _invoiceId = 'e9f3a5c1-6b0d-4a7e-9d42-7a1f0c3b2d10';
const _quotationId = '424f784e-1f4e-439e-8f71-19673e6d6583';
const _contactId = 'e9066f04-8cc7-4616-93f8-ac9ecc8479c8';

void main() {
  late FixtureClient fixtures;
  late LexwareOfficeClient lex;

  setUp(() {
    fixtures = FixtureClient.fromDirectory('test/fixtures/vouchers');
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

  Map<String, dynamic> sentJson() =>
      jsonDecode((fixtures.requests.last as http.Request).body)
          as Map<String, dynamic>;

  const printJob = VoucherLineItem.custom(
    name: '3D-Druck Halterung',
    description: 'PETG, 0,2 mm Schichthöhe',
    quantity: 4,
    unitName: 'Stück',
    unitPrice: UnitPrice.net(12.5, taxRatePercentage: 19),
  );

  final invoice = Invoice(
    voucherDate: DateTime.utc(2026, 12, 8),
    address: const VoucherAddress.contact(_contactId),
    lineItems: [
      printJob,
      const VoucherLineItem.text(name: 'Versand', description: 'Abholung'),
    ],
    taxConditions: const TaxConditions(TaxType.net),
    shippingConditions: ShippingConditions(
      ShippingType.delivery,
      shippingDate: DateTime.utc(2026, 12, 5),
    ),
    paymentConditions: const PaymentConditions(
      paymentTermLabel: 'Zahlbar in 14 Tagen',
      paymentTermDuration: 14,
    ),
    title: 'Rechnung',
  );

  group('createInvoice', () {
    test('creates a draft by default', () async {
      final created = await lex.createInvoice(invoice);

      final request = fixtures.requests.single;
      expect(request.method, 'POST');
      expect(request.url.path, '/v1/invoices');
      expect(request.url.queryParameters, isEmpty, reason: 'no finalize');
      expect(sentJson(), {
        'voucherDate': '2026-12-08T00:00:00.000+00:00',
        'address': {'contactId': _contactId},
        'lineItems': [
          {
            'type': 'custom',
            'name': '3D-Druck Halterung',
            'description': 'PETG, 0,2 mm Schichthöhe',
            'quantity': 4.0,
            'unitName': 'Stück',
            'unitPrice': {
              'currency': 'EUR',
              'netAmount': 12.5,
              'taxRatePercentage': 19.0,
            },
          },
          {'type': 'text', 'name': 'Versand', 'description': 'Abholung'},
        ],
        'totalPrice': {'currency': 'EUR'},
        'taxConditions': {'taxType': 'net'},
        'paymentConditions': {
          'paymentTermLabel': 'Zahlbar in 14 Tagen',
          'paymentTermDuration': 14,
        },
        'title': 'Rechnung',
        'shippingConditions': {
          'shippingType': 'delivery',
          'shippingDate': '2026-12-05T00:00:00.000+00:00',
        },
      });
      expect(created.id, _invoiceId);
    });

    test('finalizes only when asked', () async {
      await lex.createInvoice(invoice, finalize: true);
      expect(fixtures.requests.single.url.queryParameters, {
        'finalize': 'true',
      });
    });

    test('validates before sending', () {
      final invalid = <Invoice>[
        Invoice(
          voucherDate: DateTime(2026),
          address: const VoucherAddress.contact(_contactId),
          lineItems: const [],
          taxConditions: const TaxConditions(TaxType.net),
          shippingConditions: const ShippingConditions(ShippingType.none),
        ),
        Invoice(
          voucherDate: DateTime(2026),
          address: const VoucherAddress.contact(_contactId),
          lineItems: [printJob],
          taxConditions: const TaxConditions(TaxType.gross),
          shippingConditions: const ShippingConditions(ShippingType.none),
        ),
        Invoice(
          voucherDate: DateTime(2026),
          address: const VoucherAddress.contact(_contactId),
          lineItems: [printJob],
          taxConditions: const TaxConditions(TaxType.net),
          shippingConditions: const ShippingConditions(ShippingType.none),
          id: _invoiceId,
        ),
      ];
      for (final voucher in invalid) {
        expect(() => lex.createInvoice(voucher), throwsArgumentError);
      }
      expect(fixtures.requests, isEmpty);
    });
  });

  test('invoice parses a draft', () async {
    final read = await lex.invoice(_invoiceId);
    expect(read.isDraft, isTrue);
    expect(read.voucherNumber, isNull);
    expect(read.address.contactId, _contactId);
    expect(read.address.city, 'Berlin');
    expect(read.lineItems.first.lineItemAmount, 50);
    expect(read.lineItems.first.unitPrice!.grossAmount, 14.88);
    expect(read.lineItems.last.type, LineItemType.text);
    expect(read.totalPrice.totalGrossAmount, 59.5);
    expect(read.taxAmounts.single.taxAmount, 9.5);
    expect(read.paymentConditions!.discountPercentage, 2);
    expect(read.paymentConditions!.discountRange, 7);
    expect(read.shippingConditions.shippingType, ShippingType.delivery);
    expect(read.shippingConditions.shippingDate, DateTime.utc(2026, 12, 4, 23));
  });

  group('quotations', () {
    test('creates a gross quotation with manual address', () async {
      final quotation = Quotation(
        voucherDate: DateTime.utc(2026, 12, 8),
        expirationDate: DateTime.utc(2027, 1, 7),
        address: const VoucherAddress.manual(
          name: 'Max Druckmann',
          countryCode: 'DE',
        ),
        lineItems: [
          const VoucherLineItem.custom(
            name: 'Prototyp',
            quantity: 1,
            unitName: 'Stück',
            unitPrice: UnitPrice.gross(119, taxRatePercentage: 19),
          ),
        ],
        taxConditions: const TaxConditions(TaxType.gross),
      );
      final created = await lex.createQuotation(quotation);

      expect(fixtures.requests.single.url.path, '/v1/quotations');
      expect(sentJson()['expirationDate'], '2027-01-07T00:00:00.000+00:00');
      expect(sentJson()['address'], {
        'name': 'Max Druckmann',
        'countryCode': 'DE',
      });
      expect(sentJson().containsKey('shippingConditions'), isFalse);
      expect(created.id, _quotationId);
    });

    test('reads a quotation', () async {
      final read = await lex.quotation(_quotationId);
      expect(read.isDraft, isFalse);
      expect(read.voucherNumber, 'AG0042');
      expect(read.expirationDate, DateTime.utc(2027, 1, 6, 23));
      expect(read.taxConditions.taxType, TaxType.gross);
    });

    test('rejects a manual address without country', () {
      final quotation = Quotation(
        voucherDate: DateTime(2026),
        address: VoucherAddress.fromJson(const {'name': 'Ohne Land'}),
        lineItems: [printJob],
        taxConditions: const TaxConditions(TaxType.net),
      );
      expect(() => lex.createQuotation(quotation), throwsArgumentError);
    });
  });

  group('voucherList', () {
    test('filters by type and status', () async {
      final page = await lex.voucherList(
        types: {VoucherType.invoice, VoucherType.quotation},
        statuses: {VoucherStatus.draft, VoucherStatus.open},
      );
      expect(fixtures.requests.single.url.queryParameters, {
        'voucherType': 'invoice,quotation',
        'voucherStatus': 'draft,open',
        'page': '0',
      });
      expect(page.content, hasLength(2));
      final draft = page.content.first;
      expect(draft.voucherType, 'invoice');
      expect(draft.voucherStatus, 'draft');
      expect(draft.contactName, 'Druckwerk Beispiel GmbH');
      expect(draft.openAmount, 59.5);
      expect(page.content.last.voucherNumber, 'AG0042');
    });

    test('needs at least one type', () {
      expect(() => lex.voucherList(types: const {}), throwsArgumentError);
    });
  });

  test('deep links open documents in the web app', () {
    final links = LexwareDeepLinks();
    expect(
      links.invoiceEdit(_invoiceId).toString(),
      'https://app.lexware.de/permalink/invoices/edit/$_invoiceId',
    );
    expect(
      links.quotationView(_quotationId).toString(),
      'https://app.lexware.de/permalink/quotations/view/$_quotationId',
    );
    expect(
      LexwareDeepLinks(
        appBaseUri: Uri.parse('https://app.example.test/office/'),
      ).contactView(_contactId).toString(),
      'https://app.example.test/office/permalink/contacts/view/$_contactId',
    );
  });
}
