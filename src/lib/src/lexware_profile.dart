/// Profile of the connected Lexware Office organisation (`GET /v1/profile`).
final class LexwareProfile {
  /// Creates a profile.
  const new({
    required this.organizationId,
    this.companyName,
    this.connectionId,
    this.taxType,
    this.smallBusiness,
    this.createdBy,
    this.createdAt,
    this.raw = const {},
  });

  /// Parses the profile response.
  factory fromJson(Map<String, dynamic> json) {
    final created = json['created'] as Map<String, dynamic>?;
    return LexwareProfile(
      organizationId: json['organizationId'] as String,
      companyName: json['companyName'] as String?,
      connectionId: json['connectionId'] as String?,
      taxType: json['taxType'] as String?,
      smallBusiness: json['smallBusiness'] as bool?,
      createdBy: created?['userName'] as String?,
      createdAt: DateTime.tryParse(created?['date'] as String? ?? ''),
      raw: json,
    );
  }

  /// Organisation id.
  final String organizationId;

  /// Company name.
  final String? companyName;

  /// Id of the API connection (API key).
  final String? connectionId;

  /// Tax type, for example `net`, `gross` or `vatfree`.
  final String? taxType;

  /// Whether the organisation is a small business (Kleinunternehmer).
  final bool? smallBusiness;

  /// User who created the organisation.
  final String? createdBy;

  /// When the organisation was created.
  final DateTime? createdAt;

  /// The complete response for fields not modelled here.
  final Map<String, dynamic> raw;

  @override
  String toString() => 'LexwareProfile($organizationId, $companyName)';
}
