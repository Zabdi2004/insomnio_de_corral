import 'dart:convert';

class Habit {
  final String id;
  final String name;
  final String category;
  final int colorHex;
  final String frequencyType; // 'daily', 'weekly_times', 'specific_days'
  final int? frequencyValue;   // Ej: 3 (para 3 veces a la semana)
  final List<int>? specificDays; // Ej: [1, 3, 5] (Lunes, Miércoles, Viernes - 1 a 7)
  final double targetValue;    // Meta diaria (ej: 10.0 para páginas, 1.0 para check simple)
  final String unit;           // Unidad de medida (ej: 'times', 'pages', 'ml')
  final DateTime createdAt;
  final Map<String, double> progressHistory; // Fecha (YYYY-MM-DD) -> Progreso acumulado

  Habit({
    required this.id,
    required this.name,
    required this.category,
    required this.colorHex,
    required this.frequencyType,
    this.frequencyValue,
    this.specificDays,
    required this.targetValue,
    this.unit = 'times',
    required this.createdAt,
    required this.progressHistory,
  });

  /// Verifica si el hábito se completó en un día específico.
  /// Se considera completado si el progreso acumulado es mayor o igual a la meta diaria.
  bool isCompletedOn(String dateStr) {
    final progress = progressHistory[dateStr] ?? 0.0;
    return progress >= targetValue;
  }

  /// Retorna el progreso de un día específico.
  double getProgressOn(String dateStr) {
    return progressHistory[dateStr] ?? 0.0;
  }

  /// Retorna la fracción de progreso de un día específico (de 0.0 a 1.0).
  double getProgressFractionOn(String dateStr) {
    if (targetValue <= 0) return 0.0;
    final progress = getProgressOn(dateStr);
    final fraction = progress / targetValue;
    return fraction > 1.0 ? 1.0 : fraction;
  }

  Habit copyWith({
    String? id,
    String? name,
    String? category,
    int? colorHex,
    String? frequencyType,
    int? frequencyValue,
    List<int>? specificDays,
    double? targetValue,
    String? unit,
    DateTime? createdAt,
    Map<String, double>? progressHistory,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      colorHex: colorHex ?? this.colorHex,
      frequencyType: frequencyType ?? this.frequencyType,
      frequencyValue: frequencyValue ?? this.frequencyValue,
      specificDays: specificDays ?? this.specificDays,
      targetValue: targetValue ?? this.targetValue,
      unit: unit ?? this.unit,
      createdAt: createdAt ?? this.createdAt,
      progressHistory: progressHistory ?? Map<String, double>.from(this.progressHistory),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'colorHex': colorHex,
      'frequencyType': frequencyType,
      'frequencyValue': frequencyValue,
      'specificDays': specificDays,
      'targetValue': targetValue,
      'unit': unit,
      'createdAt': createdAt.toIso8601String(),
      'progressHistory': progressHistory,
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    // Manejar conversión segura de tipos numéricos y dinámicos
    final rawHistory = map['progressHistory'] as Map<dynamic, dynamic>? ?? {};
    final progressHistory = rawHistory.map<String, double>(
      (key, value) => MapEntry(key.toString(), (value as num).toDouble()),
    );

    return Habit(
      id: map['id'] as String,
      name: map['name'] as String,
      category: map['category'] as String,
      colorHex: map['colorHex'] as int,
      frequencyType: map['frequencyType'] as String,
      frequencyValue: map['frequencyValue'] as int?,
      specificDays: (map['specificDays'] as List<dynamic>?)?.map((e) => e as int).toList(),
      targetValue: (map['targetValue'] as num).toDouble(),
      unit: map['unit'] as String? ?? 'times',
      createdAt: DateTime.parse(map['createdAt'] as String),
      progressHistory: progressHistory,
    );
  }

  String toJson() => json.encode(toMap());

  factory Habit.fromJson(String source) => Habit.fromMap(json.decode(source) as Map<String, dynamic>);
}
