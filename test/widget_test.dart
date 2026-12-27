import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aka_et_mat/main.dart';

void main() {
  testWidgets("L'écran d'accueil propose les trois jeux", (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AkaMatApp());
    await tester.pump();

    expect(find.text('Aka & Mat'), findsOneWidget);
    expect(find.text('Échecs'), findsOneWidget);
    expect(find.text('Dames'), findsOneWidget);
    expect(find.text('Sudoku'), findsOneWidget);
  });
}
