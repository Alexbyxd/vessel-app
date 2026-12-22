import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/finance/view/finance_screen.dart';
import 'package:vessel_app/features/finance/widgets/transaction_detail_modal.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('Finance Modals Unit & Widget Tests', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('TransactionDetailModal renders Faro sheet for an expense',
        (tester) async {
      final tx = Transaction(
        id: 42,
        categoryId: 1,
        amount: 150.50,
        type: 'expense',
        paymentMethod: 'cash',
        description: 'Supermercado Central',
        timestamp: DateTime(2026, 9, 29, 14, 30),
      );

      const cat = Category(
        id: 1,
        name: 'Alimentación',
        type: 'expense',
        icon: 'food',
        color: 0xFF9C3F59,
      );

      await pumpSamApp(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () => showTransactionDetailModal(context, tx, cat),
                child: const Text('Open Modal'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open Modal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.byKey(const ValueKey('transaction_detail_sheet')),
        findsOneWidget,
      );
      expect(find.text('Detalle de transacción'), findsOneWidget);
      expect(find.text('−Bs. 150,50'), findsOneWidget);
      expect(find.text('Gasto'), findsWidgets);
      expect(find.text('Solo lectura'), findsOneWidget);
      expect(find.text('Supermercado Central'), findsOneWidget);
      expect(find.text('Alimentación'), findsWidgets);
      expect(find.text('Efectivo'), findsOneWidget);
      expect(find.text('14:30'), findsOneWidget);
      expect(find.text('#42'), findsOneWidget);
      expect(find.text('Cerrar'), findsOneWidget);

      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.text('−Bs. 150,50'), findsNothing);
    });

    testWidgets('TransactionDetailModal renders income styling correctly',
        (tester) async {
      final tx = Transaction(
        id: 99,
        categoryId: 2,
        amount: 1200.00,
        type: 'income',
        paymentMethod: 'card',
        description: 'Pago Freelance',
        timestamp: DateTime(2026, 9, 29, 10, 15),
      );

      const cat = Category(
        id: 2,
        name: 'Ingresos Extra',
        type: 'income',
        icon: 'salary',
        color: 0xFF2A6767,
      );

      await pumpSamApp(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () => showTransactionDetailModal(context, tx, cat),
                child: const Text('Open Income Modal'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open Income Modal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('+Bs. 1.200,00'), findsOneWidget);
      expect(find.text('Ingreso'), findsWidgets);
      expect(find.text('Tarjeta'), findsOneWidget);
      expect(find.text('Pago Freelance'), findsOneWidget);
      expect(find.text('10:15'), findsOneWidget);
      expect(find.text('#99'), findsOneWidget);
      expect(find.text('Solo lectura'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('FinanceScreen opens Add Transaction sheet', (tester) async {
      await db.into(db.balances).insert(
            BalancesCompanion.insert(
              id: const Value(1),
              cashBalance: const Value(250.0),
              cardBalance: const Value(500.0),
              stormLimit: const Value(100.0),
            ),
          );

      await db.into(db.categories).insert(
            CategoriesCompanion.insert(
              name: 'Comida',
              type: 'expense',
              icon: const Value('food'),
              color: const Value(0xFF9C3F59),
            ),
          );

      await pumpSamApp(
        tester,
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
          ],
          child: const FinanceScreen(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      await tester.tap(find.byKey(const ValueKey('add_transaction_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Nueva Transacción'), findsOneWidget);
      expect(find.text('Gasto'), findsWidgets);
      expect(find.text('Ingreso'), findsWidgets);
      expect(find.text('Efectivo'), findsWidgets);
      expect(find.text('Tarjeta'), findsWidgets);
      expect(find.text('Comida'), findsWidgets);
      expect(find.text('Agregar Transacción'), findsWidgets);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  });
}
