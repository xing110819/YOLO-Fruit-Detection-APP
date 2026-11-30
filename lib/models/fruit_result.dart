class FruitResult {
  final String fruitType;
  final String fruitNameZh;
  final int group;
  final bool yoloDetected;
  final String imageUrl;
  final String version;
  final String analyzedAt;
  final String? localImagePath;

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

  factory FruitResult.fromJson(Map<String, dynamic> json) {
    final type = json['fruit_type']?.toString() ?? 'unknown';

    String fruitName;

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
      group: int.tryParse(json['group']?.toString() ?? '') ?? 0,
      yoloDetected: json['yolo_detected'] == true,
      imageUrl: json['image_url']?.toString() ?? '',
      version: json['version']?.toString() ?? '',
      analyzedAt:
          json['analyzed_at']?.toString() ?? DateTime.now().toIso8601String(),
      localImagePath: json['local_image_path']?.toString(),
    );
  }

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

  String get groupText {
    if (!yoloDetected || group < 1 || group > 3) {
      return '無法分群';
    }

    return '第 $group 群';
  }

  // 新增：依水果種類及群別顯示外觀特徵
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
