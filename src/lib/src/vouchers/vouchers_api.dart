import 'package:ar_rest_api_client/ar_rest_api_client.dart'
    show RestCancelToken, RestMethod;
import 'package:lexware_office_client/src/lexware_office_client.dart';
import 'package:lexware_office_client/src/lexware_page.dart';
import 'package:lexware_office_client/src/lexware_resource.dart';
import 'package:lexware_office_client/src/vouchers/sales_vouchers.dart';
import 'package:lexware_office_client/src/vouchers/voucher_list.dart';

/// Quotations, invoices and the voucher list.
///
/// Vouchers are created as drafts. Pass `finalize: true` only when the user
/// explicitly asked to finalize: a finalized voucher gets a number and
/// cannot be changed or deleted any more.
extension LexwareVouchers on LexwareOfficeClient {
  /// Creates [quotation] as a draft (or finalized, see above).
  Future<LexwareResource> createQuotation(
    Quotation quotation, {
    bool finalize = false,
    RestCancelToken? cancelToken,
  }) => _create('quotations', quotation, finalize, cancelToken);

  /// Reads the quotation with [id].
  Future<Quotation> quotation(String id, {RestCancelToken? cancelToken}) =>
      getObject(
        'quotations/${Uri.encodeComponent(id)}',
        Quotation.fromJson,
        cancelToken: cancelToken,
      );

  /// Creates [invoice] as a draft (or finalized, see above).
  Future<LexwareResource> createInvoice(
    Invoice invoice, {
    bool finalize = false,
    RestCancelToken? cancelToken,
  }) => _create('invoices', invoice, finalize, cancelToken);

  /// Reads the invoice with [id].
  Future<Invoice> invoice(String id, {RestCancelToken? cancelToken}) =>
      getObject(
        'invoices/${Uri.encodeComponent(id)}',
        Invoice.fromJson,
        cancelToken: cancelToken,
      );

  /// Reads one page of the voucher list.
  ///
  /// [types] and [statuses] must not be empty (the API requires both; use
  /// [VoucherStatus.any] for all states). Dates filter by day.
  Future<LexwarePage<VoucherListEntry>> voucherList({
    required Set<VoucherType> types,
    Set<VoucherStatus> statuses = const {VoucherStatus.any},
    bool? archived,
    String? contactId,
    String? voucherNumber,
    DateTime? voucherDateFrom,
    DateTime? voucherDateTo,
    DateTime? updatedDateFrom,
    DateTime? updatedDateTo,
    int page = 0,
    int? size,
    RestCancelToken? cancelToken,
  }) {
    if (types.isEmpty) throw ArgumentError.value(types, 'types', 'is empty');
    if (statuses.isEmpty) {
      throw ArgumentError.value(statuses, 'statuses', 'is empty');
    }
    String? day(DateTime? date) => date?.toIso8601String().substring(0, 10);
    return getPage(
      'voucherlist',
      VoucherListEntry.fromJson,
      page: page,
      size: size,
      query: {
        'voucherType': types.map((t) => t.name).join(','),
        'voucherStatus': statuses.map((s) => s.name).join(','),
        'archived': ?archived,
        'contactId': ?contactId,
        'voucherNumber': ?voucherNumber,
        'voucherDateFrom': ?day(voucherDateFrom),
        'voucherDateTo': ?day(voucherDateTo),
        'updatedDateFrom': ?day(updatedDateFrom),
        'updatedDateTo': ?day(updatedDateTo),
      },
      cancelToken: cancelToken,
    );
  }

  Future<LexwareResource> _create(
    String path,
    SalesVoucher voucher,
    bool finalize,
    RestCancelToken? cancelToken,
  ) {
    if (voucher.id != null) {
      throw ArgumentError.value(voucher.id, 'voucher.id', 'must be null');
    }
    voucher.validate();
    return sendObject(
      RestMethod.post,
      path,
      voucher.toJson(),
      LexwareResource.fromJson,
      query: {if (finalize) 'finalize': true},
      cancelToken: cancelToken,
    );
  }
}
