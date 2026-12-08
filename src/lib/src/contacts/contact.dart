/// A customer and/or vendor in Lexware Office (`/v1/contacts`).
///
/// A contact is either a [company] or a [person] and has at least one role.
/// The API accepts at most one entry per address, email and phone list and
/// one company contact person when creating or updating; [validate] checks
/// these rules.
final class Contact {
  /// Creates a contact. Leave [id] empty and [version] at 0 for new ones.
  const new({
    required this.roles,
    this.id,
    this.organizationId,
    this.version = 0,
    this.company,
    this.person,
    this.addresses = const ContactAddresses(),
    this.xRechnung,
    this.emailAddresses = const ContactEmailAddresses(),
    this.phoneNumbers = const ContactPhoneNumbers(),
    this.note,
    this.archived = false,
  });

  /// Parses a contact from the API.
  factory fromJson(Map<String, dynamic> json) => Contact(
    id: json['id'] as String?,
    organizationId: json['organizationId'] as String?,
    version: json['version'] as int? ?? 0,
    roles: ContactRoles.fromJson(_map(json['roles'])),
    company: json['company'] == null
        ? null
        : ContactCompany.fromJson(_map(json['company'])),
    person: json['person'] == null
        ? null
        : ContactPerson.fromJson(_map(json['person'])),
    addresses: ContactAddresses.fromJson(_map(json['addresses'])),
    xRechnung: json['xRechnung'] == null
        ? null
        : ContactXRechnung.fromJson(_map(json['xRechnung'])),
    emailAddresses: ContactEmailAddresses.fromJson(
      _map(json['emailAddresses']),
    ),
    phoneNumbers: ContactPhoneNumbers.fromJson(_map(json['phoneNumbers'])),
    note: json['note'] as String?,
    archived: json['archived'] as bool? ?? false,
  );

  /// Id, `null` before the contact is created.
  final String? id;

  /// Organisation the contact belongs to (read-only).
  final String? organizationId;

  /// Version for optimistic locking; an update with an outdated version
  /// fails with `409 Conflict`.
  final int version;

  /// Customer and vendor role.
  final ContactRoles roles;

  /// Company details, if the contact is a company.
  final ContactCompany? company;

  /// Person details, if the contact is a private person.
  final ContactPerson? person;

  /// Billing and shipping addresses.
  final ContactAddresses addresses;

  /// Data for XRechnung e-invoices.
  final ContactXRechnung? xRechnung;

  /// Email addresses.
  final ContactEmailAddresses emailAddresses;

  /// Phone numbers.
  final ContactPhoneNumbers phoneNumbers;

  /// Note, at most 1000 characters.
  final String? note;

  /// Whether the contact is archived (read-only).
  final bool archived;

  /// Display name: the company name or the person's full name.
  String get displayName =>
      company?.name ??
      [person?.firstName, person?.lastName].whereType<String>().join(' ');

  /// Throws an [ArgumentError] if the API would reject the contact.
  void validate() {
    if (!roles.isCustomer && !roles.isVendor) {
      throw ArgumentError.value(roles, 'roles', 'needs customer or vendor');
    }
    if ((company == null) == (person == null)) {
      throw ArgumentError('A contact is either a company or a person');
    }
    if ((company?.contactPersons.length ?? 0) > 1) {
      throw ArgumentError('At most one company contact person');
    }
    final lists = <String, List<Object>>{
      'addresses.billing': addresses.billing,
      'addresses.shipping': addresses.shipping,
      ...emailAddresses._lists('emailAddresses'),
      ...phoneNumbers._lists('phoneNumbers'),
    };
    for (final MapEntry(key: name, value: list) in lists.entries) {
      if (list.length > 1) throw ArgumentError('At most one entry in $name');
    }
    for (final address in [...addresses.billing, ...addresses.shipping]) {
      if (address.countryCode.isEmpty) {
        throw ArgumentError('Every address needs a countryCode');
      }
    }
    if ((note?.length ?? 0) > 1000) {
      throw ArgumentError('note is longer than 1000 characters');
    }
  }

