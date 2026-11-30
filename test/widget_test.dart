// YOLO-Fruit-Detection-APP V3.0
// 功能：首頁自動化測試

import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_ai/main.dart';

void main() {
  // 建立 Widget 測試，確認首頁正常顯示。
  testWidgets(
    'YOLO-Fruit-Detection-APP 首頁測試',
        (tester) async {

      // 啟動 APP 根元件。
      await tester.pumpWidget(const FruitApp());

      // 確認 APP 首頁標題正確。
      expect(
        find.text('YOLO-Fruit-Detection-APP'),
        findsOneWidget,
      );

      // 確認水果外觀辨識標題存在。
      expect(
        find.text('水果外觀辨識'),
        findsOneWidget,
      );

      // 確認開始分析按鈕存在。
      expect(
        find.text('開始分析'),
        findsOneWidget,
      );
    },
  );
}