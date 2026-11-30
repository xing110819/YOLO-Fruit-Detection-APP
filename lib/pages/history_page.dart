import 'dart:io';

import 'package:flutter/material.dart';

import '../models/fruit_result.dart';
import '../services/history_service.dart';
import 'result_page.dart';

// 歷史紀錄頁需要讀取與更新清單，因此使用 StatefulWidget。
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  // 存放目前從本機讀出的分析結果。
  List<FruitResult> _history = [];

  // 載入期間顯示等待圖示，並停用清除操作。
  bool _loading = true;

  @override
  // 第一次進入頁面時自動載入本機紀錄。
  void initState() {
    super.initState();
    _loadHistory();
  }

  // 讀取歷史紀錄
  Future<void> _loadHistory() async {
    setState(() => _loading = true);

    try {
      // 呼叫 HistoryService，不需向後端重新分析。
      final history = await HistoryService.getHistory();

      if (!mounted) return;

      setState(() {
        _history = history;
      });
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('歷史紀錄讀取失敗')));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // 清除歷史紀錄
  Future<void> _clearHistory() async {
    // 先顯示確認對話框，避免誤刪全部紀錄。
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('清除歷史紀錄'),
          content: const Text(
            '確定要刪除所有分析紀錄及圖片嗎？'
                '此操作無法復原。',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('確認清除', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    // 只有使用者確認且頁面仍存在才執行刪除。
    if (confirmed != true || !mounted) return;

    try {
      // 刪除本機 JSON 紀錄及圖片，再更新清單。
      await HistoryService.clearHistory();

      if (!mounted) return;

      await _loadHistory();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('清除紀錄失敗')));
    }
  }

  // 格式化分析時間
  String _formatTime(String value) {
    // 解析 ISO 時間，失敗則保留原始字串。
    final date = DateTime.tryParse(value);

    if (date == null) return value;

    // 轉為裝置本地時間，方便閱讀。
    final local = date.toLocal();

    String two(int n) => n.toString().padLeft(2, '0');

    return '${local.year}/'
        '${two(local.month)}/'
        '${two(local.day)} '
        '${two(local.hour)}:'
        '${two(local.minute)}';
  }

  // 歷史紀錄縮圖
  Widget _buildThumbnail(FruitResult result) {
    // 優先使用本機縮圖，不發送額外的網路請求。
    final path = result.localImagePath;

    if (path != null && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(path),
          width: 70,
          height: 70,
          fit: BoxFit.cover,
          errorBuilder: (_, error, stackTrace) {
            return const Icon(Icons.broken_image_outlined, size: 40);
          },
        ),
      );
    }

    return const SizedBox(
      width: 70,
      height: 70,
      child: Icon(Icons.image_outlined, size: 40, color: Colors.grey),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('歷史紀錄'),
        actions: [
          IconButton(
            tooltip: '清除歷史紀錄',
            icon: const Icon(Icons.delete_outline),
            onPressed: _loading || _history.isEmpty ? null : _clearHistory,
          ),
        ],
      ),
      // 依載入中、無紀錄、有紀錄三種狀態切換畫面。
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text('目前沒有歷史紀錄', style: TextStyle(fontSize: 18)),
          ],
        ),
      )
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('共 ${_history.length} 筆分析紀錄'),
          ),
          Expanded(
            // 按需建立清單項目，支援大量紀錄捲動查看。
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _history.length,
              itemBuilder: (context, index) {
                final result = _history[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: _buildThumbnail(result),
                    title: Text(
                      result.fruitNameZh,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      '${result.groupText}\n'
                          '${_formatTime(result.analyzedAt)}',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    // 點擊紀錄將原結果傳給 ResultPage，無需重新上傳。
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ResultPage(result: result),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              '歷史紀錄僅儲存於此裝置，'
                  '不會進行雲端同步。',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}