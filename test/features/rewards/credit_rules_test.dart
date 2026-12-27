import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/features/rewards/credit_rules.dart';

void main() {
  group('creditsForFocus', () {
    test('10 minutos planificados otorgan 1 crédito', () {
      expect(creditsForFocus(10 * 60), 1);
    });

    test('5 minutos planificados otorgan el mínimo de 1 crédito', () {
      expect(creditsForFocus(5 * 60), 1);
    });

    test('60 minutos planificados otorgan el máximo de 6 créditos', () {
      expect(creditsForFocus(60 * 60), 6);
    });

    test('más de 60 minutos queda topado en 6 créditos', () {
      expect(creditsForFocus(120 * 60), 6);
    });

    test('20 minutos planificados otorgan 2 créditos', () {
      expect(creditsForFocus(20 * 60), 2);
    });
  });

  group('constantes de economía', () {
    test('valores por acción, topes y racha', () {
      expect(creditsForDiary, 2);
      expect(creditsForActivity, 1);
      expect(creditsForTransaction, 1);
      expect(creditsForGoal, 25);
      expect(creditsForStreak, 5);
      expect(maxActivitiesPerDay, 8);
      expect(streakDays, 7);
    });
  });
}
