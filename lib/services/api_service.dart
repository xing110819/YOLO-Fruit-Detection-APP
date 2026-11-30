import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;

import '../models/fruit_result.dart';

class ApiService {
  static const String baseUrl = 'https://guava-backend-ekg3.onrender.com';

  static const String classifyUrl = '$baseUrl/api/v1/classify';

  // 檢查伺服器狀態
  static Future<bool> checkServer() async {
    try {
      final response = await http
          .get(Uri.parse(baseUrl))
          .timeout(const Duration(seconds: 120));

      if (response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      return data['status'] == 'online';
    } catch (_) {
      return false;
    }
  }

  // 上傳水果照片
  static Future<FruitResult> classifyImage(String imagePath) async {
    final client = http.Client();

    try {
      final request = http.MultipartRequest('POST', Uri.parse(classifyUrl));

      request.files.add(await http.MultipartFile.fromPath('file', imagePath));

      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 180));

      if (response.statusCode != 200) {
        throw Exception('伺服器分析失敗：${response.statusCode}');
      }

      final json = jsonDecode(utf8.decode(response.bodyBytes));

      if (json is! Map || json['status'] != 'success' || json['data'] is! Map) {
        throw Exception('後端回傳格式錯誤');
      }

      final result = FruitResult.fromJson(
        Map<String, dynamic>.from(json['data']),
      );

      if (!result.yoloDetected) {
        throw Exception('未偵測到番石榴或小玉西瓜，請重新拍攝。');
      }

      if (result.fruitNameZh == '未辨識水果' ||
          result.group < 1 ||
          result.group > 3) {
        throw Exception('無法取得有效分群結果');
      }

      return result;
    } on TimeoutException {
      throw Exception('伺服器回應逾時，請稍後再試。');
    } finally {
      client.close();
    }
  }
}
