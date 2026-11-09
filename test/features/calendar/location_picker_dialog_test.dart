import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:vessel_app/features/calendar/models/activity_location.dart';
import 'package:vessel_app/features/calendar/widgets/location_picker_dialog.dart';

void main() {
  Widget buildTestableWidget(Widget child, {Size surfaceSize = const Size(800, 600)}) {
    return shadcn.ShadcnApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(size: surfaceSize),
          child: child,
        ),
      ),
    );
  }

  group('LocationPickerDialog', () {
    testWidgets('renders properly in picker mode with GPS and search bar',
        (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          const LocationPickerDialog(
            initialLocation: ActivityLocation(
              name: 'Marina Real',
              latitude: 39.46,
              longitude: -0.37,
            ),
            mode: LocationPickerMode.picker,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Seleccionar Ubicación'), findsOneWidget);
      expect(find.text('Marina Real'), findsWidgets);
      expect(find.text('Limpiar'), findsOneWidget);
      expect(find.text('Aceptar'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.byIcon(MingCuteIcons.mgc_navigation_fill), findsOneWidget);
      expect(find.byTooltip('Usar mi ubicación real'), findsOneWidget);
    });

    testWidgets('renders properly in viewer mode without GPS button',
        (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          const LocationPickerDialog(
            initialLocation: ActivityLocation(
              name: 'Faro de Alejandría',
              latitude: 31.21,
              longitude: 29.88,
            ),
            mode: LocationPickerMode.viewer,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ubicación en el Mapa'), findsOneWidget);
      expect(find.text('Faro de Alejandría'), findsWidgets);
      expect(find.text('Cerrar'), findsOneWidget);
      expect(find.text('Aceptar'), findsNothing);
      expect(find.byTooltip('Usar mi ubicación real'), findsNothing);
    });

    testWidgets('clears coordinates when clicking Limpiar in picker mode',
        (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => LocationPickerDialog.show(
                context,
                initialLocation: const ActivityLocation(
                  name: 'Puerto',
                  latitude: 10.0,
                  longitude: 20.0,
                ),
                mode: LocationPickerMode.picker,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Seleccionar Ubicación'), findsOneWidget);

      await tester.tap(find.text('Limpiar'));
      await tester.pumpAndSettle();

      expect(find.text('Seleccionar Ubicación'), findsNothing);
    });

    testWidgets('renders without overflow on narrow screen dialog',
        (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        buildTestableWidget(
          const LocationPickerDialog(
            initialLocation: ActivityLocation(
              name: 'Narrow Point',
              latitude: 40.0,
              longitude: -3.0,
            ),
            mode: LocationPickerMode.picker,
          ),
          surfaceSize: const Size(320, 600),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Limpiar'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Aceptar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('NominatimResult parses json properly', () {
      final json = {
        'place_id': 12345,
        'lat': '40.416775',
        'lon': '-3.703790',
        'display_name': 'Plaza Mayor, Sol, Centro, Madrid, España',
        'name': 'Plaza Mayor',
      };

      final result = NominatimResult.fromJson(json);
      expect(result.name, 'Plaza Mayor');
      expect(result.lat, 40.416775);
      expect(result.lon, -3.703790);
      expect(result.displayName, 'Plaza Mayor, Sol, Centro, Madrid, España');
    });
  });
}
