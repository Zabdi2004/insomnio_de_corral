import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:insomnio_de_corral/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Habit Tracker dashboard builds and displays title', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle(); // Esperar a que termine la carga asíncrona (mock data)

    // Verificar que se muestre el título principal del panel
    expect(find.text('Habit Tracker'), findsOneWidget);
    expect(find.text('Lógica & Datos (Persona 2)'), findsOneWidget);
    
    // Verificar que la lista contenga los hábitos mock iniciales creados (ej. "Meditating")
    expect(find.text('Meditating'), findsOneWidget);
    expect(find.text('Journalling'), findsOneWidget);
  });
}
