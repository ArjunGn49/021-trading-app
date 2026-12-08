import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tickbook/main.dart';

void main() {
  testWidgets('TickbookApp smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferences.getInstance();

    await tester.pumpWidget(
      const ProviderScope(
        child: TickbookApp(),
      ),
    );

    expect(find.text('Watchlist'), findsWidgets);
  });
}
