import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fruit_result.dart';
import 'api_service.dart';

class HistoryService {
  static const String _key = 'fruit_history';

  // 讀取歷史紀錄
  static Future<List<FruitResult>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_key);

    if (raw == null) return [];

    final List<dynamic> data = jsonDecode(raw);

    return data.map((item) {
      return FruitResult.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  // 儲存分析結果
  static Future<FruitResult> saveResult(FruitResult result) async {
    final prefs = await SharedPreferences.getInstance();

    FruitResult savedResult = result;

    // 下載後端標註圖片
    if (result.imageUrl.isNotEmpty) {
      try {
        final url = Uri.parse('${ApiService.baseUrl}/')
            .resolve(result.imageUrl);

        final response = await http
            .get(url)
            .timeout(const Duration(seconds: 60));

        if (response.statusCode == 200) {
          final directory = await getApplicationDocumentsDirectory();

          final folder = Directory('${directory.path}/fruit_images');

          await folder.create(recursive: true);

          final file = File(
            '${folder.path}/fruit_'
            '${DateTime.now().microsecondsSinceEpoch}.jpg',
          );

          await file.writeAsBytes(response.bodyBytes);

          savedResult = result.withLocalImage(file.path);
        }
      } catch (_) {
        // 圖片下載失敗時，仍保留文字紀錄
      }
    }

    final history = await getHistory();

    history.insert(0, savedResult);

    await prefs.setString(
      _key,
      jsonEncode(history.map((item) => item.toJson()).toList()),
    );

    return savedResult;
  }

  // 清除全部歷史紀錄
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_key);

    final directory = await getApplicationDocumentsDirectory();

    final folder = Directory('${directory.path}/fruit_images');

    if (await folder.exists()) {
      await folder.delete(recursive: true);
    }
  }
}
