import '../errors/app_failure.dart';

typedef JsonMap = Map<String, dynamic>;

/// A page: `{ content, page, size, totalElements, totalPages }` (INTEGRATION_CONTRACT §6).
class PageResult<T> {
  const PageResult({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  static const PageResult<Never> empty = PageResult<Never>(
    items: [],
    page: 0,
    size: 0,
    totalElements: 0,
    totalPages: 0,
  );

  final List<T> items;

  /// Zero-based page number, as the gateway counts them.
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  bool get hasNext => page + 1 < totalPages;
}

/// Reads gateway JSON without trusting its shape. Missing or wrong-typed scalar fields become null. A body that is
/// not the expected container throws [AppFailure.malformed], so a broken answer is never shown as an empty list.
abstract final class JsonReader {
  static JsonMap asObject(Object? value, {required String context}) {
    if (value is JsonMap) {
      return value;
    }
    throw AppFailure.malformed(context);
  }

  static List<Object?> asList(Object? value, {required String context}) {
    if (value is List) {
      return value;
    }
    throw AppFailure.malformed(context);
  }

  /// A list of objects, found under [key]. A missing key is an empty list. Any entry that is not an object throws.
  static List<JsonMap> objectsAt(
    JsonMap json,
    String key, {
    required String context,
  }) {
    final value = json[key];
    if (value == null) {
      return const [];
    }
    return [
      for (final entry in asList(value, context: context))
        asObject(entry, context: context),
    ];
  }

  /// Like [objectsAt], but the key must be present. Use it where an absent key means the answer does not have the
  /// expected shape (a route without its points), not an empty result.
  static List<JsonMap> requiredObjectsAt(
    JsonMap json,
    String key, {
    required String context,
  }) {
    if (json[key] == null) {
      throw AppFailure.malformed(context);
    }
    return objectsAt(json, key, context: context);
  }

  /// The items of a page. [key] is `content` for Spring pages; anything else is malformed.
  static PageResult<T> page<T>(
    Object? body,
    T Function(JsonMap json) map, {
    required String context,
    String key = 'content',
  }) {
    final json = asObject(body, context: context);
    final content = asList(json[key], context: context);
    return PageResult<T>(
      items: [
        for (final entry in content) map(asObject(entry, context: context)),
      ],
      // The platform's PageResponse names it `page`; Spring's default page names it `number`.
      page: integer(json, 'page') ?? integer(json, 'number') ?? 0,
      size: integer(json, 'size') ?? content.length,
      totalElements: integer(json, 'totalElements') ?? content.length,
      totalPages: integer(json, 'totalPages') ?? (content.isEmpty ? 0 : 1),
    );
  }

  /// A string, accepting numbers and booleans (ids are numeric on the gateway). Empty strings are null.
  static String? string(JsonMap json, String key) {
    final value = json[key];
    if (value is String) {
      return value.trim().isEmpty ? null : value;
    }
    if (value is num || value is bool) {
      return value.toString();
    }
    return null;
  }

  static String requiredString(
    JsonMap json,
    String key, {
    required String context,
  }) {
    final value = string(json, key);
    if (value == null) {
      throw AppFailure.malformed(context);
    }
    return value;
  }

  static int? integer(JsonMap json, String key) {
    final value = json[key];
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  static double? number(JsonMap json, String key) {
    final value = json[key];
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  static bool? boolean(JsonMap json, String key) {
    final value = json[key];
    if (value is bool) {
      return value;
    }
    if (value is String) {
      return switch (value.toLowerCase()) {
        'true' => true,
        'false' => false,
        _ => null,
      };
    }
    return null;
  }

  /// An ISO-8601 instant, converted to UTC. Unparseable values are null, not an error.
  static DateTime? dateTime(JsonMap json, String key) {
    final value = string(json, key);
    if (value == null) {
      return null;
    }
    return DateTime.tryParse(value)?.toUtc();
  }

  /// The first non-empty string among [keys]. Use only where the gateway is known to vary the name.
  static String? firstString(JsonMap json, List<String> keys) {
    for (final key in keys) {
      final value = string(json, key);
      if (value != null) {
        return value;
      }
    }
    return null;
  }

  static JsonMap? optionalObject(JsonMap json, String key) {
    final value = json[key];
    return value is JsonMap ? value : null;
  }

  /// Drops null query values so they are not sent as the text «null».
  static Map<String, dynamic> cleanQuery(Map<String, Object?> query) {
    return {
      for (final entry in query.entries)
        if (entry.value != null) entry.key: entry.value,
    };
  }
}
