/// Building blocks shared by quotations and invoices.
///
/// Amounts are `double`s as the API sends them; Lexware Office rounds and
/// calculates the totals of a voucher itself.
library;

/// Recipient address of a voucher: a [contactId] or a manual address.
final class VoucherAddress {
  /// Address taken from the contact with [contactId].
  const new contact(String this.contactId)
    : name = null,
      supplement = null,
      street = null,
      zip = null,
      city = null,
      countryCode = null,
      contactPerson = null;

  /// A one-time address without a contact. [countryCode] is ISO 3166
  /// alpha-2, for example `DE`.
  const new manual({
    required String this.name,
    required String this.countryCode,
    this.supplement,
    this.street,
    this.zip,
    this.city,
    this.contactPerson,
  }) : contactId = null;

  const new _read({
    this.contactId,
    this.name,
    this.supplement,
    this.street,
    this.zip,
    this.city,
    this.countryCode,
    this.contactPerson,
  });

  /// Parses `address`.
  factory fromJson(Map<String, dynamic> json) => VoucherAddress._read(
    contactId: json['contactId'] as String?,
    name: json['name'] as String?,
    supplement: json['supplement'] as String?,
    street: json['street'] as String?,
    zip: json['zip'] as String?,
    city: json['city'] as String?,
    countryCode: json['countryCode'] as String?,
    contactPerson: json['contactPerson'] as String?,
  );

  /// Id of the contact the address is taken from.
  final String? contactId;

  /// Recipient name.
  final String? name;

  /// Address supplement.
  final String? supplement;

  /// Street and house number.
  final String? street;

  /// Postal code.
  final String? zip;

  /// City.
  final String? city;

  /// Country code (ISO 3166 alpha-2).
  final String? countryCode;

  /// Contact person shown on the voucher.
  final String? contactPerson;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'contactId': ?contactId,
    'name': ?name,
    'supplement': ?supplement,
    'street': ?street,
    'zip': ?zip,
    'city': ?city,
    'countryCode': ?countryCode,
    'contactPerson': ?contactPerson,
  };
}

/// Kind of a [VoucherLineItem].
enum LineItemType {
  /// Free item with name, quantity and price.
  custom,

  /// Text line without price.
  text,

  /// Article of type material (needs an article id).
  material,

  /// Article of type service (needs an article id).
  service;

  /// Parses `type`; unknown values become [custom].
  static LineItemType parse(Object? value) => values.firstWhere(
    (t) => t.name == value,
    orElse: () => LineItemType.custom,
  );
}

/// Price per unit of a [VoucherLineItem].
final class UnitPrice {
  /// A net price, for vouchers with tax type `net`.
  const new net(
    double this.netAmount, {
    required this.taxRatePercentage,
    this.currency = 'EUR',
  }) : grossAmount = null;

  /// A gross price, for vouchers with tax type `gross`.
  const new gross(
    double this.grossAmount, {
    required this.taxRatePercentage,
    this.currency = 'EUR',
  }) : netAmount = null;

  const new _read({
    required this.currency,
    required this.taxRatePercentage,
    this.netAmount,
    this.grossAmount,
  });

  /// Parses `unitPrice`.
  factory fromJson(Map<String, dynamic> json) => UnitPrice._read(
    currency: json['currency'] as String? ?? 'EUR',
    netAmount: (json['netAmount'] as num?)?.toDouble(),
    grossAmount: (json['grossAmount'] as num?)?.toDouble(),
    taxRatePercentage: (json['taxRatePercentage'] as num?)?.toDouble() ?? 0,
  );

  /// Currency, only `EUR` is supported by the API.
  final String currency;

  /// Net amount per unit.
  final double? netAmount;

  /// Gross amount per unit.
  final double? grossAmount;

  /// Tax rate in percent, for example 19 or 7.
  final double taxRatePercentage;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'currency': currency,
    'netAmount': ?netAmount,
    'grossAmount': ?grossAmount,
    'taxRatePercentage': taxRatePercentage,
  };
}

/// One line of a quotation or invoice.
final class VoucherLineItem {
  /// A free item, for example one print job.
  const new custom({
    required String this.name,
    required double this.quantity,
    required String this.unitName,
    required UnitPrice this.unitPrice,
    this.description,
    this.discountPercentage,
  }) : type = LineItemType.custom,
       id = null,
       lineItemAmount = null;

  /// A text line without price.
  const new text({required String this.name, this.description})
    : type = LineItemType.text,
      id = null,
      quantity = null,
      unitName = null,
      unitPrice = null,
      discountPercentage = null,
      lineItemAmount = null;

