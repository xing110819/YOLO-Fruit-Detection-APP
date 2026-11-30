import 'package:flutter/material.dart';

import 'pages/home_page.dart';

// 程式進入點：先初始化 Flutter binding，再啟動根元件。
void main() {
  // 確保 Flutter 與平台服務的橋接已初始化。
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FruitApp());
}

// 根元件不持有可變狀態，因此使用 StatelessWidget。
class FruitApp extends StatelessWidget {
  const FruitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // 應用程式標題；Android 桌面名稱另由 Manifest 設定。
      title: 'YOLO-Fruit-Detection-APP',
      debugShowCheckedModeBanner: false,
      // 統一 Material 3 主題、綠色配色及頁面背景。
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF347B48),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7FAF5),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          backgroundColor: Color(0xFFE5EFE0),
          foregroundColor: Color(0xFF285B36),
          elevation: 0,
        ),
      ),
      // 啟動後顯示首頁，辨識功能由 HomePage 管理。
      home: const HomePage(),
    );
  }
}