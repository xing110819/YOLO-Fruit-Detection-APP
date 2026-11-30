import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fruit_result.dart';
import 'api_service.dart';

// 管理裝置內的歷史紀錄；沒有帳號或雲端同步。
class HistoryService {
  // SharedPreferences 中儲存 JSON 字串的鍵名。
  static const String _key = 'fruit_history';

  // 讀取歷史紀錄
  static Future<List<FruitResult>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    // 取出本機 JSON 字串；第一次使用可能不存在。
    final String? raw = prefs.getString(_key);

    if (raw == null) return [];

    // 反序列化為清單，再逐筆轉成 FruitResult。
    final List<dynamic> data = jsonDecode(raw);

    return data.map((item) {
      return FruitResult.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  // 儲存分析結果
  static Future<FruitResult> saveResult(FruitResult result) async {
    final prefs = await SharedPreferences.getInstance();

    // 先保留原結果；下載成功時再補上本機圖片路徑。
    FruitResult savedResult = result;

    // 下載後端標註圖片
    if (result.imageUrl.isNotEmpty) {
      try {
        // resolve 同時支援相對路徑與完整 URL。
        final url = Uri.parse('${ApiService.baseUrl}/')
            .resolve(result.imageUrl);

        // 下載標註圖片，設定 60 秒逾時。
        final response = await http
            .get(url)
            .timeout(const Duration(seconds: 60));

        if (response.statusCode == 200) {
          // 取得 APP 專用文件目錄，不依賴相簿公開路徑。
          final directory = await getApplicationDocumentsDirectory();

          final folder = Directory('${directory.path}/fruit_images');

          // 不存在時建立圖片資料夾。
          await folder.create(recursive: true);

          // 使用微秒時間戳建立檔名，避免一般情況下本機圖片覆寫。
          final file = File(
            '${folder.path}/fruit_'
                '${DateTime.now().microsecondsSinceEpoch}.jpg',
          );

          // 將 HTTP 回應位元組寫入本機檔案。
          await file.writeAsBytes(response.bodyBytes);

          // 保留本機路徑，日後優先顯示已下載圖片。
          savedResult = result.withLocalImage(file.path);
        }
      } catch (_) {
        // 圖片下載失敗時，仍保留文字紀錄
      }
    }

    final history = await getHistory();

    // 最新紀錄插在清單第一筆。
    history.insert(0, savedResult);

    // 將整份清單序列化成 JSON 字串儲存。
    await prefs.setString(
      _key,
      jsonEncode(history.map((item) => item.toJson()).toList()),
    );

    return savedResult;
  }

  // 清除全部歷史紀錄
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();

    // 刪除本機文字紀錄。
    await prefs.remove(_key);

    final directory = await getApplicationDocumentsDirectory();

    final folder = Directory('${directory.path}/fruit_images');

    if (await folder.exists()) {
      // 遞迴刪除 APP 自己的歷史圖片資料夾。
      await folder.delete(recursive: true);
    }
  }
}