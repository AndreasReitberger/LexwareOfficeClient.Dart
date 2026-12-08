import 'dart:convert';

import 'package:ar_rest_api_client/ar_rest_api_client.dart'
    show TokenBucketRateLimiter;
import 'package:ar_rest_api_client/testing.dart';
import 'package:http/http.dart' as http;
import 'package:lexware_office_client/lexware_office_client.dart';
import 'package:test/test.dart';

const _companyId = 'e9066f04-8cc7-4616-93f8-ac9ecc8479c8';
const _personId = '313ac3d0-1c7a-4a4f-9a32-1b0f7b1e9a10';

void main() {
  late FixtureClient fixtures;
  late LexwareOfficeClient lex;

  setUp(() {
    fixtures = FixtureClient.fromDirectory('test/fixtures/contacts');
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

  const newCustomer = Contact(
    roles: ContactRoles(isCustomer: true),
    company: ContactCompany(
      name: 'Filament & Co. KG',
      vatRegistrationId: 'DE987654321',
      contactPersons: [
        CompanyContactPerson(firstName: 'Lena', lastName: 'Beispiel'),
      ],
    ),
    addresses: ContactAddresses(
      billing: [
        ContactAddress(
          street: 'Druckerweg 3',
          zip: '04109',
          city: 'Leipzig',
          countryCode: 'DE',
        ),
      ],
    ),
    emailAddresses: ContactEmailAddresses(business: ['rechnung@example.com']),
    phoneNumbers: ContactPhoneNumbers(office: ['+49 341 555000']),
  );

  group('contacts', () {
    test('filters and parses a page', () async {
      final page = await lex.contacts(customer: true, name: 'Druck', size: 2);

      final url = fixtures.requests.single.url;
      expect(url.path, '/v1/contacts');
      expect(url.queryParameters, {
        'customer': 'true',
        'name': 'Druck',
        'page': '0',
        'size': '2',
      });
      expect(page.totalElements, 3);
      expect(page.isLast, isFalse);

      final company = page.content.first;
      expect(company.id, _companyId);
      expect(company.version, 3);
      expect(company.roles.isCustomer, isTrue);
      expect(company.roles.isVendor, isFalse);
      expect(company.roles.customerNumber, 10308);
      expect(company.displayName, 'Druckwerk Beispiel GmbH');
      expect(company.company!.vatRegistrationId, 'DE123456789');
      expect(company.company!.contactPersons.single.primary, isTrue);
      expect(company.addresses.billing.single.city, 'Berlin');
      expect(company.addresses.billing.single.supplement, 'Gebäude 2');
      expect(company.addresses.shipping.single.street, 'Lagerweg 5');
      expect(company.xRechnung!.buyerReference, '04011000-1234512345-35');
      expect(company.emailAddresses.all, ['info@example.com']);
      expect(company.phoneNumbers.fax, ['+49 30 1234599']);
      expect(company.note, 'Rechnungen per E-Mail');

      final person = page.content.last;
      expect(person.company, isNull);
      expect(person.displayName, 'Max Druckmann');
      expect(person.roles.vendorNumber, 70011);
      expect(person.emailAddresses.private, ['max@example.com']);
      expect(person.phoneNumbers.mobile, ['+49 170 1234567']);
      expect(person.archived, isTrue);
    });

    test('rejects too short name and email filters', () {
      expect(() => lex.contacts(name: 'Dr'), throwsArgumentError);
      expect(() => lex.contacts(email: 'a@'), throwsArgumentError);
      expect(fixtures.requests, isEmpty);
    });
  });

  group('contact', () {
    test('reads one contact', () async {
      final contact = await lex.contact(_personId);
      expect(contact.person!.lastName, 'Druckmann');
      expect(contact.version, 1);
    });

    test('reports a missing contact as not found', () async {
      await expectLater(
        lex.contact('00000000-0000-0000-0000-000000000000'),
        throwsA(
          isA<LexwareException>()
              .having((e) => e.isNotFound, 'isNotFound', isTrue)
              .having((e) => e.apiError?.traceId, 'traceId', isNotNull),
        ),
      );
    });
  });

  group('createContact', () {
    test('sends the contact without read-only fields', () async {
      final created = await lex.createContact(newCustomer);

      expect(fixtures.requests.single.method, 'POST');
      expect(sentJson(), {
        'version': 0,
        'roles': {'customer': <String, dynamic>{}},
        'company': {
          'name': 'Filament & Co. KG',
          'vatRegistrationId': 'DE987654321',
          'contactPersons': [
            {'firstName': 'Lena', 'lastName': 'Beispiel'},
          ],
        },
        'addresses': {
          'billing': [
            {
              'street': 'Druckerweg 3',
              'zip': '04109',
              'city': 'Leipzig',
              'countryCode': 'DE',
            },
          ],
        },
        'emailAddresses': {
          'business': ['rechnung@example.com'],
        },
        'phoneNumbers': {
          'office': ['+49 341 555000'],
        },
      });
      expect(created.id, '66196c43-baf3-4335-bfee-d610367059db');
      expect(created.version, 1);
      expect(created.resourceUri!.path, endsWith(created.id));
    });

    test('round-trips a read contact', () async {
      final page = await lex.contacts(customer: true, name: 'Druck', size: 2);
      final contact = page.content.first;
      final again = Contact.fromJson({
        ...contact.toJson(),
        'id': contact.id,
        'roles': {
          'customer': {'number': 10308},
        },
      });
      expect(again.toJson(), contact.toJson());
    });

    test('validates before sending', () {
      final invalid = <Contact>[
        const Contact(
          roles: ContactRoles(),
          person: ContactPerson(lastName: 'Ohne Rolle'),
        ),
        const Contact(roles: ContactRoles(isVendor: true)),
        const Contact(
          roles: ContactRoles(isCustomer: true),
          person: ContactPerson(lastName: 'Beides'),
          company: ContactCompany(name: 'Beides GmbH'),
        ),
        newCustomer.copyWith(
          emailAddresses: const ContactEmailAddresses(
            business: ['a@example.com', 'b@example.com'],
          ),
        ),
        newCustomer.copyWith(
          addresses: const ContactAddresses(
            billing: [ContactAddress(countryCode: '')],
          ),
        ),
        newCustomer.copyWith(id: _companyId),
      ];
      for (final contact in invalid) {
        expect(() => lex.createContact(contact), throwsArgumentError);
      }
      expect(fixtures.requests, isEmpty);
    });
  });

  group('updateContact', () {
    test('sends the read version and returns the new one', () async {
      final contact = await lex.contact(_personId);
      final updated = await lex.updateContact(
        contact.copyWith(note: 'Abholung im Laden'),
      );

      final request = fixtures.requests.last;
      expect(request.method, 'PUT');
      expect(request.url.path, '/v1/contacts/$_personId');
      expect(sentJson()['version'], 1);
      expect(sentJson()['note'], 'Abholung im Laden');
      expect(sentJson().containsKey('archived'), isFalse);
      expect(updated.version, 2);
    });

    test('reports a version conflict', () async {
      final contact = newCustomer.copyWith(id: _companyId, version: 2);
      await expectLater(
        lex.updateContact(contact),
        throwsA(
          isA<LexwareException>()
              .having((e) => e.isConflict, 'isConflict', isTrue)
              .having((e) => e.statusCode, 'statusCode', 409),
        ),
      );
      expect(fixtures.requests, hasLength(1), reason: 'PUT is not retried');
    });

    test('needs an id', () {
      expect(() => lex.updateContact(newCustomer), throwsArgumentError);
    });
  });
}
