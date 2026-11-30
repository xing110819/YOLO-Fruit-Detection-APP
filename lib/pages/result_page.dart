import 'dart:io';

import 'package:flutter/material.dart';

import '../models/fruit_result.dart';
import '../services/api_service.dart';

class ResultPage extends StatelessWidget {
  final FruitResult result;

  const ResultPage({super.key, required this.result});

  // 顯示本機標註圖片
  Widget _buildImage() {
    final localPath = result.localImagePath;

    if (localPath != null && File(localPath).existsSync()) {
      return Image.file(
        File(localPath),
        fit: BoxFit.contain,
        errorBuilder: (_, error, stackTrace) {
          return _buildNetworkImage();
        },
      );
    }

    return _buildNetworkImage();
  }

  // 從後端取得圖片
  Widget _buildNetworkImage() {
    if (result.imageUrl.isEmpty) {
      return const Center(child: Text('沒有分析圖片'));
    }

    final url = Uri.parse('${ApiService.baseUrl}/')
        .resolve(result.imageUrl)
        .toString();

    return Image.network(
      url,
      fit: BoxFit.contain,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;

        return const Center(child: CircularProgressIndicator());
      },
      errorBuilder: (_, error, stackTrace) {
        return const Center(child: Text('無法取得分析圖片'));
      },
    );
  }

  // 點擊圖片後放大查看
  void _showFullImage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            title: const Text('YOLO 標註圖片'),
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          body: SafeArea(
            child: Center(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: _buildImage(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 水果種類及分群卡片
  Widget _buildResultCard() {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const Text(
                        '水果種類',
                        style: TextStyle(
                          color: Color(0xFF626C5D),
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        result.fruitNameZh,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(width: 1, height: 48, color: Colors.grey.shade300),

                Expanded(
                  child: Column(
                    children: [
                      const Text(
                        '分群結果',
                        style: TextStyle(
                          color: Color(0xFF626C5D),
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        result.groupText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const Divider(height: 24),

            Text(
              result.groupDescription,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Color(0xFF347B48),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 可點擊放大的圖片
  Widget _buildImagePanel(BuildContext context) {
    return GestureDetector(
      onTap: () => _showFullImage(context),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: _buildImage(),
        ),
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context, {required bool compact}) {
    return [
      // 辨識完成提示
      const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 30),

          SizedBox(width: 8),

          Text(
            '辨識完成',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),

      const SizedBox(height: 12),

      // 水果種類、群別及說明
      _buildResultCard(),

      const SizedBox(height: 12),

      // YOLO 圖片標題
      const Row(
        children: [
          Expanded(
            child: Text(
              'YOLO 影像分析結果',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),

          Icon(Icons.zoom_in, size: 18, color: Color(0xFF626C5D)),
        ],
      ),

      const SizedBox(height: 8),

      // 自動調整圖片高度
      if (compact)
        SizedBox(height: 220, child: _buildImagePanel(context))
      else
        Expanded(child: _buildImagePanel(context)),

      const SizedBox(height: 6),

      const Text(
        '點擊圖片可放大查看',
        textAlign: TextAlign.center,
        style: TextStyle(color: Color(0xFF626C5D), fontSize: 11),
      ),

      const SizedBox(height: 8),

      const Text(
        '本結果僅代表水果外觀特徵分群，'
        '不代表水果品質、甜度或口感。',
        textAlign: TextAlign.center,
        style: TextStyle(color: Color(0xFF626C5D), fontSize: 12),
      ),

      const SizedBox(height: 10),

      // 返回按鈕
      SizedBox(
        height: 46,
        child: FilledButton.icon(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(Icons.arrow_back),
          label: const Text('返回'),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('分析結果')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(14);

            final compact =
                constraints.maxHeight < 490 ||
                constraints.maxWidth < 300 ||
                textScale > 18;

            if (compact) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildContent(context, compact: true),
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _buildContent(context, compact: false),
              ),
            );
          },
        ),
      ),
    );
  }
}
