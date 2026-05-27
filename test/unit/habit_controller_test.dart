import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:insomnio_de_corral/controllers/habit_controller.dart';
import 'package:insomnio_de_corral/models/habit.dart';

void main() {
  group('HabitController Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('loadHabits should populate mock data on first load when store is empty', () async {
      final controller = HabitController();
      
      expect(controller.habits.isEmpty, true);
      expect(controller.isLoading, false);

      final future = controller.loadHabits();
      expect(controller.isLoading, true);

      await future;
      expect(controller.isLoading, false);
      expect(controller.habits.isNotEmpty, true);
      expect(controller.habits.length, 6); // Tenemos 6 hábitos mock generados
    });

    test('addHabit should add to local list and notify listeners', () async {
      final controller = HabitController();
      await controller.loadHabits(); // Carga inicial
      
      final initialCount = controller.habits.length;

      bool notified = false;
      controller.addListener(() {
        notified = true;
      });

      await controller.addHabit(
        name: 'Nuevo Hábito',
        category: 'Social',
        colorHex: 0xFFFFFFFF,
        frequencyType: 'daily',
        targetValue: 1.0,
        unit: 'times',
      );

      expect(controller.habits.length, initialCount + 1);
      expect(controller.habits.last.name, 'Nuevo Hábito');
      expect(notified, true);
    });

    test('toggleHabitCompletion should alternate progress between 0 and targetValue', () async {
      final controller = HabitController();
      await controller.loadHabits();

      final targetHabit = controller.habits.first;
      final today = DateTime.now();
      final dateStr = today.toIso8601String().substring(0, 10);

      // Asegurar que comience incompleto (progreso 0.0 o vacío)
      if (targetHabit.isCompletedOn(dateStr)) {
        await controller.toggleHabitCompletion(targetHabit.id, today);
      }

      expect(controller.habits.first.isCompletedOn(dateStr), false);

      // Alternar a completado
      await controller.toggleHabitCompletion(targetHabit.id, today);
      expect(controller.habits.first.isCompletedOn(dateStr), true);
      expect(controller.habits.first.getProgressOn(dateStr), targetHabit.targetValue);

      // Alternar a incompleto nuevamente
      await controller.toggleHabitCompletion(targetHabit.id, today);
      expect(controller.habits.first.isCompletedOn(dateStr), false);
      expect(controller.habits.first.getProgressOn(dateStr), 0.0);
    });

    test('logProgress should accumulate value and clamp correctly', () async {
      final controller = HabitController();
      await controller.loadHabits();

      // Buscar el hábito cuantitativo "Drink water" (mock-3)
      final index = controller.habits.indexWhere((h) => h.id == 'mock-3');
      expect(index, isNot(-1));

      final habitId = controller.habits[index].id;
      final today = DateTime.now();
      final dateStr = today.toIso8601String().substring(0, 10);

      // Resetear progreso para hoy
      final initialHabit = controller.habits[index].copyWith(
        progressHistory: {dateStr: 0.0},
      );
      await controller.updateHabit(initialHabit);

      // Añadir 250ml
      await controller.logProgress(habitId, today, 250.0);
      expect(controller.habits[index].getProgressOn(dateStr), 250.0);

      // Añadir 500ml más
      await controller.logProgress(habitId, today, 500.0);
      expect(controller.habits[index].getProgressOn(dateStr), 750.0);

      // Restar 100ml
      await controller.logProgress(habitId, today, -100.0);
      expect(controller.habits[index].getProgressOn(dateStr), 650.0);
    });

    test('deleteHabit should remove habit from list', () async {
      final controller = HabitController();
      await controller.loadHabits();

      final idToDelete = controller.habits.first.id;
      final initialCount = controller.habits.length;

      await controller.deleteHabit(idToDelete);

      expect(controller.habits.length, initialCount - 1);
      expect(controller.habits.any((h) => h.id == idToDelete), false);
    });
  });
}
