import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../services/history_service.dart';
import 'result_page.dart';
import 'history_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ImagePicker _picker = ImagePicker();

  File? _selectedImage;

  bool _isAnalyzing = false;
  bool _isChecking = false;
  bool _isPicking = false;
  bool? _serverOnline;

  Timer? _timer;
  int _elapsedSeconds = 0;

  bool get _busy => _isAnalyzing || _isChecking || _isPicking;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // 顯示提示訊息
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // 檢查伺服器
  Future<void> _checkServer() async {
    setState(() => _isChecking = true);

    final online = await ApiService.checkServer();

    if (!mounted) return;

    setState(() {
      _serverOnline = online;
      _isChecking = false;
    });

    _showMessage(online ? '伺服器連線成功' : '伺服器目前無法連線');
  }

  // 拍照或選取照片
  Future<void> _pickImage(ImageSource source) async {
    setState(() => _isPicking = true);

    try {
      final XFile? image = await _picker.pickImage(source: source);

      if (image == null || !mounted) return;

      setState(() {
        _selectedImage = File(image.path);
      });
    } catch (e) {
      _showMessage('無法取得圖片：$e');
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  // 啟動分析計時器
  void _startTimer() {
    _timer?.cancel();
    _elapsedSeconds = 0;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _elapsedSeconds++;
        });
      }
    });
  }

  // 開始分析
  Future<void> _analyzeImage() async {
    if (_selectedImage == null) {
      _showMessage('請先選擇水果照片');
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _elapsedSeconds = 0;
    });

    _startTimer();

    try {
      final result = await ApiService.classifyImage(_selectedImage!.path);

      var savedResult = result;

      try {
        savedResult = await HistoryService.saveResult(result);
      } catch (_) {
        _showMessage('分析成功，但歷史紀錄儲存失敗');
      }

      _timer?.cancel();

      if (!mounted) return;

      setState(() {
        _isAnalyzing = false;
      });

      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ResultPage(result: savedResult)),
      );
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      _timer?.cancel();

      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  String get _serverText {
    if (_isChecking) {
      return '正在檢查伺服器...';
    }

    if (_serverOnline == true) {
      return '伺服器連線正常';
    }

    if (_serverOnline == false) {
      return '伺服器無法連線';
    }

    return '尚未檢查伺服器';
  }

  Color get _serverColor {
    if (_serverOnline == true) {
      return Colors.green;
    }

    if (_serverOnline == false) {
      return Colors.red;
    }

    return Colors.grey;
  }

  // 拍攝注意事項彈出視窗
  void _showGuide() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('拍攝注意事項'),
          content: const SingleChildScrollView(
            child: Text(
              '1. 保持充足且均勻的光線\n\n'
              '2. 確保水果照片清晰\n\n'
              '3. 每次拍攝一顆水果\n\n'
              '4. 小玉西瓜建議拍攝側面\n\n'
              '5. 盡量避免反光及陰影\n\n'
              '本系統僅提供水果外觀分群，'
              '不代表甜度、口感或內部品質。',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('了解'),
            ),
          ],
        );
      },
    );
  }

  // 圖片預覽
  Widget _buildPreview() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: _selectedImage == null
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 52,
                    color: Colors.green,
                  ),
                  SizedBox(height: 8),
                  Text('請拍攝或選取水果照片'),
                ],
              ),
            )
          : ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.file(
                _selectedImage!,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stackTrace) {
                  return const Center(child: Text('無法顯示圖片'));
                },
              ),
            ),
    );
  }

  // 首頁操作介面
  List<Widget> _buildContent({required bool compact}) {
    return [
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              Icon(Icons.circle, color: _serverColor, size: 12),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_serverText, style: const TextStyle(fontSize: 14)),
              ),
              TextButton(
                onPressed: _busy ? null : _checkServer,
                child: const Text('檢查'),
              ),
            ],
          ),
        ),
      ),

      const SizedBox(height: 12),

      const Text(
        '水果外觀辨識',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),

      const Text(
        '支援番石榴與小玉西瓜',
        style: TextStyle(fontSize: 13, color: Color(0xFF626C5D)),
      ),

      const SizedBox(height: 10),

      if (compact)
        SizedBox(height: 170, child: _buildPreview())
      else
        Expanded(child: _buildPreview()),

      const SizedBox(height: 10),

      // 相機及相簿按鈕
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _busy ? null : () => _pickImage(ImageSource.camera),
              icon: const Icon(Icons.camera_alt),
              label: const Text('拍照'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _busy ? null : () => _pickImage(ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: const Text('相簿'),
            ),
          ),
        ],
      ),

      const SizedBox(height: 8),

      // 開始分析按鈕
      SizedBox(
        height: 48,
        child: FilledButton.icon(
          onPressed: _busy || _selectedImage == null ? null : _analyzeImage,
          icon: _isAnalyzing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.analytics_outlined),
          label: Text(_isAnalyzing ? '正在分析中... ${_elapsedSeconds} 秒' : '開始分析'),
        ),
      ),

      if (_isAnalyzing) ...[
        const SizedBox(height: 6),
        const LinearProgressIndicator(),
      ],

      const SizedBox(height: 6),

      // 拍攝注意事項按鈕
      TextButton.icon(
        onPressed: _busy ? null : _showGuide,
        icon: const Icon(Icons.info_outline, size: 18),
        label: const Text('拍攝注意事項'),
      ),

      const Text(
        'YOLO-Fruit-Detection-APP V3.0',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, color: Color(0xFF626C5D)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'YOLO-Fruit-Detection-APP',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: '歷史紀錄',
            icon: const Icon(Icons.history),
            onPressed: _busy
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HistoryPage()),
                    );
                  },
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(14);

            final compact =
                constraints.maxHeight < 500 ||
                constraints.maxWidth < 300 ||
                textScale > 18;

            if (compact) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildContent(compact: true),
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _buildContent(compact: false),
              ),
            );
          },
        ),
      ),
    );
  }
}
