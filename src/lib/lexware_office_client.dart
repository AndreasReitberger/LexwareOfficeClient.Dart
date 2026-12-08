/// Dart client for the Lexware Office (formerly lexoffice) Public API.
///
/// The package is the Dart counterpart of the C# `LexOfficeClientSharp` and
/// builds on `ar_rest_api_client` for authentication, rate limiting and
/// errors.
library;

export 'package:ar_rest_api_client/ar_rest_api_client.dart'
    show
        RestCancelToken,
        RestCancelledException,
        RestConflictException,
        RestException,
        RestForbiddenException,
        RestNotFoundException,
        RestRateLimitedException,
        RestServerException,
        RestTimeoutException,
        RestUnauthorizedException,
        RestUnreachableException;

export 'src/contacts/contact.dart';
export 'src/contacts/contacts_api.dart';
export 'src/files/files_api.dart';
export 'src/lexware_error.dart';
export 'src/lexware_office_client.dart';
export 'src/lexware_page.dart';
export 'src/lexware_profile.dart';
export 'src/lexware_resource.dart';
export 'src/package_info.dart';
export 'src/vouchers/deep_links.dart';
export 'src/vouchers/sales_vouchers.dart';
export 'src/vouchers/voucher_list.dart';
export 'src/vouchers/voucher_parts.dart';
export 'src/vouchers/vouchers_api.dart';
