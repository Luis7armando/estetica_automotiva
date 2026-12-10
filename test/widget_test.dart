import 'package:flutter_test/flutter_test.dart';
import 'package:estetica_automotiva/main.dart';
import 'package:estetica_automotiva/screens/login_screen.dart';

void main() {
  testWidgets('Carrega tela de login', (WidgetTester tester) async {
    await tester.pumpWidget(const EsteticaApp());
    await tester.pump();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}