import 'package:lexware_office_client/src/vouchers/voucher_parts.dart';

/// Fields shared by [Quotation] and [Invoice].
///
/// Create new vouchers without [id]; the API stores them as drafts unless
/// the caller explicitly finalizes them.
sealed class SalesVoucher {
  const new({
    required this.voucherDate,
    required this.address,
    required this.lineItems,
    required this.taxConditions,
    this.totalPrice = const TotalPrice(),
    this.paymentConditions,
    this.title,
    this.introduction,
    this.remark,
    this.language,
    this.id,
    this.organizationId,
    this.version = 0,
    this.voucherNumber,
    this.voucherStatus,
    this.createdDate,
    this.updatedDate,
    this.archived = false,
    this.taxAmounts = const [],
  });

  /// Voucher date.
  final DateTime voucherDate;

  /// Recipient.
  final VoucherAddress address;

  /// Lines.
  final List<VoucherLineItem> lineItems;

  /// Tax type.
  final TaxConditions taxConditions;

  /// Currency and totals (totals are calculated by Lexware Office).
  final TotalPrice totalPrice;

  /// Payment terms; the organisation's default when `null`.
  final PaymentConditions? paymentConditions;

  /// Title, for example "Angebot" or "Rechnung".
  final String? title;

  /// Text above the lines.
  final String? introduction;

  /// Text below the lines.
  final String? remark;

  /// Language, `de` or `en`.
  final String? language;

  /// Id, `null` before the voucher is created.
  final String? id;

  /// Organisation (read-only).
  final String? organizationId;

  /// Version for optimistic locking (read-only for drafts created here).
  final int version;

  /// Number assigned when finalized (read-only).
  final String? voucherNumber;

  /// Status such as `draft`, `open`, `paid`, `accepted` (read-only).
  final String? voucherStatus;

  /// Creation time (read-only).
  final DateTime? createdDate;

  /// Last change (read-only).
  final DateTime? updatedDate;

  /// Whether the voucher is archived (read-only).
  final bool archived;

  /// Tax per rate, calculated by Lexware Office (read-only).
  final List<TaxAmount> taxAmounts;

  /// Whether the voucher is still a draft.
  bool get isDraft => voucherStatus == null || voucherStatus == 'draft';

  /// Throws an [ArgumentError] if the API would reject the voucher.
  void validate() {
    if (lineItems.isEmpty) throw ArgumentError('At least one line item');
    final address = this.address;
    if (address.contactId == null &&
        (address.name == null || address.countryCode == null)) {
      throw ArgumentError('Address needs a contactId or name and countryCode');
    }
    final net = taxConditions.taxType != TaxType.gross;
    for (final item in lineItems) {
      final price = item.unitPrice;
      if (item.type == LineItemType.text || price == null) continue;
      final amount = net ? price.netAmount : price.grossAmount;
      if (amount == null) {
        throw ArgumentError(
          'Line item "${item.name}" needs a '
          '${net ? 'net' : 'gross'} unit price for tax type '
          '${taxConditions.taxType.name}',
        );
      }
    }
  }

  /// JSON for create requests, without read-only fields.
  Map<String, dynamic> toJson() => {
    'voucherDate': formatLexwareDate(voucherDate),
    'address': address.toJson(),
    'lineItems': [for (final item in lineItems) item.toJson()],
    'totalPrice': totalPrice.toJson(),
    'taxConditions': taxConditions.toJson(),
    if (paymentConditions case final conditions?)
      'paymentConditions': conditions.toJson(),
    'title': ?title,
    'introduction': ?introduction,
    'remark': ?remark,
    'language': ?language,
  };
}

/// A quotation (`/v1/quotations`).
final class Quotation extends SalesVoucher {
  /// Creates a quotation draft.
  const new({
    required super.voucherDate,
    required super.address,
    required super.lineItems,
    required super.taxConditions,
    this.expirationDate,
    super.totalPrice,
    super.paymentConditions,
    super.title,
    super.introduction,
    super.remark,
    super.language,
    super.id,
    super.organizationId,
    super.version,
    super.voucherNumber,
    super.voucherStatus,
    super.createdDate,
    super.updatedDate,
    super.archived,
    super.taxAmounts,
  });

