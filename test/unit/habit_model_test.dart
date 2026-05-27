import 'package:flutter_test/flutter_test.dart';
import 'package:insomnio_de_corral/models/habit.dart';

void main() {
  group('Habit Model Tests', () {
    test('Should create a Habit successfully with default values', () {
      final now = DateTime.now();
      final habit = Habit(
        id: '1',
        name: 'Leer',
        category: 'Salud',
        colorHex: 0xFF42A5F5,
        frequencyType: 'daily',
        targetValue: 10.0,
        unit: 'pages',
        createdAt: now,
        progressHistory: {},
      );

      expect(habit.id, '1');
      expect(habit.name, 'Leer');
      expect(habit.targetValue, 10.0);
      expect(habit.unit, 'pages');
      expect(habit.progressHistory.isEmpty, true);
    });

    test('isCompletedOn should return true only when progress >= targetValue', () {
      final now = DateTime.now();
      final habit = Habit(
        id: '1',
        name: 'Agua',
        category: 'Salud',
        colorHex: 0xFF42A5F5,
        frequencyType: 'daily',
        targetValue: 2000.0,
        unit: 'ml',
        createdAt: now,
        progressHistory: {
          '2026-05-24': 1500.0,
          '2026-05-25': 2000.0,
          '2026-05-26': 2500.0,
        },
      );

      expect(habit.isCompletedOn('2026-05-24'), false);
      expect(habit.isCompletedOn('2026-05-25'), true);
      expect(habit.isCompletedOn('2026-05-26'), true);
      expect(habit.isCompletedOn('2026-05-27'), false); // No progress recorded
    });

    test('getProgressFractionOn should return values clamped between 0.0 and 1.0', () {
      final now = DateTime.now();
      final habit = Habit(
        id: '1',
        name: 'Check',
        category: 'Salud',
        colorHex: 0xFF42A5F5,
        frequencyType: 'daily',
        targetValue: 2.0,
        createdAt: now,
        progressHistory: {
          '2026-05-24': 0.0,
          '2026-05-25': 1.0,
          '2026-05-26': 3.0,
        },
      );

      expect(habit.getProgressFractionOn('2026-05-24'), 0.0);
      expect(habit.getProgressFractionOn('2026-05-25'), 0.5);
      expect(habit.getProgressFractionOn('2026-05-26'), 1.0); // Clamped
    });

    test('Should serialize and deserialize JSON correctly', () {
      final now = DateTime(2026, 5, 24, 12, 0, 0);
      final habit = Habit(
        id: 'test-json',
        name: 'Ejercicio',
        category: 'Salud',
        colorHex: 0xFF00FF00,
        frequencyType: 'specific_days',
        specificDays: [1, 3, 5],
        targetValue: 1.0,
        unit: 'times',
        createdAt: now,
        progressHistory: {'2026-05-24': 1.0},
      );

      final jsonStr = habit.toJson();
      final deserialized = Habit.fromJson(jsonStr);

      expect(deserialized.id, habit.id);
      expect(deserialized.name, habit.name);
      expect(deserialized.colorHex, habit.colorHex);
      expect(deserialized.frequencyType, habit.frequencyType);
      expect(deserialized.specificDays, [1, 3, 5]);
      expect(deserialized.createdAt, now);
      expect(deserialized.progressHistory['2026-05-24'], 1.0);
    });

    test('copyWith should clone the object and apply overrides', () {
      final now = DateTime.now();
      final habit = Habit(
        id: '1',
        name: 'Original',
        category: 'A',
        colorHex: 123,
        frequencyType: 'daily',
        targetValue: 1.0,
        createdAt: now,
        progressHistory: {'2026-05-24': 1.0},
      );

      final updated = habit.copyWith(name: 'Modificado', targetValue: 5.0);

      expect(updated.id, habit.id);
      expect(updated.name, 'Modificado');
      expect(updated.targetValue, 5.0);
      expect(updated.category, habit.category);
      expect(updated.progressHistory['2026-05-24'], 1.0);
    });
  });
}
