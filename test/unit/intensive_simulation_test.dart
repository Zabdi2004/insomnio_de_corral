import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:insomnio_de_corral/models/habit.dart';
import 'package:insomnio_de_corral/services/storage_service.dart';
import 'package:insomnio_de_corral/services/stats_service.dart';
import 'package:insomnio_de_corral/controllers/habit_controller.dart';

void main() {
  group('Intensive Simulation & Stress Tests', () {
    
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('1. Concurrency & High Load Persistence (500 habits stress test)', () async {
      final storageService = StorageService();
      final List<Habit> habits = [];
      final now = DateTime.now();

      // Generar 500 hábitos con diferentes categorías e historiales
      for (int i = 0; i < 500; i++) {
        habits.add(Habit(
          id: 'stress-id-$i',
          name: 'Hábito de Estrés $i',
          category: i % 2 == 0 ? 'Salud' : 'Finanzas',
          colorHex: 0xFF00FF00,
          frequencyType: 'daily',
          targetValue: 1.0,
          createdAt: now,
          progressHistory: {
            StatsService.formatDate(now): 1.0,
            StatsService.formatDate(now.subtract(const Duration(days: 1))): 1.0,
          },
        ));
      }

      // Guardar 500 hábitos en SharedPreferences
      final saveResult = await storageService.saveHabits(habits);
      expect(saveResult, true);

      // Cargar los 500 hábitos y comprobar integridad
      final loadedHabits = await storageService.loadHabits();
      expect(loadedHabits.length, 500);
      expect(loadedHabits[250].id, 'stress-id-250');
      expect(loadedHabits[499].name, 'Hábito de Estrés 499');
    });

    test('2. Long History Performance (10 Years of Daily History Simulation)', () {
      final startDate = DateTime.now().subtract(const Duration(days: 365 * 10)); // 10 años atrás
      final progressMap = <String, double>{};
      
      // Simular progreso diario ininterrumpido durante 10 años
      DateTime tempDate = startDate;
      final today = DateTime.now();
      while (!tempDate.isAfter(today)) {
        progressMap[StatsService.formatDate(tempDate)] = 1.0;
        tempDate = tempDate.add(const Duration(days: 1));
      }

      final longTermHabit = Habit(
        id: 'long-term-id',
        name: 'Hábito de 10 Años',
        category: 'Spiritual',
        colorHex: 0xFFFFFFFF,
        frequencyType: 'daily',
        targetValue: 1.0,
        createdAt: startDate,
        progressHistory: progressMap,
      );

      // Medir rendimiento de los algoritmos de cálculo de rachas sobre este set gigante de datos
      final stopwatch = Stopwatch()..start();
      
      final currentStreak = StatsService.calculateCurrentStreak(longTermHabit, today);
      final maxStreak = StatsService.calculateMaxStreak(longTermHabit);
      final completionRate = StatsService.calculateCompletionRate(longTermHabit);

      stopwatch.stop();

      // Comprobar que los cálculos tardaron menos de 250 milisegundos (rendimiento en tiempo real)
      expect(stopwatch.elapsedMilliseconds, lessThan(250));
      expect(currentStreak.value, progressMap.length); // Racha perfecta de 10 años
      expect(maxStreak.value, progressMap.length);
      expect(completionRate, 100.0);
    });

    test('3. Date Boundaries & Leap Years Streak Verification', () {
      // Caso 1: Racha en año bisiesto (2024). Febrero tiene 29 días.
      // Si completamos 28 de feb, 29 de feb, y 1 de marzo, la racha debe ser 3.
      final leapYearHabit = Habit(
        id: 'leap-habit',
        name: 'Bisiesto',
        category: 'Salud',
        colorHex: 0,
        frequencyType: 'daily',
        targetValue: 1.0,
        createdAt: DateTime(2024, 2, 20),
        progressHistory: {
          '2024-02-28': 1.0,
          '2024-02-29': 1.0,
          '2024-03-01': 1.0,
        },
      );

      final streakLeap = StatsService.calculateCurrentStreak(leapYearHabit, DateTime(2024, 3, 1));
      expect(streakLeap.value, 3); // 28, 29, 1

      // Caso 2: Racha en cambio de mes tradicional. 31 de Octubre a 1 de Noviembre.
      final monthBoundaryHabit = Habit(
        id: 'month-habit',
        name: 'Cambio de Mes',
        category: 'Salud',
        colorHex: 0,
        frequencyType: 'daily',
        targetValue: 1.0,
        createdAt: DateTime(2024, 10, 20),
        progressHistory: {
          '2024-10-30': 1.0,
          '2024-10-31': 1.0,
          '2024-11-01': 1.0,
        },
      );

      final streakMonth = StatsService.calculateCurrentStreak(monthBoundaryHabit, DateTime(2024, 11, 1));
      expect(streakMonth.value, 3);
    });

    test('4. Robustness to Corrupted Storage JSON Data', () async {
      final storageService = StorageService();
      final prefs = await SharedPreferences.getInstance();

      // Guardar una lista con un JSON malformado o corrupto en el almacenamiento local
      await prefs.setStringList('habits_key', [
        '{"id": "1", "name": "Malo", "targetValue": "no-es-un-numero"}', // Tipos de datos corruptos
        '{json-malformado-sin-llaves}', // Sintaxis rota
      ]);

      // Comprobar que StorageService atrapa la excepción y retorna una lista vacía de forma segura
      final habits = await storageService.loadHabits();
      expect(habits, isEmpty);
    });

    test('5. Notification Stress & Rapid User Interaction Simulation', () async {
      final controller = HabitController();
      await controller.loadHabits(); // Carga mock data inicial

      final habitId = controller.habits.first.id;
      final today = DateTime.now();

      int notificationsCount = 0;
      controller.addListener(() {
        notificationsCount++;
      });

      // Simular 100 interacciones de clic rápido de usuario seguidas
      for (int i = 0; i < 100; i++) {
        // Alternar el estado de completación rápidamente
        await controller.toggleHabitCompletion(habitId, today);
      }

      // Debe haber notificado 100 veces a los escuchas de la UI
      expect(notificationsCount, 100);
      
      // Comprobar que el valor final para hoy es correcto (impar = completado, par = incompleto)
      // Como hicimos 100 toggles sobre un estado inicial falso, el estado final debe ser falso (incompleto)
      final dateStr = StatsService.formatDate(today);
      expect(controller.habits.first.isCompletedOn(dateStr), false);
    });
  });
}
