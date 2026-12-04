import 'package:flutter_test/flutter_test.dart';
import 'package:unfinished/main.dart';

void main() {
  testWidgets('app starts', (tester) async {
    await tester.pumpWidget(const UnfinishedApp());
    expect(find.text('Unfinished'), findsOneWidget);
  });
}