  /// JSON for create and update requests, without read-only fields.
  Map<String, dynamic> toJson() => {
    'version': version,
    'roles': roles.toJson(),
    if (company case final company?) 'company': company.toJson(),
    if (person case final person?) 'person': person.toJson(),
    if (!addresses.isEmpty) 'addresses': addresses.toJson(),
    if (xRechnung case final xRechnung?) 'xRechnung': xRechnung.toJson(),
    if (!emailAddresses.isEmpty) 'emailAddresses': emailAddresses.toJson(),
    if (!phoneNumbers.isEmpty) 'phoneNumbers': phoneNumbers.toJson(),
    'note': ?note,
  };

  /// A copy with the given fields replaced.
  Contact copyWith({
    String? id,
    int? version,
    ContactRoles? roles,
    ContactCompany? company,
    ContactPerson? person,
    ContactAddresses? addresses,
    ContactXRechnung? xRechnung,
    ContactEmailAddresses? emailAddresses,
    ContactPhoneNumbers? phoneNumbers,
    String? note,
  }) => Contact(
    id: id ?? this.id,
    organizationId: organizationId,
    version: version ?? this.version,
    roles: roles ?? this.roles,
    company: company ?? this.company,
    person: person ?? this.person,
    addresses: addresses ?? this.addresses,
    xRechnung: xRechnung ?? this.xRechnung,
    emailAddresses: emailAddresses ?? this.emailAddresses,
    phoneNumbers: phoneNumbers ?? this.phoneNumbers,
    note: note ?? this.note,
    archived: archived,
  );

  @override
  String toString() => 'Contact($id, v$version)';
}

/// Customer and vendor role of a [Contact].
final class ContactRoles {
  /// Creates roles.
  const new({this.isCustomer = false, this.isVendor = false})
    : customerNumber = null,
      vendorNumber = null;

  const new _read({
    required this.isCustomer,
    required this.isVendor,
    this.customerNumber,
    this.vendorNumber,
  });

  /// Parses `roles`.
  factory fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    final vendor = json['vendor'];
    return ContactRoles._read(
      isCustomer: customer != null,
      isVendor: vendor != null,
      customerNumber: customer is Map ? customer['number'] as int? : null,
      vendorNumber: vendor is Map ? vendor['number'] as int? : null,
    );
  }

  /// Whether the contact is a customer.
  final bool isCustomer;

  /// Whether the contact is a vendor.
  final bool isVendor;

  /// Customer number assigned by Lexware Office (read-only).
  final int? customerNumber;

  /// Vendor number assigned by Lexware Office (read-only).
  final int? vendorNumber;

  /// JSON without the read-only numbers.
  Map<String, dynamic> toJson() => {
    if (isCustomer) 'customer': <String, dynamic>{},
    if (isVendor) 'vendor': <String, dynamic>{},
  };

  @override
  String toString() => 'ContactRoles(customer: $isCustomer, vendor: $isVendor)';
}

/// Company details of a [Contact].
final class ContactCompany {
  /// Creates company details.
  const new({
    required this.name,
    this.taxNumber,
    this.vatRegistrationId,
    this.allowTaxFreeInvoices,
    this.contactPersons = const [],
  });

  /// Parses `company`.
  factory fromJson(Map<String, dynamic> json) => ContactCompany(
    name: json['name'] as String,
    taxNumber: json['taxNumber'] as String?,
    vatRegistrationId: json['vatRegistrationId'] as String?,
    allowTaxFreeInvoices: json['allowTaxFreeInvoices'] as bool?,
    contactPersons: [
      for (final p in _list(json['contactPersons']))
        CompanyContactPerson.fromJson(p),
    ],
  );

  /// Company name.
  final String name;

  /// Tax number (Steuernummer).
  final String? taxNumber;

  /// VAT registration id (USt-IdNr.).
  final String? vatRegistrationId;

