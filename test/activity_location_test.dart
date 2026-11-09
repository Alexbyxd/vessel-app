import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/features/calendar/models/activity_location.dart';

void main() {
  group('ActivityLocation', () {
    group('parse & serialization', () {
      test('parses null and empty strings gracefully', () {
        expect(ActivityLocation.parse(null), const ActivityLocation());
        expect(ActivityLocation.parse(''), const ActivityLocation());
        expect(ActivityLocation.parse('   '), const ActivityLocation());
        expect(ActivityLocation.parse(null).isEmpty, isTrue);
        expect(ActivityLocation.parse(null).hasCoordinates, isFalse);
        expect(ActivityLocation.parse(null).serialize(), '');
        expect(ActivityLocation.parse(null).displayText, '');
      });

      test('parses plain text location', () {
        const text = 'Sala de conferencias Principal';
        final loc = ActivityLocation.parse(text);

        expect(loc.name, text);
        expect(loc.latitude, isNull);
        expect(loc.longitude, isNull);
        expect(loc.hasCoordinates, isFalse);
        expect(loc.isEmpty, isFalse);
        expect(loc.displayText, text);
        expect(loc.serialize(), text);
      });

      test('parses valid JSON with lat/lng and name', () {
        const jsonStr = '{"name":"Plaza Mayor","lat":40.4168,"lng":-3.7038}';
        final loc = ActivityLocation.parse(jsonStr);

        expect(loc.name, 'Plaza Mayor');
        expect(loc.latitude, 40.4168);
        expect(loc.longitude, -3.7038);
        expect(loc.hasCoordinates, isTrue);
        expect(loc.isEmpty, isFalse);
        expect(loc.displayText, 'Plaza Mayor (40.4168, -3.7038)');
      });

      test('parses valid JSON without name (coordinates only)', () {
        const jsonStr = '{"lat":-34.6037,"lng":-58.3816}';
        final loc = ActivityLocation.parse(jsonStr);

        expect(loc.name, isNull);
        expect(loc.latitude, -34.6037);
        expect(loc.longitude, -58.3816);
        expect(loc.hasCoordinates, isTrue);
        expect(loc.displayText, '(-34.6037, -58.3816)');
      });

      test('parses alternative JSON field names latitude/longitude/lon', () {
        const jsonAlt1 = '{"name":"Punto A","latitude":-12.0464,"longitude":-77.0428}';
        final loc1 = ActivityLocation.parse(jsonAlt1);
        expect(loc1.name, 'Punto A');
        expect(loc1.latitude, -12.0464);
        expect(loc1.longitude, -77.0428);
        expect(loc1.hasCoordinates, isTrue);

        const jsonAlt2 = '{"name":"Punto B","lat":51.5074,"lon":-0.1278}';
        final loc2 = ActivityLocation.parse(jsonAlt2);
        expect(loc2.name, 'Punto B');
        expect(loc2.latitude, 51.5074);
        expect(loc2.longitude, -0.1278);
      });

      test('parses numeric coordinates formatted as strings in JSON', () {
        const jsonStr = '{"name":"String Coords","lat":"48.8566","lng":"2.3522"}';
        final loc = ActivityLocation.parse(jsonStr);

        expect(loc.name, 'String Coords');
        expect(loc.latitude, 48.8566);
        expect(loc.longitude, 2.3522);
        expect(loc.hasCoordinates, isTrue);
      });

      test('parses partial/invalid JSON by falling back to plain text', () {
        const invalidJson = '{"notAValidLocation": true}';
        final loc = ActivityLocation.parse(invalidJson);

        // It has no valid lat/lng and no name, so it keeps the string as name
        expect(loc.hasCoordinates, isFalse);

        const malformed = '{bad json string...';
        final locMalformed = ActivityLocation.parse(malformed);
        expect(locMalformed.name, malformed);
        expect(locMalformed.hasCoordinates, isFalse);
      });

      test('serializes and parses roundtrip preserving data', () {
        const original = ActivityLocation(
          name: 'Puerto de Valencia',
          latitude: 39.4699,
          longitude: -0.3763,
        );

        final serialized = original.serialize();
        final reconstructed = ActivityLocation.parse(serialized);

        expect(reconstructed.name, original.name);
        expect(reconstructed.latitude, closeTo(original.latitude!, 0.0001));
        expect(reconstructed.longitude, closeTo(original.longitude!, 0.0001));
        expect(reconstructed.hasCoordinates, isTrue);
      });

      test('serializes plain text when coordinates are absent', () {
        const loc = ActivityLocation(name: 'Biblioteca Central');
        expect(loc.serialize(), 'Biblioteca Central');
        expect(ActivityLocation.parse(loc.serialize()), loc);
      });
    });

    group('displayText formatting', () {
      test('formats coordinates with 4 decimal places', () {
        const loc = ActivityLocation(
          name: 'Club Náutico',
          latitude: 36.52981234,
          longitude: -6.29239876,
        );
        expect(loc.displayText, 'Club Náutico (36.5298, -6.2924)');
      });

      test('handles empty name with coordinates', () {
        const loc = ActivityLocation(
          latitude: 10.1234,
          longitude: -20.5678,
        );
        expect(loc.displayText, '(10.1234, -20.5678)');
      });

      test('handles name without coordinates', () {
        const loc = ActivityLocation(name: 'Muelle 4');
        expect(loc.displayText, 'Muelle 4');
      });
    });

    group('copyWith & equality', () {
      test('copyWith updates fields and clears coordinates when requested', () {
        const loc = ActivityLocation(
          name: 'Old Name',
          latitude: 1.0,
          longitude: 2.0,
        );

        final updatedName = loc.copyWith(name: 'New Name');
        expect(updatedName.name, 'New Name');
        expect(updatedName.latitude, 1.0);
        expect(updatedName.longitude, 2.0);

        final clearedCoords = loc.copyWith(clearCoordinates: true);
        expect(clearedCoords.name, 'Old Name');
        expect(clearedCoords.latitude, isNull);
        expect(clearedCoords.longitude, isNull);
        expect(clearedCoords.hasCoordinates, isFalse);
      });

      test('equality and hashCode work as value object', () {
        const loc1 = ActivityLocation(
          name: 'Place A',
          latitude: 10.0,
          longitude: 20.0,
        );
        const loc2 = ActivityLocation(
          name: 'Place A',
          latitude: 10.0,
          longitude: 20.0,
        );
        const loc3 = ActivityLocation(
          name: 'Place B',
          latitude: 10.0,
          longitude: 20.0,
        );

        expect(loc1, equals(loc2));
        expect(loc1.hashCode, equals(loc2.hashCode));
        expect(loc1, isNot(equals(loc3)));
      });
    });
  });
}
