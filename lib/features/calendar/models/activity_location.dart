import 'dart:convert';

/// Represents a location for a calendar activity.
///
/// Supports either plain text names or full geographic coordinates (latitude / longitude)
/// with an optional custom name / label.
/// Can be serialized to/from JSON or plain text for seamless database persistence.
class ActivityLocation {
  final String? name;
  final double? latitude;
  final double? longitude;

  const ActivityLocation({
    this.name,
    this.latitude,
    this.longitude,
  });

  /// True when both latitude and longitude are defined.
  bool get hasCoordinates => latitude != null && longitude != null;

  /// True when there is no name and no coordinates.
  bool get isEmpty =>
      (name == null || name!.trim().isEmpty) && !hasCoordinates;

  /// True when there is at least a name or coordinates.
  bool get isNotEmpty => !isEmpty;

  /// Formatted display text suitable for UI presentation.
  ///
  /// Examples:
  /// - Name with coordinates: "Plaza Mayor (-34.6037, -58.3816)"
  /// - Coordinates only: "(-34.6037, -58.3816)"
  /// - Name only: "Sala de juntas"
  /// - Empty: ""
  String get displayText {
    final cleanName = name?.trim() ?? '';
    if (hasCoordinates) {
      final latStr = latitude!.toStringAsFixed(4);
      final lngStr = longitude!.toStringAsFixed(4);
      if (cleanName.isNotEmpty) {
        return '$cleanName ($latStr, $lngStr)';
      }
      return '($latStr, $lngStr)';
    }
    return cleanName;
  }

  /// Serializes this location to a string for storage.
  ///
  /// If coordinates are present, returns a JSON string:
  /// `{"name": "...", "lat": ..., "lng": ...}`
  /// Otherwise, returns plain text name or empty string.
  String serialize() {
    final cleanName = name?.trim();
    if (hasCoordinates) {
      final map = <String, dynamic>{
        'lat': latitude,
        'lng': longitude,
      };
      if (cleanName != null && cleanName.isNotEmpty) {
        map['name'] = cleanName;
      }
      return jsonEncode(map);
    }
    return cleanName ?? '';
  }

  /// Parses a raw location string which may be:
  /// - `null` or empty string -> empty `ActivityLocation()`
  /// - JSON string with `lat`/`lng` or `latitude`/`longitude` and optional `name`
  /// - Plain text string (e.g. "Sala de conferencias") -> `ActivityLocation(name: raw)`
  static ActivityLocation parse(String? raw) {
    if (raw == null) {
      return const ActivityLocation();
    }
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const ActivityLocation();
    }

    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final dynamic decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final name = decoded['name']?.toString().trim();
          final latRaw = decoded['lat'] ?? decoded['latitude'];
          final lngRaw = decoded['lng'] ?? decoded['longitude'] ?? decoded['lon'];

          final double? lat = latRaw is num
              ? latRaw.toDouble()
              : (latRaw is String ? double.tryParse(latRaw) : null);
          final double? lng = lngRaw is num
              ? lngRaw.toDouble()
              : (lngRaw is String ? double.tryParse(lngRaw) : null);

          return ActivityLocation(
            name: (name != null && name.isNotEmpty) ? name : null,
            latitude: lat,
            longitude: lng,
          );
        }
      } catch (_) {
        // Not valid JSON, fallback to plain text
      }
    }

    return ActivityLocation(name: trimmed);
  }

  ActivityLocation copyWith({
    String? name,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
  }) {
    return ActivityLocation(
      name: name ?? this.name,
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActivityLocation &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          latitude == other.latitude &&
          longitude == other.longitude;

  @override
  int get hashCode => Object.hash(name, latitude, longitude);

  @override
  String toString() =>
      'ActivityLocation(name: $name, lat: $latitude, lng: $longitude)';
}
