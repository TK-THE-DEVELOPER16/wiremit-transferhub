import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/main.dart';

void main() {
  testWidgets('TransferHub app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const TransferHubApp());

    expect(find.text('Wiremit'), findsOneWidget);
  });
}