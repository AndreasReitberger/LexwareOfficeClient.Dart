/// One page of a paged Lexware Office list.
final class LexwarePage<T> {
  /// Creates a page.
  const new({
    required this.content,
    required this.number,
    required this.size,
    required this.totalPages,
    required this.totalElements,
  });

  /// Parses a paged response, converting each item with [item].
  factory fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> json) item,
  ) {
    final content = json['content'] as List<dynamic>? ?? const [];
    return LexwarePage(
      content: [
        for (final entry in content.whereType<Map<String, dynamic>>())
          item(entry),
      ],
      number: json['number'] as int? ?? 0,
      size: json['size'] as int? ?? content.length,
      totalPages: json['totalPages'] as int? ?? 1,
      totalElements: json['totalElements'] as int? ?? content.length,
    );
  }

  /// Items of this page.
  final List<T> content;

  /// Page index, starting at 0.
  final int number;

  /// Requested page size.
  final int size;

  /// Number of pages.
  final int totalPages;

  /// Number of items on all pages.
  final int totalElements;

  /// Whether this is the first page.
  bool get isFirst => number == 0;

  /// Whether this is the last page.
  bool get isLast => number >= totalPages - 1;
}