  const new _read({
    required this.type,
    this.id,
    this.name,
    this.description,
    this.quantity,
    this.unitName,
    this.unitPrice,
    this.discountPercentage,
    this.lineItemAmount,
  });

  /// Parses an entry of `lineItems`.
  factory fromJson(Map<String, dynamic> json) => VoucherLineItem._read(
    type: LineItemType.parse(json['type']),
    id: json['id'] as String?,
    name: json['name'] as String?,
    description: json['description'] as String?,
    quantity: (json['quantity'] as num?)?.toDouble(),
    unitName: json['unitName'] as String?,
    unitPrice: json['unitPrice'] is Map<String, dynamic>
        ? UnitPrice.fromJson(json['unitPrice'] as Map<String, dynamic>)
        : null,
    discountPercentage: (json['discountPercentage'] as num?)?.toDouble(),
    lineItemAmount: (json['lineItemAmount'] as num?)?.toDouble(),
  );

  /// Kind of line.
  final LineItemType type;

  /// Article id for [LineItemType.material] and [LineItemType.service].
  final String? id;

  /// Name.
  final String? name;

  /// Description below the name.
  final String? description;

  /// Quantity.
  final double? quantity;

  /// Unit, for example `Stück` or `Stunde`.
  final String? unitName;

  /// Price per unit.
  final UnitPrice? unitPrice;

  /// Discount in percent.
  final double? discountPercentage;

  /// Total of the line calculated by Lexware Office (read-only).
  final double? lineItemAmount;

  /// JSON for requests, without the calculated amount.
  Map<String, dynamic> toJson() => {
    'type': type.name,
    'id': ?id,
    'name': ?name,
    'description': ?description,
    'quantity': ?quantity,
    'unitName': ?unitName,
    if (unitPrice case final price?) 'unitPrice': price.toJson(),
    'discountPercentage': ?discountPercentage,
  };
}

/// Totals of a voucher; only [currency] is sent, the rest is calculated by
/// Lexware Office.
final class TotalPrice {
  /// Creates totals for [currency].
  const new({
    this.currency = 'EUR',
    this.totalNetAmount,
    this.totalGrossAmount,
    this.totalTaxAmount,
    this.totalDiscountAbsolute,
    this.totalDiscountPercentage,
  });

  /// Parses `totalPrice`.
  factory fromJson(Map<String, dynamic> json) => TotalPrice(
    currency: json['currency'] as String? ?? 'EUR',
    totalNetAmount: (json['totalNetAmount'] as num?)?.toDouble(),
    totalGrossAmount: (json['totalGrossAmount'] as num?)?.toDouble(),
    totalTaxAmount: (json['totalTaxAmount'] as num?)?.toDouble(),
    totalDiscountAbsolute: (json['totalDiscountAbsolute'] as num?)?.toDouble(),
    totalDiscountPercentage: (json['totalDiscountPercentage'] as num?)
        ?.toDouble(),
  );

  /// Currency.
  final String currency;

  /// Net total.
  final double? totalNetAmount;

  /// Gross total.
  final double? totalGrossAmount;

  /// Tax total.
  final double? totalTaxAmount;

  /// Absolute discount on the total (sent if set).
  final double? totalDiscountAbsolute;

  /// Discount in percent on the total (sent if set).
  final double? totalDiscountPercentage;

  /// JSON for requests: currency and discounts.
  Map<String, dynamic> toJson() => {
    'currency': currency,
    'totalDiscountAbsolute': ?totalDiscountAbsolute,
    'totalDiscountPercentage': ?totalDiscountPercentage,
  };
}

/// Tax amount per rate, calculated by Lexware Office (read-only).
final class TaxAmount {
  /// Creates a tax amount.
  const new({
    required this.taxRatePercentage,
    required this.taxAmount,
    required this.netAmount,
  });

  /// Parses an entry of `taxAmounts`.
  factory fromJson(Map<String, dynamic> json) => TaxAmount(
    taxRatePercentage: (json['taxRatePercentage'] as num).toDouble(),
    taxAmount: (json['taxAmount'] as num).toDouble(),
    netAmount: (json['netAmount'] as num).toDouble(),
  );

  /// Tax rate in percent.
  final double taxRatePercentage;

  /// Tax for this rate.
  final double taxAmount;

  /// Net amount taxed at this rate.
  final double netAmount;
}

/// Tax type of a voucher (`taxConditions.taxType`).
enum TaxType {
  /// Prices are net.
  net,

  /// Prices are gross.
  gross,

  /// No VAT (for example small businesses).
  vatfree,