  /// Parses a quotation.
  factory fromJson(Map<String, dynamic> json) {
    final common = _Common(json);
    return Quotation(
      voucherDate: common.voucherDate,
      address: common.address,
      lineItems: common.lineItems,
      taxConditions: common.taxConditions,
      totalPrice: common.totalPrice,
      paymentConditions: common.paymentConditions,
      title: json['title'] as String?,
      introduction: json['introduction'] as String?,
      remark: json['remark'] as String?,
      language: json['language'] as String?,
      id: json['id'] as String?,
      organizationId: json['organizationId'] as String?,
      version: json['version'] as int? ?? 0,
      voucherNumber: json['voucherNumber'] as String?,
      voucherStatus: json['voucherStatus'] as String?,
      createdDate: parseLexwareDate(json['createdDate']),
      updatedDate: parseLexwareDate(json['updatedDate']),
      archived: json['archived'] as bool? ?? false,
      taxAmounts: common.taxAmounts,
      expirationDate: parseLexwareDate(json['expirationDate']),
    );
  }

  /// Date until which the quotation is valid.
  final DateTime? expirationDate;

  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    if (expirationDate case final date?)
      'expirationDate': formatLexwareDate(date),
  };

  @override
  String toString() => 'Quotation($id, $voucherStatus)';
}

/// An invoice (`/v1/invoices`).
final class Invoice extends SalesVoucher {
  /// Creates an invoice draft.
  const new({
    required super.voucherDate,
    required super.address,
    required super.lineItems,
    required super.taxConditions,
    required this.shippingConditions,
    this.dueDate,
    super.totalPrice,
    super.paymentConditions,
    super.title,
    super.introduction,
    super.remark,
    super.language,
    super.id,
    super.organizationId,
    super.version,
    super.voucherNumber,
    super.voucherStatus,
    super.createdDate,
    super.updatedDate,
    super.archived,
    super.taxAmounts,
  });

  /// Parses an invoice.
  factory fromJson(Map<String, dynamic> json) {
    final common = _Common(json);
    return Invoice(
      voucherDate: common.voucherDate,
      address: common.address,
      lineItems: common.lineItems,
      taxConditions: common.taxConditions,
      totalPrice: common.totalPrice,
      paymentConditions: common.paymentConditions,
      title: json['title'] as String?,
      introduction: json['introduction'] as String?,
      remark: json['remark'] as String?,
      language: json['language'] as String?,
      id: json['id'] as String?,
      organizationId: json['organizationId'] as String?,
      version: json['version'] as int? ?? 0,
      voucherNumber: json['voucherNumber'] as String?,
      voucherStatus: json['voucherStatus'] as String?,
      createdDate: parseLexwareDate(json['createdDate']),
      updatedDate: parseLexwareDate(json['updatedDate']),
      archived: json['archived'] as bool? ?? false,
      taxAmounts: common.taxAmounts,
      shippingConditions: ShippingConditions.fromJson(
        json['shippingConditions'] as Map<String, dynamic>? ?? const {},
      ),
      dueDate: parseLexwareDate(json['dueDate']),
    );
  }

  /// Delivery or service date (required by the API).
  final ShippingConditions shippingConditions;

  /// Due date calculated from the payment conditions (read-only).
  final DateTime? dueDate;

  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    'shippingConditions': shippingConditions.toJson(),
  };

  @override
  String toString() => 'Invoice($id, $voucherStatus)';
}

/// Parses the fields every sales voucher has.
final class _Common {
  new(Map<String, dynamic> json)
    : voucherDate =
          parseLexwareDate(json['voucherDate']) ??
          (throw const FormatException('voucherDate missing')),
      address = VoucherAddress.fromJson(
        json['address'] as Map<String, dynamic>? ?? const {},
      ),
      lineItems = [
        for (final item
            in (json['lineItems'] as List<dynamic>? ?? const [])
                .cast<Map<String, dynamic>>())
          VoucherLineItem.fromJson(item),
      ],
      taxConditions = TaxConditions.fromJson(
        json['taxConditions'] as Map<String, dynamic>? ?? const {},
      ),
      totalPrice = TotalPrice.fromJson(
        json['totalPrice'] as Map<String, dynamic>? ?? const {},
      ),
      paymentConditions = json['paymentConditions'] == null
          ? null
          : PaymentConditions.fromJson(
              json['paymentConditions'] as Map<String, dynamic>,
            ),
      taxAmounts = [
        for (final amount
            in (json['taxAmounts'] as List<dynamic>? ?? const [])
                .cast<Map<String, dynamic>>())
          TaxAmount.fromJson(amount),
      ];

  final DateTime voucherDate;
  final VoucherAddress address;
  final List<VoucherLineItem> lineItems;
  final TaxConditions taxConditions;
  final TotalPrice totalPrice;
  final PaymentConditions? paymentConditions;
  final List<TaxAmount> taxAmounts;
}
