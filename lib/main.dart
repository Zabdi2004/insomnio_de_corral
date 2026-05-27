import 'package:flutter/material.dart';
import 'models/habit.dart';
import 'controllers/habit_controller.dart';
import 'services/stats_service.dart';

void main() {
  runApp(const MyApp());
}

/// Proveedor nativo de Flutter para HabitController usando InheritedNotifier.
/// Esto permite que Persona 1 consuma el controlador reactivamente mediante
/// [HabitProvider.of(context)] de forma limpia y eficiente sin paquetes externos.
class HabitProvider extends InheritedNotifier<HabitController> {
  const HabitProvider({
    super.key,
    required super.notifier,
    required super.child,
  });

  static HabitController of(BuildContext context) {
    final HabitProvider? result =
        context.dependOnInheritedWidgetOfExactType<HabitProvider>();
    assert(result != null, 'No HabitProvider found in context');
    return result!.notifier!;
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Instanciar el controlador de hábitos
    final habitController = HabitController()..loadHabits();

    return HabitProvider(
      notifier: habitController,
      child: MaterialApp(
        title: 'Insomnio de Corral',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF4A90E2),
            brightness: Brightness.light,
          ),
          fontFamily: 'Outfit', // Tipografía moderna pre-configurada
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF4A90E2),
            brightness: Brightness.dark,
          ),
          fontFamily: 'Outfit',
        ),
        themeMode: ThemeMode.system, // Soporte nativo para modo oscuro/claro
        home: const HabitDemoDashboard(),
      ),
    );
  }
}

class HabitDemoDashboard extends StatelessWidget {
  const HabitDemoDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = HabitProvider.of(context);
    final today = DateTime.now();
    final todayStr = StatsService.formatDate(today);

    // Calcular estadísticas generales
    final totalHabitsCount = controller.habits.length;
    final completedTodayCount = controller.habits
        .where((h) => h.isCompletedOn(todayStr))
        .length;

    // Calcular el porcentaje global de hoy
    final double completionPercentage = totalHabitsCount > 0
        ? (completedTodayCount / totalHabitsCount) * 100
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Habit Tracker',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
            ),
            Text(
              'Lógica & Datos (Persona 2)',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.loadHabits(),
            tooltip: 'Recargar Datos',
          ),
        ],
      ),
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tarjeta de Resumen Hoy
                  _buildSummaryCard(context, completionPercentage, completedTodayCount, totalHabitsCount),
                  const SizedBox(height: 24),
                  
                  // Título sección
                  const Text(
                    'Tus Hábitos Programados',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  // Lista de Hábitos
                  if (controller.habits.isEmpty)
                    _buildEmptyState()
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: controller.habits.length,
                      itemBuilder: (context, index) {
                        final habit = controller.habits[index];
                        return _buildHabitCard(context, controller, habit, today, todayStr);
                      },
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, double percentage, int completed, int total) {
    final color = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [color.withOpacity(0.85), color],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Progreso de hoy',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Has completado $completed de $total hábitos programados.',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 70,
                  height: 70,
                  child: CircularProgressIndicator(
                    value: percentage / 100,
                    strokeWidth: 8,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                Text(
                  '${percentage.toInt()}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHabitCard(BuildContext context, HabitController controller, Habit habit, DateTime today, String todayStr) {
    final isCompleted = habit.isCompletedOn(todayStr);
    final currentProgress = habit.getProgressOn(todayStr);
    final streak = StatsService.calculateCurrentStreak(habit, today);
    final completionRate = StatsService.calculateCompletionRate(habit);

    final Color habitColor = Color(habit.colorHex);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            // Círculo de color/categoría
            Container(
              width: 12,
              height: 48,
              decoration: BoxDecoration(
                color: habitColor,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(width: 16),
            
            // Info del Hábito
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      decoration: isCompleted ? TextDecoration.lineThrough : null,
                      color: isCompleted ? Colors.grey : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: habitColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          habit.category,
                          style: TextStyle(
                            fontSize: 10,
                            color: habitColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Mostrar racha actual
                      Icon(Icons.local_fire_department, size: 14, color: Colors.orange[700]),
                      Text(
                        ' ${streak.value} ${streak.unit == 'days' ? 'días' : 'sem'}',
                        style: TextStyle(fontSize: 12, color: Colors.orange[800], fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(width: 8),
                      // Mostrar porcentaje general de éxito
                      const Icon(Icons.analytics_outlined, size: 14, color: Colors.grey),
                      Text(
                        ' ${completionRate.toInt()}% éxito',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Progreso acumulado
                  Text(
                    'Progreso de hoy: ${currentProgress.toInt()}/${habit.targetValue.toInt()} ${habit.unit}',
                    style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
                  ),
                ],
              ),
            ),

            // Acciones del Hábito
            Row(
              children: [
                // Para hábitos con valor cuantitativo, permitir botón de incremento
                if (habit.targetValue > 1.0)
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, color: Colors.green),
                    onPressed: () {
                      // Incrementar un 10% del total o 1 unidad (según el caso)
                      final increment = habit.targetValue >= 100.0 ? 250.0 : 1.0;
                      controller.logProgress(habit.id, today, increment);
                    },
                    tooltip: 'Añadir progreso',
                  ),
                
                // Botón de Check para alternar completado
                IconButton(
                  icon: Icon(
                    isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: isCompleted ? habitColor : Colors.grey,
                    size: 28,
                  ),
                  onPressed: () {
                    controller.toggleHabitCompletion(habit.id, today);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.hourglass_empty, size: 48, color: Colors.grey),
              SizedBox(height: 12),
              Text(
                'No hay hábitos cargados',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                'Haz clic en el botón de actualizar arriba para cargar la mock data inicial.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
