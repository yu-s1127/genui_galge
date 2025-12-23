import 'package:flutter_test/flutter_test.dart';
import 'package:genui_galge/main.dart';

void main() {
  testWidgets('App launches with title screen', (WidgetTester tester) async {
    await tester.pumpWidget(const GalgeApp());

    // タイトル画面が表示されることを確認
    expect(find.text('桜花学園'), findsOneWidget);
    expect(find.text('START'), findsOneWidget);
  });
}
