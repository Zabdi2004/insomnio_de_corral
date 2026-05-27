import 'package:flutter_test/flutter_test.dart';
import 'package:insomnio_de_corral/models/habit.dart';
import 'package:insomnio_de_corral/services/stats_service.dart';

void main() {
  group('StatsService Tests', () {
    test('Daily habits streak calculation', () {
      final baseDate = DateTime(2026, 5, 26); // Martes
      
      final habit = Habit(
        id: '1',
        name: 'Diario',
        category: 'Health',
        colorHex: 0xFF00FF00,
        frequencyType: 'daily',
        targetValue: 1.0,
        createdAt: DateTime(2026, 5, 20),
        progressHistory: {
          '2026-05-26': 1.0, // Hoy completado
          '2026-05-25': 1.0, // Lunes completado
          '2026-05-24': 1.0, // Domingo completado
          // Sábado (23) no completado, rompe la racha
          '2026-05-22': 1.0, 
        },
      );

      final streak = StatsService.calculateCurrentStreak(habit, baseDate);
      expect(streak.value, 3); // 24, 25, 26
      expect(streak.unit, 'days');

      final maxStreak = StatsService.calculateMaxStreak(habit);
      expect(maxStreak.value, 3);
    });

    test('Specific days streak calculation (ignores non-scheduled days)', () {
      final baseDate = DateTime(2026, 5, 26); // Martes (weekday = 2)
      
      final habit = Habit(
        id: '2',
        name: 'Lunes y Miércoles',
        category: 'Health',
        colorHex: 0xFF00FF00,
        frequencyType: 'specific_days',
        specificDays: [1, 3], // Lunes (1) y Miércoles (3)
        targetValue: 1.0,
        createdAt: DateTime(2026, 5, 15),
        progressHistory: {
          '2026-05-25': 1.0, // Lunes (completado)
          '2026-05-20': 1.0, // Miércoles anterior (completado)
          '2026-05-18': 1.0, // Lunes anterior (completado)
          // Miércoles 13 no completado (pero fuera de createdAt, no importa. Supongamos que rompe si vamos antes)
        },
      );

      // Martes 26 no está programado, por lo que no rompe la racha.
      // Comprobamos: Lunes 25 (programado, completado) -> racha = 1.
      // Domingo/Sábado/Viernes/Jueves no programados -> se ignoran.
      // Miércoles 20 (programado, completado) -> racha = 2.
      // Martes/Domingo/etc. ignorados.
      // Lunes 18 (programado, completado) -> racha = 3.
      final streak = StatsService.calculateCurrentStreak(habit, baseDate);
      expect(streak.value, 3);
      expect(streak.unit, 'days');
    });

    test('Weekly habits streak calculation (in weeks)', () {
      // 2026-05-26 es Martes (Semana 22). 
      // Lunes de esa semana es 2026-05-25.
      // Semana anterior empieza el 2026-05-18 (Semana 21).
      // Semana anterior el 2026-05-11 (Semana 20).
      
      final habit = Habit(
        id: '3',
        name: 'Semanal 2 veces',
        category: 'Finances',
        colorHex: 0xFF0000FF,
        frequencyType: 'weekly_times',
        frequencyValue: 2,
        targetValue: 1.0,
        createdAt: DateTime(2026, 5, 10),
        progressHistory: {
          // Semana actual (Mon 25 a Sun 31): Completado (2 registros)
          '2026-05-25': 1.0,
          '2026-05-26': 1.0,
          // Semana anterior (Mon 18 a Sun 24): Completado (2 registros)
          '2026-05-19': 1.0,
          '2026-05-21': 1.0,
          // Semana anterior (Mon 11 a Sun 17): Incompleto (1 registro)
          '2026-05-12': 1.0,
        },
      );

      final streak = StatsService.calculateCurrentStreak(habit, DateTime(2026, 5, 26));
      expect(streak.value, 2); // Semana 22 y Semana 21
      expect(streak.unit, 'weeks');
    });

    test('Completion rate calculation', () {
      final habit = Habit(
        id: '4',
        name: 'Rate Test',
        category: 'Social',
        colorHex: 0xFFFFFFFF,
        frequencyType: 'daily',
        targetValue: 1.0,
        createdAt: DateTime.now().subtract(const Duration(days: 9)), // 10 días activos en total (hoy + 9 atrás)
        progressHistory: {},
      );

      // Si no hay completados, la tasa es 0%
      expect(StatsService.calculateCompletionRate(habit), 0.0);

      // Si completó 5 de los 10 días
      final today = DateTime.now();
      for (int i = 0; i < 5; i++) {
        final dateStr = StatsService.formatDate(today.subtract(Duration(days: i)));
        habit.progressHistory[dateStr] = 1.0;
      }

      expect(StatsService.calculateCompletionRate(habit), 50.0);
    });

    test('Category distribution', () {
      final habit1 = Habit(
        id: 'h1', name: 'A', category: 'Health', colorHex: 0, frequencyType: 'daily', targetValue: 1.0,
        createdAt: DateTime.now(), progressHistory: {'2026-05-24': 1.0, '2026-05-25': 1.0},
      );
      final habit2 = Habit(
        id: 'h2', name: 'B', category: 'Spiritual', colorHex: 0, frequencyType: 'daily', targetValue: 1.0,
        createdAt: DateTime.now(), progressHistory: {'2026-05-25': 1.0},
      );

      final distribution = StatsService.getCategoryDistribution([habit1, habit2]);
      
      // Total de completados = 3 (2 en Health, 1 en Spiritual)
      // Health: 2/3 = 66.666%
      // Spiritual: 1/3 = 33.333%
      expect(distribution['Health'], closeTo(66.67, 0.1));
      expect(distribution['Spiritual'], closeTo(33.33, 0.1));
    });
  });
}
