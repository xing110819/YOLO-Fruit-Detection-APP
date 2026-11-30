import 'dart:io';

import 'package:flutter/material.dart';

import '../models/fruit_result.dart';
import '../services/history_service.dart';
import 'result_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<FruitResult> _history = [];

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  // 讀取歷史紀錄
  Future<void> _loadHistory() async {
    setState(() => _loading = true);

    try {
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

    if (confirmed != true || !mounted) return;

    try {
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
    final date = DateTime.tryParse(value);

    if (date == null) return value;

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
