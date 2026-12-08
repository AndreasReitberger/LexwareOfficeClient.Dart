import 'package:ar_rest_api_client/ar_rest_api_client.dart'
    show RestCancelToken, RestMethod;
import 'package:lexware_office_client/src/contacts/contact.dart';
import 'package:lexware_office_client/src/lexware_office_client.dart';
import 'package:lexware_office_client/src/lexware_page.dart';
import 'package:lexware_office_client/src/lexware_resource.dart';

/// Contacts endpoint (`/v1/contacts`).
///
/// The API cannot delete contacts, so this package offers no delete.
extension LexwareContacts on LexwareOfficeClient {
  /// Reads one page of contacts (`page` starts at 0, `size` up to 250).
  ///
  /// Filters are combined with AND. [email] and [name] need at least three
  /// characters and match case-insensitive substrings; `_` and `%` are
  /// wildcards (escape them with a backslash). [number] is a customer or
  /// vendor number. [customer] and [vendor] filter by role.
  Future<LexwarePage<Contact>> contacts({
    String? email,
    String? name,
    int? number,
    bool? customer,
    bool? vendor,
    int page = 0,
    int? size,
    RestCancelToken? cancelToken,
  }) {
    for (final (label, value) in [('email', email), ('name', name)]) {
      if (value != null && value.length < 3) {
        throw ArgumentError.value(value, label, 'needs at least 3 characters');
      }
    }
    return getPage(
      'contacts',
      Contact.fromJson,
      page: page,
      size: size,
      query: {
        'email': ?email,
        'name': ?name,
        'number': ?number,
        'customer': ?customer,
        'vendor': ?vendor,
      },
      cancelToken: cancelToken,
    );
  }

  /// Reads the contact with [id].
  Future<Contact> contact(String id, {RestCancelToken? cancelToken}) =>
      getObject(
        'contacts/${Uri.encodeComponent(id)}',
        Contact.fromJson,
        cancelToken: cancelToken,
      );

  /// Creates [contact] and returns its id and version.
  ///
  /// The contact must not have an id; its version is sent as 0. Throws an
  /// [ArgumentError] if [Contact.validate] fails.
  Future<LexwareResource> createContact(
    Contact contact, {
    RestCancelToken? cancelToken,
  }) {
    if (contact.id != null) {
      throw ArgumentError.value(contact.id, 'contact.id', 'must be null');
    }
    contact.validate();
    return sendObject(
      RestMethod.post,
      'contacts',
      contact.copyWith(version: 0).toJson(),
      LexwareResource.fromJson,
      cancelToken: cancelToken,
    );
  }

  /// Updates [contact] (by its id) and returns the new version.
  ///
  /// [Contact.version] must be the version last read. If someone changed
  /// the contact in the meantime, the API answers `409` and this throws a
  /// `LexwareException` with `isConflict`: read the contact again, apply
  /// the change and retry.
  Future<LexwareResource> updateContact(
    Contact contact, {
    RestCancelToken? cancelToken,
  }) {
    final id = contact.id;
    if (id == null) {
      throw ArgumentError.value(id, 'contact.id', 'is required for updates');
    }
    contact.validate();
    return sendObject(
      RestMethod.put,
      'contacts/${Uri.encodeComponent(id)}',
      contact.toJson(),
      LexwareResource.fromJson,
      cancelToken: cancelToken,
    );
  }
}
