import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;

import '../models/fruit_result.dart';

// 集中管理 HTTP 通訊，模型推論在遠端後端執行。
class ApiService {
  // Render 伺服器基礎網址。
  static const String baseUrl = 'https://guava-backend-ekg3.onrender.com';

  // 水果圖片分析端點。
  static const String classifyUrl = '$baseUrl/api/v1/classify';

  // 檢查伺服器狀態
  static Future<bool> checkServer() async {
    try {
      // 以 GET 檢查健康狀態；120 秒逾時用於等待可能的冷啟動。
      final response = await http
          .get(Uri.parse(baseUrl))
          .timeout(const Duration(seconds: 120));

      // HTTP 非 200 表示此程式不接受該回應。
      if (response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      // 只有回傳 online 才視為連線正常；不代表模型準確率。
      return data['status'] == 'online';
    } catch (_) {
      return false;
    }
  }

  // 上傳水果照片
  static Future<FruitResult> classifyImage(String imagePath) async {
    // 建立 HTTP client，請求結束後於 finally 釋放。
    final client = http.Client();

    try {
      // 使用 POST multipart/form-data 傳送檔案。
      final request = http.MultipartRequest('POST', Uri.parse(classifyUrl));

      // file 是後端約定的欄位名稱；imagePath 是手機圖片路徑。
      request.files.add(await http.MultipartFile.fromPath('file', imagePath));

      // 送出請求並讀取完整回應，最多等待 180 秒。
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 180));

      if (response.statusCode != 200) {
        throw Exception('伺服器分析失敗：${response.statusCode}');
      }

      // 以 UTF-8 解碼回應，避免中文資料亂碼。
      final json = jsonDecode(utf8.decode(response.bodyBytes));

      // 驗證 status 與巢狀 data 結構，再進行解析。
      if (json is! Map || json['status'] != 'success' || json['data'] is! Map) {
        throw Exception('後端回傳格式錯誤');
      }

      // 交給資料模型解析，不使用品質分數或口感欄位。
      final result = FruitResult.fromJson(
        Map<String, dynamic>.from(json['data']),
      );

      // 沒有偵測到水果時拒絕顯示分群。
      if (!result.yoloDetected) {
        throw Exception('未偵測到番石榴或小玉西瓜，請重新拍攝。');
      }

      // 驗證水果種類及群別範圍，避免顯示無效結果。
      if (result.fruitNameZh == '未辨識水果' ||
          result.group < 1 ||
          result.group > 3) {
        throw Exception('無法取得有效分群結果');
      }

      return result;
      // 將逾時轉為使用者可理解的錯誤提示。
    } on TimeoutException {
      throw Exception('伺服器回應逾時，請稍後再試。');
    } finally {
      // 無論成功或失敗皆關閉連線資源。
      client.close();
    }
  }
}