  /// Whether invoices to this company may be tax free.
  final bool? allowTaxFreeInvoices;

  /// Contact persons; the API accepts one when writing.
  final List<CompanyContactPerson> contactPersons;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'name': name,
    'taxNumber': ?taxNumber,
    'vatRegistrationId': ?vatRegistrationId,
    'allowTaxFreeInvoices': ?allowTaxFreeInvoices,
    if (contactPersons.isNotEmpty)
      'contactPersons': [for (final p in contactPersons) p.toJson()],
  };
}

/// A contact person of a [ContactCompany].
final class CompanyContactPerson {
  /// Creates a contact person.
  const new({
    required this.lastName,
    this.salutation,
    this.firstName,
    this.primary,
    this.emailAddress,
    this.phoneNumber,
  });

  /// Parses an entry of `contactPersons`.
  factory fromJson(Map<String, dynamic> json) => CompanyContactPerson(
    salutation: json['salutation'] as String?,
    firstName: json['firstName'] as String?,
    lastName: json['lastName'] as String,
    primary: json['primary'] as bool?,
    emailAddress: json['emailAddress'] as String?,
    phoneNumber: json['phoneNumber'] as String?,
  );

  /// Salutation, for example `Frau` or `Herr`.
  final String? salutation;

  /// First name.
  final String? firstName;

  /// Last name.
  final String lastName;

  /// Whether this is the primary contact person.
  final bool? primary;

  /// Email address.
  final String? emailAddress;

  /// Phone number.
  final String? phoneNumber;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'salutation': ?salutation,
    'firstName': ?firstName,
    'lastName': lastName,
    'primary': ?primary,
    'emailAddress': ?emailAddress,
    'phoneNumber': ?phoneNumber,
  };
}

/// Person details of a private-person [Contact].
final class ContactPerson {
  /// Creates person details.
  const new({required this.lastName, this.salutation, this.firstName});

  /// Parses `person`.
  factory fromJson(Map<String, dynamic> json) => ContactPerson(
    salutation: json['salutation'] as String?,
    firstName: json['firstName'] as String?,
    lastName: json['lastName'] as String,
  );

  /// Salutation, for example `Frau` or `Herr`.
  final String? salutation;

  /// First name.
  final String? firstName;

  /// Last name.
  final String lastName;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'salutation': ?salutation,
    'firstName': ?firstName,
    'lastName': lastName,
  };
}

/// A postal address.
final class ContactAddress {
  /// Creates an address. [countryCode] is ISO 3166 alpha-2, for example
  /// `DE`.
  const new({
    required this.countryCode,
    this.supplement,
    this.street,
    this.zip,
    this.city,
  });

  /// Parses an address.
  factory fromJson(Map<String, dynamic> json) => ContactAddress(
    supplement: json['supplement'] as String?,
    street: json['street'] as String?,
    zip: json['zip'] as String?,
    city: json['city'] as String?,
    countryCode: json['countryCode'] as String? ?? '',
  );

  /// Address supplement, for example `c/o`.
  final String? supplement;

  /// Street and house number.
  final String? street;

  /// Postal code.
  final String? zip;

  /// City.
  final String? city;

  /// Country code (ISO 3166 alpha-2).
  final String countryCode;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'supplement': ?supplement,
    'street': ?street,
    'zip': ?zip,
    'city': ?city,
    'countryCode': countryCode,
  };
}

/// Billing and shipping addresses of a [Contact].
final class ContactAddresses {
  /// Creates addresses.
  const new({this.billing = const [], this.shipping = const []});

  /// Parses `addresses`.
  factory fromJson(Map<String, dynamic> json) => ContactAddresses(
    billing: [
      for (final a in _list(json['billing'])) ContactAddress.fromJson(a),
    ],
    shipping: [
      for (final a in _list(json['shipping'])) ContactAddress.fromJson(a),
    ],
  );

  /// Billing addresses.
  final List<ContactAddress> billing;

