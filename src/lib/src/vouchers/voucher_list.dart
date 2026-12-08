import 'package:lexware_office_client/src/vouchers/voucher_parts.dart';

/// Voucher types of the voucher list (`voucherType`).
enum VoucherType {
  /// Sales invoice from bookkeeping.
  salesinvoice,

  /// Sales credit note from bookkeeping.
  salescreditnote,

  /// Purchase invoice.
  purchaseinvoice,

  /// Purchase credit note.
  purchasecreditnote,

  /// Invoice.
  invoice,

  /// Down payment invoice.
  downpaymentinvoice,

  /// Credit note.
  creditnote,

  /// Order confirmation.
  orderconfirmation,

  /// Quotation.
  quotation,

  /// Delivery note.
  deliverynote,

  /// Dunning.
  dunning,
}

/// Voucher states of the voucher list (`voucherStatus`).
enum VoucherStatus {
  /// Draft.
  draft,

  /// Open (finalized, not paid).
  open,

  /// Overdue.
  overdue,

  /// Paid.
  paid,

  /// Paid off by a credit note.
  paidoff,

  /// Voided.
  voided,

  /// Transferred (bank transfer issued).
  transferred,

  /// SEPA direct debit issued.
  sepadebit,

  /// Accepted quotation.
  accepted,

  /// Rejected quotation.
  rejected,

  /// Bookkeeping voucher not checked yet.
  unchecked,

  /// Every status.
  any,
}

/// An entry of the voucher list (`/v1/voucherlist`).
final class VoucherListEntry {
  /// Creates an entry.
  const new({
    required this.id,
    required this.voucherType,
    required this.voucherStatus,
    this.voucherNumber,
    this.voucherDate,
    this.createdDate,
    this.updatedDate,
    this.dueDate,
    this.contactId,
    this.contactName,
    this.totalAmount,
    this.openAmount,
    this.currency,
    this.archived = false,
  });

  /// Parses an entry.
  factory fromJson(Map<String, dynamic> json) => VoucherListEntry(
    id: json['id'] as String,
    voucherType: json['voucherType'] as String,
    voucherStatus: json['voucherStatus'] as String,
    voucherNumber: json['voucherNumber'] as String?,
    voucherDate: parseLexwareDate(json['voucherDate']),
    createdDate: parseLexwareDate(json['createdDate']),
    updatedDate: parseLexwareDate(json['updatedDate']),
    dueDate: parseLexwareDate(json['dueDate']),
    contactId: json['contactId'] as String?,
    contactName: json['contactName'] as String?,
    totalAmount: (json['totalAmount'] as num?)?.toDouble(),
    openAmount: (json['openAmount'] as num?)?.toDouble(),
    currency: json['currency'] as String?,
    archived: json['archived'] as bool? ?? false,
  );

  /// Voucher id.
  final String id;

  /// Type as sent by the API, see [VoucherType].
  final String voucherType;

  /// Status as sent by the API, see [VoucherStatus].
  final String voucherStatus;

  /// Voucher number (none for drafts).
  final String? voucherNumber;

  /// Voucher date.
  final DateTime? voucherDate;

  /// Creation time.
  final DateTime? createdDate;

  /// Last change.
  final DateTime? updatedDate;

  /// Due date.
  final DateTime? dueDate;

  /// Contact id, if the voucher has a contact.
  final String? contactId;

  /// Contact or recipient name.
  final String? contactName;

  /// Total amount.
  final double? totalAmount;

  /// Amount still open.
  final double? openAmount;

  /// Currency.
  final String? currency;

  /// Whether the voucher is archived.
  final bool archived;

  @override
  String toString() => 'VoucherListEntry($voucherType $id, $voucherStatus)';
}
