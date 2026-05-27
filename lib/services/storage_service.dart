import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit.dart';

class StorageService {
  static const String _habitsKey = 'habits_key';

  /// Carga la lista de hábitos guardados desde SharedPreferences.
  /// Retorna una lista vacía si no hay datos guardados o si ocurre un error.
  Future<List<Habit>> loadHabits() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? habitsJsonList = prefs.getStringList(_habitsKey);
      
      if (habitsJsonList == null) {
        return [];
      }

      return habitsJsonList
          .map((jsonStr) => Habit.fromJson(jsonStr))
          .toList();
    } catch (e) {
      // Registrar error o manejarlo de acuerdo al plan
      print('Error cargando hábitos desde SharedPreferences: $e');
      return [];
    }
  }

  /// Guarda la lista completa de hábitos en SharedPreferences de forma asíncrona.
  Future<bool> saveHabits(List<Habit> habits) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> habitsJsonList = habits
          .map((habit) => habit.toJson())
          .toList();
      
      return await prefs.setStringList(_habitsKey, habitsJsonList);
    } catch (e) {
      print('Error guardando hábitos en SharedPreferences: $e');
      return false;
    }
  }
}