  /// Intra-community supply (EU).
  intraCommunitySupply,

  /// Construction service, §13b UStG.
  constructionService13b,

  /// External service, §13b UStG.
  externalService13b,

  /// Service in a third country.
  thirdPartyCountryService,

  /// Delivery to a third country.
  thirdPartyCountryDelivery,

  /// Photovoltaic equipment (0 % rate).
  photovoltaicEquipment;

  /// Parses `taxType`; unknown values become [net].
  static TaxType parse(Object? value) =>
      values.firstWhere((t) => t.name == value, orElse: () => TaxType.net);
}

/// Tax conditions of a voucher.
final class TaxConditions {
  /// Creates tax conditions.
  const new(this.taxType, {this.taxTypeNote});

  /// Parses `taxConditions`.
  factory fromJson(Map<String, dynamic> json) => TaxConditions(
    TaxType.parse(json['taxType']),
    taxTypeNote: json['taxTypeNote'] as String?,
  );

  /// Tax type.
  final TaxType taxType;

  /// Note printed for tax-free vouchers.
  final String? taxTypeNote;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'taxType': taxType.name,
    'taxTypeNote': ?taxTypeNote,
  };
}

/// Payment conditions of a voucher.
final class PaymentConditions {
  /// Creates payment conditions.
  const new({
    required this.paymentTermLabel,
    required this.paymentTermDuration,
    this.discountPercentage,
    this.discountRange,
  });

  /// Parses `paymentConditions`.
  factory fromJson(Map<String, dynamic> json) {
    final discount = json['paymentDiscountConditions'] as Map<String, dynamic>?;
    return PaymentConditions(
      paymentTermLabel: json['paymentTermLabel'] as String? ?? '',
      paymentTermDuration: json['paymentTermDuration'] as int? ?? 0,
      discountPercentage: (discount?['discountPercentage'] as num?)?.toDouble(),
      discountRange: discount?['discountRange'] as int?,
    );
  }

  /// Text printed on the voucher, for example "Zahlbar in 14 Tagen".
  final String paymentTermLabel;

  /// Days until payment is due.
  final int paymentTermDuration;

  /// Early payment discount in percent.
  final double? discountPercentage;

  /// Days in which the discount applies.
  final int? discountRange;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'paymentTermLabel': paymentTermLabel,
    'paymentTermDuration': paymentTermDuration,
    if (discountPercentage != null || discountRange != null)
      'paymentDiscountConditions': {
        'discountPercentage': ?discountPercentage,
        'discountRange': ?discountRange,
      },
  };
}

/// Kind of delivery or service date of an invoice.
enum ShippingType {
  /// Service date.
  service,

  /// Service period.
  serviceperiod,

  /// Delivery date.
  delivery,

  /// Delivery period.
  deliveryperiod,

  /// No date printed.
  none;

  /// Parses `shippingType`; unknown values become [none].
  static ShippingType parse(Object? value) => values.firstWhere(
    (t) => t.name == value,
    orElse: () => ShippingType.none,
  );
}

/// Delivery or service date of an invoice.
final class ShippingConditions {
  /// Creates shipping conditions; [shippingEndDate] for periods.
  const new(this.shippingType, {this.shippingDate, this.shippingEndDate});

  /// Parses `shippingConditions`.
  factory fromJson(Map<String, dynamic> json) => ShippingConditions(
    ShippingType.parse(json['shippingType']),
    shippingDate: parseLexwareDate(json['shippingDate']),
    shippingEndDate: parseLexwareDate(json['shippingEndDate']),
  );

  /// Kind of date.
  final ShippingType shippingType;

  /// Delivery or service date (start of a period).
  final DateTime? shippingDate;

  /// End of a period.
  final DateTime? shippingEndDate;

  /// JSON for requests.
  Map<String, dynamic> toJson() => {
    'shippingType': shippingType.name,
    if (shippingDate case final date?) 'shippingDate': formatLexwareDate(date),
    if (shippingEndDate case final date?)
      'shippingEndDate': formatLexwareDate(date),
  };
}

/// Parses a Lexware date-time such as `2026-12-08T00:00:00.000+01:00`.
DateTime? parseLexwareDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// Formats [date] as Lexware expects it: `yyyy-MM-ddTHH:mm:ss.SSS+00:00`
/// in UTC.
String formatLexwareDate(DateTime date) {
  final iso = date.toUtc().toIso8601String();
  final withMillis = iso.contains('.') ? iso : iso.replaceFirst('Z', '.000Z');
  return '${withMillis.substring(0, 23)}+00:00';
}
