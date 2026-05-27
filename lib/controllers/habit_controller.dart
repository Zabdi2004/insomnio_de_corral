import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/habit.dart';
import '../services/storage_service.dart';
import '../services/stats_service.dart';

class HabitController extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  
  List<Habit> _habits = [];
  bool _isLoading = false;

  List<Habit> get habits => _habits;
  bool get isLoading => _isLoading;

  /// Carga los hábitos de almacenamiento local. Si está vacío, genera mock data.
  Future<void> loadHabits() async {
    _isLoading = true;
    notifyListeners();

    try {
      List<Habit> loaded = await _storageService.loadHabits();
      if (loaded.isEmpty) {
        // Cargar mock data para que la UI tenga información visual e histórica
        loaded = _generateMockData();
        await _storageService.saveHabits(loaded);
      }
      _habits = loaded;
    } catch (e) {
      print('Error en controller cargando hábitos: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Añade un nuevo hábito y lo persiste.
  Future<void> addHabit({
    required String name,
    required String category,
    required int colorHex,
    required String frequencyType,
    int? frequencyValue,
    List<int>? specificDays,
    required double targetValue,
    required String unit,
  }) async {
    final newHabit = Habit(
      id: const Uuid().v4(),
      name: name,
      category: category,
      colorHex: colorHex,
      frequencyType: frequencyType,
      frequencyValue: frequencyValue,
      specificDays: specificDays,
      targetValue: targetValue,
      unit: unit,
      createdAt: DateTime.now(),
      progressHistory: {},
    );

    _habits.add(newHabit);
    notifyListeners();
    await _storageService.saveHabits(_habits);
  }

  /// Actualiza un hábito existente y lo persiste.
  Future<void> updateHabit(Habit updatedHabit) async {
    final index = _habits.indexWhere((h) => h.id == updatedHabit.id);
    if (index != -1) {
      _habits[index] = updatedHabit;
      notifyListeners();
      await _storageService.saveHabits(_habits);
    }
  }

  /// Elimina un hábito por su ID y persiste los cambios.
  Future<void> deleteHabit(String id) async {
    _habits.removeWhere((h) => h.id == id);
    notifyListeners();
    await _storageService.saveHabits(_habits);
  }

  /// Registra o actualiza el progreso acumulativo de un hábito en una fecha.
  Future<void> logProgress(String habitId, DateTime date, double increment) async {
    final index = _habits.indexWhere((h) => h.id == habitId);
    if (index != -1) {
      final habit = _habits[index];
      final dateStr = StatsService.formatDate(date);
      
      final currentProgress = habit.progressHistory[dateStr] ?? 0.0;
      final newProgress = currentProgress + increment;

      // No permitir progreso menor a 0
      final updatedHistory = Map<String, double>.from(habit.progressHistory);
      updatedHistory[dateStr] = newProgress < 0.0 ? 0.0 : newProgress;

      _habits[index] = habit.copyWith(progressHistory: updatedHistory);
      notifyListeners();
      await _storageService.saveHabits(_habits);
    }
  }

  /// Alterna (toggle) la completación simple de un hábito en una fecha.
  /// Si estaba completo, pone el progreso a 0.0. Si no, lo pone al targetValue.
  Future<void> toggleHabitCompletion(String habitId, DateTime date) async {
    final index = _habits.indexWhere((h) => h.id == habitId);
    if (index != -1) {
      final habit = _habits[index];
      final dateStr = StatsService.formatDate(date);
      final isCurrentlyCompleted = habit.isCompletedOn(dateStr);

      final updatedHistory = Map<String, double>.from(habit.progressHistory);
      if (isCurrentlyCompleted) {
        updatedHistory[dateStr] = 0.0;
      } else {
        updatedHistory[dateStr] = habit.targetValue;
      }

      _habits[index] = habit.copyWith(progressHistory: updatedHistory);
      notifyListeners();
      await _storageService.saveHabits(_habits);
    }
  }

  /// Genera mock data de 30 días de historial para alimentar los dashboards y gráficos de la UI.
  List<Habit> _generateMockData() {
    final now = DateTime.now();
    final List<Habit> mockList = [];

    // Hábito 1: Meditación (Espiritual) - Diario
    final habit1 = Habit(
      id: 'mock-1',
      name: 'Meditating',
      category: 'Spiritual',
      colorHex: 0xFF42A5F5, // Azul
      frequencyType: 'daily',
      targetValue: 1.0,
      unit: 'times',
      createdAt: now.subtract(const Duration(days: 30)),
      progressHistory: {},
    );

    // Hábito 2: Journaling (Spiritual) - Diario
    final habit2 = Habit(
      id: 'mock-2',
      name: 'Journalling',
      category: 'Spiritual',
      colorHex: 0xFFAB47BC, // Morado
      frequencyType: 'daily',
      targetValue: 1.0,
      unit: 'times',
      createdAt: now.subtract(const Duration(days: 30)),
      progressHistory: {},
    );

    // Hábito 3: Drink Water (Health) - Conteo
    final habit3 = Habit(
      id: 'mock-3',
      name: 'Drink water',
      category: 'Health',
      colorHex: 0xFF26A69A, // Verde menta
      frequencyType: 'daily',
      targetValue: 2000.0, // 2000 ml
      unit: 'ml',
      createdAt: now.subtract(const Duration(days: 30)),
      progressHistory: {},
    );

    // Hábito 4: Workout (Health) - 3 veces por semana
    final habit4 = Habit(
      id: 'mock-4',
      name: 'Workout',
      category: 'Health',
      colorHex: 0xFFEC407A, // Rosa
      frequencyType: 'weekly_times',
      frequencyValue: 3,
      targetValue: 1.0,
      unit: 'times',
      createdAt: now.subtract(const Duration(days: 30)),
      progressHistory: {},
    );

    // Hábito 5: Budget Tracker (Finances) - Diario
    final habit5 = Habit(
      id: 'mock-5',
      name: 'Budget Tracker',
      category: 'Finances',
      colorHex: 0xFFFFCA28, // Amarillo
      frequencyType: 'daily',
      targetValue: 1.0,
      unit: 'times',
      createdAt: now.subtract(const Duration(days: 30)),
      progressHistory: {},
    );

    // Hábito 6: Cook (Social) - Días específicos (Lunes, Miércoles, Viernes)
    final habit6 = Habit(
      id: 'mock-6',
      name: 'Cooking',
      category: 'Social',
      colorHex: 0xFF26C6DA, // Celeste
      frequencyType: 'specific_days',
      specificDays: [1, 3, 5], // Lunes, Miércoles, Viernes
      targetValue: 1.0,
      unit: 'times',
      createdAt: now.subtract(const Duration(days: 30)),
      progressHistory: {},
    );

    mockList.addAll([habit1, habit2, habit3, habit4, habit5, habit6]);

    // Rellenar historial realista (últimos 30 días)
    for (int dayOffset = 30; dayOffset >= 0; dayOffset--) {
      final checkDate = now.subtract(Duration(days: dayOffset));
      final dateStr = StatsService.formatDate(checkDate);

      // Simular con aleatoriedad controlada para que parezca de verdad
      // Meditating: 80% probabilidad
      if (dayOffset % 5 != 0) {
        habit1.progressHistory[dateStr] = 1.0;
      }
      
      // Journalling: 90% probabilidad con rachas largas
      if (dayOffset % 10 != 0) {
        habit2.progressHistory[dateStr] = 1.0;
      }

      // Drink water: Cantidades variables
      if (dayOffset % 4 != 0) {
        // Meta 2000, simulamos beber entre 1500 y 2500
        habit3.progressHistory[dateStr] = (1500 + (dayOffset * 37) % 1100).toDouble();
      } else {
        habit3.progressHistory[dateStr] = 800.0; // fallido
      }

      // Workout: 3 veces por semana (completado usualmente)
      // Agrupamos por semana para asegurar que se cumpla
      final weekday = checkDate.weekday;
      if (weekday == 1 || weekday == 3 || weekday == 5) {
        if (dayOffset % 7 != 0) {
          habit4.progressHistory[dateStr] = 1.0;
        }
      }

      // Budget Tracker: 75%
      if (dayOffset % 4 != 1) {
        habit5.progressHistory[dateStr] = 1.0;
      }

      // Cooking: Lunes/Miércoles/Viernes (se hace la mayoría de veces)
      if (habit6.specificDays!.contains(weekday)) {
        if (dayOffset % 6 != 0) {
          habit6.progressHistory[dateStr] = 1.0;
        }
      }
    }

    return mockList;
  }
}
