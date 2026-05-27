import 'package:intl/intl.dart';
import '../models/habit.dart';

class StreakResult {
  final int value;
  final String unit; // 'days' o 'weeks'

  StreakResult(this.value, this.unit);

  @override
  String toString() => '$value $unit';
}

class StatsService {
  
  /// Formatea un objeto DateTime a String YYYY-MM-DD
  static String formatDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  /// Determina si un día de la semana específico está programado para el hábito.
  /// DateTime.monday es 1, DateTime.sunday es 7.
  static bool isScheduledDay(Habit habit, DateTime date) {
    if (habit.frequencyType == 'daily') {
      return true;
    } else if (habit.frequencyType == 'specific_days') {
      return habit.specificDays?.contains(date.weekday) ?? false;
    }
    // Para 'weekly_times', no depende de un día de la semana específico
    return true;
  }

  /// Calcula la racha actual del hábito en base a su frecuencia.
  /// Si el hábito es semanal, calcula la racha en semanas.
  /// Si es diario o por días específicos, la calcula en días.
  static StreakResult calculateCurrentStreak(Habit habit, DateTime relativeTo) {
    if (habit.frequencyType == 'weekly_times') {
      return _calculateWeeklyStreak(habit, relativeTo);
    } else {
      return _calculateDailyOrSpecificStreak(habit, relativeTo);
    }
  }

  /// Calcula la racha máxima histórica del hábito en base a su frecuencia.
  static StreakResult calculateMaxStreak(Habit habit) {
    if (habit.frequencyType == 'weekly_times') {
      return _calculateMaxWeeklyStreak(habit);
    } else {
      return _calculateMaxDailyOrSpecificStreak(habit);
    }
  }

  /// Calcula la racha actual en días (para 'daily' y 'specific_days')
  static StreakResult _calculateDailyOrSpecificStreak(Habit habit, DateTime relativeTo) {
    int streak = 0;
    DateTime current = relativeTo;
    
    // Si la fecha de creación del hábito es posterior a relativeTo, la racha es 0
    if (habit.createdAt.isAfter(relativeTo)) {
      return StreakResult(0, 'days');
    }

    while (true) {
      // No comprobar antes de la fecha de creación
      if (current.isBefore(DateTime(habit.createdAt.year, habit.createdAt.month, habit.createdAt.day))) {
        break;
      }

      final dateStr = formatDate(current);
      final isScheduled = isScheduledDay(habit, current);

      if (isScheduled) {
        if (habit.isCompletedOn(dateStr)) {
          streak++;
        } else {
          // Si hoy (relativeTo) no está completado, no rompemos la racha todavía
          // ya que el usuario tiene el resto del día para completarlo.
          final isToday = current.year == relativeTo.year &&
                           current.month == relativeTo.month &&
                           current.day == relativeTo.day;
          
          if (!isToday) {
            break;
          }
        }
      }
      
      current = current.subtract(const Duration(days: 1));
    }

    return StreakResult(streak, 'days');
  }

  /// Calcula la racha máxima histórica en días (para 'daily' y 'specific_days')
  static StreakResult _calculateMaxDailyOrSpecificStreak(Habit habit) {
    int maxStreak = 0;
    int currentStreak = 0;

    // Ordenar todas las fechas en las que el hábito tiene progreso registrado
    final sortedDates = habit.progressHistory.keys.toList()..sort();
    if (sortedDates.isEmpty) {
      return StreakResult(0, 'days');
    }

    DateTime startDate = habit.createdAt;
    DateTime endDate = DateTime.now();
    
    DateTime current = DateTime(startDate.year, startDate.month, startDate.day);
    final limit = DateTime(endDate.year, endDate.month, endDate.day);

    while (!current.isAfter(limit)) {
      final dateStr = formatDate(current);
      final isScheduled = isScheduledDay(habit, current);

      if (isScheduled) {
        if (habit.isCompletedOn(dateStr)) {
          currentStreak++;
          if (currentStreak > maxStreak) {
            maxStreak = currentStreak;
          }
        } else {
          currentStreak = 0;
        }
      }
      current = current.add(const Duration(days: 1));
    }

    return StreakResult(maxStreak, 'days');
  }

  /// Helper para obtener el lunes de la semana de una fecha específica
  static DateTime _startOfWeek(DateTime date) {
    return date.subtract(Duration(days: date.weekday - 1));
  }

  /// Verifica si una semana específica (representada por su lunes de inicio) cumple con la meta semanal
  static bool _isWeekCompleted(Habit habit, DateTime startOfWeek) {
    int completionsInWeek = 0;
    for (int i = 0; i < 7; i++) {
      final currentDay = startOfWeek.add(Duration(days: i));
      final dateStr = formatDate(currentDay);
      if (habit.isCompletedOn(dateStr)) {
        completionsInWeek++;
      }
    }
    final target = habit.frequencyValue ?? 1;
    return completionsInWeek >= target;
  }

  /// Calcula la racha actual en semanas (para 'weekly_times')
  static StreakResult _calculateWeeklyStreak(Habit habit, DateTime relativeTo) {
    int streak = 0;
    DateTime currentWeekMon = _startOfWeek(relativeTo);
    final creationWeekMon = _startOfWeek(habit.createdAt);

    while (!currentWeekMon.isBefore(creationWeekMon)) {
      final isWeekDone = _isWeekCompleted(habit, currentWeekMon);
      
      if (isWeekDone) {
        streak++;
      } else {
        // Si es la semana actual, no rompemos la racha todavía
        // ya que el usuario puede completarla antes del domingo.
        final isCurrentWeek = currentWeekMon.year == _startOfWeek(relativeTo).year &&
                             currentWeekMon.month == _startOfWeek(relativeTo).month &&
                             currentWeekMon.day == _startOfWeek(relativeTo).day;
        
        if (!isCurrentWeek) {
          break;
        }
      }
      currentWeekMon = currentWeekMon.subtract(const Duration(days: 7));
    }

    return StreakResult(streak, 'weeks');
  }

