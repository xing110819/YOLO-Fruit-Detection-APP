// 資料模型：將後端回傳與本機歷史紀錄統一成同一種物件。
class FruitResult {
  // 後端水果種類代碼，例如 guava 或 watermelon。
  final String fruitType;
  // 由種類代碼轉換的中文顯示名稱。
  final String fruitNameZh;
  // 後端回傳的群別，前端不自行計算 K-means。
  final int group;
  // YOLO 是否成功偵測到水果。
  final bool yoloDetected;
  // 後端標註圖片的網址或相對路徑。
  final String imageUrl;
  // 後端版本資訊，方便追蹤與除錯。
  final String version;
  // 分析時間字串。
  final String analyzedAt;
  // 可空值：圖片成功下載後才有本機路徑。
  final String? localImagePath;

  // 建構不可變的結果物件，required 欄位必須傳入。
  const FruitResult({
    required this.fruitType,
    required this.fruitNameZh,
    required this.group,
    required this.yoloDetected,
    required this.imageUrl,
    required this.version,
    required this.analyzedAt,
    this.localImagePath,
  });

  // 將 JSON Map 轉為 Dart 物件；API 與歷史紀錄共用此解析方式。
  factory FruitResult.fromJson(Map<String, dynamic> json) {
    final type = json['fruit_type']?.toString() ?? 'unknown';

    String fruitName;

    // 依後端種類代碼映射中文名稱，不代表手機執行了辨識模型。
    if (type.toLowerCase().contains('guava')) {
      fruitName = '番石榴';
    } else if (type.toLowerCase().contains('watermelon')) {
      fruitName = '小玉西瓜';
    } else {
      fruitName = '未辨識水果';
    }

    return FruitResult(
      fruitType: type,
      fruitNameZh: fruitName,
      // 群別轉換失敗時以 0 表示無效資料。
      group: int.tryParse(json['group']?.toString() ?? '') ?? 0,
      yoloDetected: json['yolo_detected'] == true,
      imageUrl: json['image_url']?.toString() ?? '',
      version: json['version']?.toString() ?? '',
      // 未提供時間時，使用手機當下的系統時間。
      analyzedAt:
      json['analyzed_at']?.toString() ?? DateTime.now().toIso8601String(),
      localImagePath: json['local_image_path']?.toString(),
    );
  }

  // 將物件轉回 Map，供歷史紀錄序列化為 JSON。
  Map<String, dynamic> toJson() {
    return {
      'fruit_type': fruitType,
      'fruit_name_zh': fruitNameZh,
      'group': group,
      'yolo_detected': yoloDetected,
      'image_url': imageUrl,
      'version': version,
      'analyzed_at': analyzedAt,
      'local_image_path': localImagePath,
    };
  }

  // 只接受成功偵測且介於 1 至 3 的群別。
  String get groupText {
    if (!yoloDetected || group < 1 || group > 3) {
      return '無法分群';
    }

    return '第 $group 群';
  }

  // 新增：依水果種類及群別顯示外觀特徵
  // 依水果種類與群號查表顯示外觀描述；不是品質排名，也不是重新量測。
  // 此對照由前端寫死，若後端群號定義改變須同步確認。
  String get groupDescription {
    if (!yoloDetected) {
      return '未偵測到水果';
    }

    if (fruitType.toLowerCase().contains('guava')) {
      switch (group) {
        case 1:
          return '表皮紋理較明顯';
        case 2:
          return '表皮紋理中等';
        case 3:
          return '表皮紋理較平滑';
      }
    }

    if (fruitType.toLowerCase().contains('watermelon')) {
      switch (group) {
        case 1:
          return '表皮條紋較粗';
        case 2:
          return '表皮條紋粗細中等';
        case 3:
          return '表皮條紋較細';
      }
    }

    return '無法取得群別說明';
  }

  // 建立保留原分析結果的新物件，只替換本機圖片路徑。
  FruitResult withLocalImage(String path) {
    return FruitResult(
      fruitType: fruitType,
      fruitNameZh: fruitNameZh,
      group: group,
      yoloDetected: yoloDetected,
      imageUrl: imageUrl,
      version: version,
      analyzedAt: analyzedAt,
      localImagePath: path,
    );
  }
}