  /// Shipping addresses.
  final List<ContactAddress> shipping;

  /// Whether there is no address.
  bool get isEmpty => billing.isEmpty && shipping.isEmpty;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    if (billing.isNotEmpty) 'billing': [for (final a in billing) a.toJson()],
    if (shipping.isNotEmpty) 'shipping': [for (final a in shipping) a.toJson()],
  };
}

/// XRechnung data of a [Contact].
final class ContactXRechnung {
  /// Creates XRechnung data.
  const new({this.buyerReference, this.vendorNumberAtCustomer});

  /// Parses `xRechnung`.
  factory fromJson(Map<String, dynamic> json) => ContactXRechnung(
    buyerReference: json['buyerReference'] as String?,
    vendorNumberAtCustomer: json['vendorNumberAtCustomer'] as String?,
  );

  /// Buyer reference (Leitweg-ID) for customers.
  final String? buyerReference;

  /// Own vendor number at the customer.
  final String? vendorNumberAtCustomer;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'buyerReference': ?buyerReference,
    'vendorNumberAtCustomer': ?vendorNumberAtCustomer,
  };
}

/// Email addresses of a [Contact] by kind.
final class ContactEmailAddresses {
  /// Creates email addresses.
  const new({
    this.business = const [],
    this.office = const [],
    this.private = const [],
    this.other = const [],
  });

  /// Parses `emailAddresses`.
  factory fromJson(Map<String, dynamic> json) => ContactEmailAddresses(
    business: _strings(json['business']),
    office: _strings(json['office']),
    private: _strings(json['private']),
    other: _strings(json['other']),
  );

  /// Business addresses.
  final List<String> business;

  /// Office addresses.
  final List<String> office;

  /// Private addresses.
  final List<String> private;

  /// Other addresses.
  final List<String> other;

  /// All addresses, business first.
  List<String> get all => [...business, ...office, ...private, ...other];

  /// Whether there is no address.
  bool get isEmpty => all.isEmpty;

  Map<String, List<String>> _lists(String prefix) => {
    '$prefix.business': business,
    '$prefix.office': office,
    '$prefix.private': private,
    '$prefix.other': other,
  };

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    for (final MapEntry(:key, :value) in _lists('').entries)
      if (value.isNotEmpty) key.substring(1): value,
  };
}

/// Phone numbers of a [Contact] by kind.
final class ContactPhoneNumbers {
  /// Creates phone numbers.
  const new({
    this.business = const [],
    this.office = const [],
    this.mobile = const [],
    this.private = const [],
    this.fax = const [],
    this.other = const [],
  });

  /// Parses `phoneNumbers`.
  factory fromJson(Map<String, dynamic> json) => ContactPhoneNumbers(
    business: _strings(json['business']),
    office: _strings(json['office']),
    mobile: _strings(json['mobile']),
    private: _strings(json['private']),
    fax: _strings(json['fax']),
    other: _strings(json['other']),
  );

  /// Business numbers.
  final List<String> business;

  /// Office numbers.
  final List<String> office;

  /// Mobile numbers.
  final List<String> mobile;

  /// Private numbers.
  final List<String> private;

  /// Fax numbers.
  final List<String> fax;

  /// Other numbers.
  final List<String> other;

  /// Whether there is no number.
  bool get isEmpty => _lists('').values.every((l) => l.isEmpty);

  Map<String, List<String>> _lists(String prefix) => {
    '$prefix.business': business,
    '$prefix.office': office,
    '$prefix.mobile': mobile,
    '$prefix.private': private,
    '$prefix.fax': fax,
    '$prefix.other': other,
  };

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    for (final MapEntry(:key, :value) in _lists('').entries)
      if (value.isNotEmpty) key.substring(1): value,
  };
}

Map<String, dynamic> _map(Object? value) =>
    value is Map<String, dynamic> ? value : const {};

List<Map<String, dynamic>> _list(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : const [];

List<String> _strings(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];