  /// Calcula la racha máxima histórica en semanas (para 'weekly_times')
  static StreakResult _calculateMaxWeeklyStreak(Habit habit) {
    int maxStreak = 0;
    int currentStreak = 0;

    final creationWeekMon = _startOfWeek(habit.createdAt);
    final currentWeekMon = _startOfWeek(DateTime.now());

    DateTime tempWeek = creationWeekMon;

    while (!tempWeek.isAfter(currentWeekMon)) {
      if (_isWeekCompleted(habit, tempWeek)) {
        currentStreak++;
        if (currentStreak > maxStreak) {
          maxStreak = currentStreak;
        }
      } else {
        currentStreak = 0;
      }
      tempWeek = tempWeek.add(const Duration(days: 7));
    }

    return StreakResult(maxStreak, 'weeks');
  }

  /// Calcula el porcentaje de cumplimiento general del hábito desde su creación.
  static double calculateCompletionRate(Habit habit) {
    final now = DateTime.now();
    if (habit.createdAt.isAfter(now)) return 0.0;

    int totalScheduled = 0;
    int totalCompleted = 0;

    if (habit.frequencyType == 'weekly_times') {
      // Porcentaje por semanas completadas
      final creationWeekMon = _startOfWeek(habit.createdAt);
      final currentWeekMon = _startOfWeek(now);
      
      DateTime tempWeek = creationWeekMon;
      while (!tempWeek.isAfter(currentWeekMon)) {
        totalScheduled++;
        if (_isWeekCompleted(habit, tempWeek)) {
          totalCompleted++;
        }
        tempWeek = tempWeek.add(const Duration(days: 7));
      }
    } else {
      // Porcentaje por días completados
      DateTime current = DateTime(habit.createdAt.year, habit.createdAt.month, habit.createdAt.day);
      final limit = DateTime(now.year, now.month, now.day);

      while (!current.isAfter(limit)) {
        if (isScheduledDay(habit, current)) {
          totalScheduled++;
          if (habit.isCompletedOn(formatDate(current))) {
            totalCompleted++;
          }
        }
        current = current.add(const Duration(days: 1));
      }
    }

    if (totalScheduled == 0) return 0.0;
    return (totalCompleted / totalScheduled) * 100.0;
  }

  /// Calcula la distribución de hábitos completados por categoría.
  /// Retorna un mapa de NombreCategoría -> Porcentaje (0.0 a 100.0).
  static Map<String, double> getCategoryDistribution(List<Habit> habits) {
    if (habits.isEmpty) return {};

    final Map<String, int> completionsByCategory = {};
    int totalCompletions = 0;

    for (final habit in habits) {
      // Contar cuántas veces se ha completado este hábito en total en su historial
      int habitCompletions = 0;
      for (final dateStr in habit.progressHistory.keys) {
        if (habit.isCompletedOn(dateStr)) {
          habitCompletions++;
        }
      }

      if (habitCompletions > 0) {
        completionsByCategory[habit.category] = (completionsByCategory[habit.category] ?? 0) + habitCompletions;
        totalCompletions += habitCompletions;
      }
    }

    if (totalCompletions == 0) {
      // Si no hay completados, repartir equitativamente entre las categorías de hábitos existentes
      final Map<String, double> equalDist = {};
      final categories = habits.map((h) => h.category).toSet();
      if (categories.isEmpty) return {};
      final share = 100.0 / categories.length;
      for (final cat in categories) {
        equalDist[cat] = share;
      }
      return equalDist;
    }

    return completionsByCategory.map(
      (category, count) => MapEntry(category, (count / totalCompletions) * 100.0),
    );
  }

  /// Genera datos para el gráfico de barras semanal (Complete vs Incomplete Tasks en la UI).
  /// Retorna una lista con la cantidad de hábitos completados en cada día de la semana provista (7 días, de Lunes a Domingo).
  static List<int> getWeeklyCompletionCount(List<Habit> habits, DateTime startOfWeek) {
    final List<int> counts = List.filled(7, 0);

    for (int i = 0; i < 7; i++) {
      final day = startOfWeek.add(Duration(days: i));
      final dateStr = formatDate(day);

      int completedOnDay = 0;
      for (final habit in habits) {
        if (habit.isCompletedOn(dateStr)) {
          completedOnDay++;
        }
      }
      counts[i] = completedOnDay;
    }

    return counts;
  }

  /// Genera los datos históricos acumulados para el gráfico de líneas (Daily Habit Tracker).
  /// Retorna una lista de puntos de tendencia de hábitos completados de los últimos N días.
  static List<double> getDailyCompletionTrend(List<Habit> habits, int lastNDays) {
    final List<double> trend = [];
    final today = DateTime.now();

    for (int i = lastNDays - 1; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final dateStr = formatDate(day);

      int completedOnDay = 0;
      for (final habit in habits) {
        if (habit.isCompletedOn(dateStr)) {
          completedOnDay++;
        }
      }
      trend.add(completedOnDay.toDouble());
    }

    return trend;
  }
}
