/// Result of creating or updating a resource (`id`, `resourceUri`,
/// `version`, timestamps).
final class LexwareResource {
  /// Creates a result.
  const new({
    required this.id,
    this.resourceUri,
    this.createdDate,
    this.updatedDate,
    this.version,
  });

  /// Parses the action result of a `POST` or `PUT` request.
  factory fromJson(Map<String, dynamic> json) => LexwareResource(
    id: json['id'] as String,
    resourceUri: json['resourceUri'] == null
        ? null
        : Uri.parse(json['resourceUri'] as String),
    createdDate: _date(json['createdDate']),
    updatedDate: _date(json['updatedDate']),
    version: json['version'] as int?,
  );

  /// Id of the resource.
  final String id;

  /// URI to read the resource.
  final Uri? resourceUri;

  /// When the resource was created.
  final DateTime? createdDate;

  /// When the resource was last changed.
  final DateTime? updatedDate;

  /// Version for optimistic locking; pass it with the next update.
  final int? version;

  @override
  String toString() => 'LexwareResource($id, v$version)';
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
