import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_ai/main.dart';

void main() {
  testWidgets('Fruit AI 首頁測試', (tester) async {
    await tester.pumpWidget(const FruitApp());

    expect(find.text('Fruit AI'), findsOneWidget);
    expect(find.text('水果外觀辨識'), findsOneWidget);
    expect(find.text('開始分析'), findsOneWidget);
  });
}
