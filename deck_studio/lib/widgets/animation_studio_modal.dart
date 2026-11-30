import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../models/deck_model.dart';
import '../utils/animation_studio_service.dart';

/// Rive / Lottie / After Effects style Motion & Prototyping Studio.
/// Animates icons, custom vector paths (with stroke-draw), local/project images, and text
/// with keyframe timeline editing, easing curves, and Flutter / React / Lottie JSON export.
class AnimationStudioModal extends StatefulWidget {
  final String? projectRoot;
  final ValueChanged<DeckElement>? onInsertToCanvas;

  const AnimationStudioModal({
    super.key,
    this.projectRoot,
    this.onInsertToCanvas,
  });

  @override
  State<AnimationStudioModal> createState() => _AnimationStudioModalState();
}

class _AnimationStudioModalState extends State<AnimationStudioModal> with SingleTickerProviderStateMixin {
  final GlobalKey _stageCaptureKey = GlobalKey();
  late AnimationController _controller;
  late MotionProject _project;
  late List<File> _projectImages;
  String? _selectedLayerId;
  bool _isPlaying = true;
  bool _isExportingGif = false;
  bool _isGeneratingAi = false;
  final TextEditingController _aiMotionCtrl = TextEditingController();

  static const List<int> _palette = [
    0xFF0C8CE9,
    0xFF10B981,
    0xFFF43F5E,
    0xFF9747FF,
    0xFFF59E0B,
    0xFF38BDF8,
    0xFFFFFFFF,
    0xFFFDE047,
  ];

  MotionLayer? get _selectedLayer {
    if (_selectedLayerId == null) return null;
    for (final l in _project.layers) {
      if (l.id == _selectedLayerId) return l;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _project = AnimationStudioService.createPreset('checkmark_draw');
    _selectedLayerId = _project.layers.isNotEmpty ? _project.layers.first.id : null;
    _projectImages = AnimationStudioService.scanProjectImages(widget.projectRoot);

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _project.durationMs),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    _startPlayback();
  }

  @override
  void dispose() {
    _aiMotionCtrl.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _startPlayback() {
    _controller.duration = Duration(milliseconds: _project.durationMs);
    if (_project.loop) {
      _controller.repeat(reverse: _project.autoReverse);
    } else {
      _controller.forward(from: _controller.value >= 0.99 ? 0.0 : _controller.value);
    }
    setState(() => _isPlaying = true);
  }

  void _togglePlayPause() {
    if (_isPlaying) {
      _controller.stop();
      setState(() => _isPlaying = false);
    } else {
      _startPlayback();
    }
  }

  void _loadPreset(String presetId) {
    setState(() {
      _project = AnimationStudioService.createPreset(presetId);
      _selectedLayerId = _project.layers.isNotEmpty ? _project.layers.first.id : null;
    });
    _controller.value = 0.0;
    _startPlayback();
  }

  MotionKeyframe _getOrCreateKeyframeAtCurrentTime(MotionLayer layer) {
    final t = _controller.value;
    for (final kf in layer.keyframes) {
      if ((kf.time - t).abs() < 0.04) return kf;
    }
    final eval = AnimationStudioService.evaluateLayerAt(layer, t);
    final newKf = MotionKeyframe(
      time: double.parse(t.toStringAsFixed(2)),
      x: eval.x,
      y: eval.y,
      scale: eval.scale,
      rotation: eval.rotation,
      opacity: eval.opacity,
      strokeProgress: eval.strokeProgress,
      colorValue: eval.color.toARGB32(),
    );
    layer.keyframes.add(newKf);
    layer.keyframes.sort((a, b) => a.time.compareTo(b.time));
    return newKf;
  }

  void _addLayer(MotionLayerType type, {String? imagePath}) {
    final idx = _project.layers.length + 1;
    final name = switch (type) {
      MotionLayerType.icon => '아이콘 레이어 $idx',
      MotionLayerType.vectorShape => '벡터 도형 $idx',
      MotionLayerType.image => imagePath != null ? imagePath.replaceAll(r'\', '/').split('/').last : '이미지 $idx',
      MotionLayerType.text => '텍스트 모션 $idx',
    };
    final layer = MotionLayer(
      id: 'layer_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      type: type,
      iconCodePoint: Icons.rocket_launch_rounded.codePoint,
      vectorShape: 'star',
      imagePath: imagePath,
      text: 'Animate!',
      size: type == MotionLayerType.text ? 22 : 96,
      keyframes: [
        MotionKeyframe(time: 0.0, scale: 0.4, opacity: 0.0, colorValue: _palette[idx % _palette.length]),
        MotionKeyframe(time: 0.5, scale: 1.15, opacity: 1.0, colorValue: _palette[idx % _palette.length], easing: MotionEasing.easeOutBack),
        MotionKeyframe(time: 1.0, scale: 1.0, opacity: 1.0, colorValue: _palette[idx % _palette.length]),
      ],
    );
    setState(() {
      _project.layers.add(layer);
      _selectedLayerId = layer.id;
    });
  }

  Future<void> _pickLocalImageLayer() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: '애니메이션할 이미지 (.png / .jpg) 선택',
      type: FileType.image,
    );
    if (picked.isEmpty || picked.first.path == null || !mounted) return;
    _addLayer(MotionLayerType.image, imagePath: picked.first.path!);
  }

  void _showCodeExportDialog(String title, String code) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 680,
          height: 440,
          child: SingleChildScrollView(
            child: SelectableText(code, style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 11, fontFamily: 'monospace')),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('코드를 클립보드에 복사했습니다!')));
            },
            child: const Text('복사'),
          ),
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기')),
        ],
      ),
    );
  }

  Future<void> _runAiMotionGenerate(String prompt) async {
    if (prompt.trim().isEmpty || _isGeneratingAi) return;
    setState(() => _isGeneratingAi = true);
    String? activeImg;
    for (final l in _project.layers) {
      if (l.type == MotionLayerType.image && l.imagePath != null) {
        activeImg = l.imagePath;
        break;
      }
    }
    final generated = await AnimationStudioService.generateMotionWithAi(
      prompt: prompt,
      activeImagePath: activeImg,
    );
    if (!mounted) return;
    setState(() {
      _project = generated;
      _selectedLayerId = generated.layers.isNotEmpty ? generated.layers.first.id : null;
      _isGeneratingAi = false;
    });
    _controller.value = 0.0;
    _startPlayback();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✨ AI가 "${prompt.trim()}" 모션(${generated.layers.length}개 레이어)을 생성했습니다!'),
        backgroundColor: const Color(0xFF9747FF),
      ),
    );
  }

  /// Export real animated GIF89a (.gif) + PNG Frame Sequence (frame_00..frame_19.png)
  Future<void> _exportAnimatedGifAndSequence() async {
    if (_isExportingGif) return;
    final wasPlaying = _isPlaying;
    _controller.stop();
    setState(() {
      _isPlaying = false;
      _isExportingGif = true;
    });

    try {
      const frameCount = 20;
      final baseDir = widget.projectRoot != null && Directory(widget.projectRoot!).existsSync()
          ? Directory('${widget.projectRoot}/motion_exports')
          : Directory('${Directory.systemTemp.path}/deckstudio_motion');
      final safe = _project.name.replaceAll(RegExp(r'[^a-zA-Z0-9_가-힣]'), '_');
      final outDir = Directory('${baseDir.path}/${safe}_gif_${DateTime.now().millisecondsSinceEpoch}');
      final seqDir = Directory('${outDir.path}/png_sequence');
      seqDir.createSync(recursive: true);

      final rgbaFrames = <Uint8List>[];
      int imgW = 0;
      int imgH = 0;

      for (int i = 0; i < frameCount; i++) {
        _controller.value = i / (frameCount - 1);
        setState(() {});
        await Future.delayed(const Duration(milliseconds: 24));

        final boundary = _stageCaptureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary == null) continue;
        final image = await boundary.toImage(pixelRatio: 0.5);
        imgW = image.width;
        imgH = image.height;
        final rgbaData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        final pngData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (rgbaData != null) {
          rgbaFrames.add(rgbaData.buffer.asUint8List());
        }
        if (pngData != null) {
          final frameNum = i.toString().padLeft(2, '0');
          await File('${seqDir.path}/frame_$frameNum.png').writeAsBytes(pngData.buffer.asUint8List());
        }
      }

      if (rgbaFrames.isNotEmpty && imgW > 0 && imgH > 0) {
        final delayCs = ((_project.durationMs / frameCount) / 10).round().clamp(3, 30);
        final gifBytes = AnimationStudioService.encodeAnimatedGif(
          rgbaFrames: rgbaFrames,
          width: imgW,
          height: imgH,
          delayCs: delayCs,
        );
        final gifPath = '${outDir.path}/$safe.gif';
        await File(gifPath).writeAsBytes(gifBytes);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ 움직이는 GIF + PNG 시퀀스(${rgbaFrames.length}프레임) 저장 완료!\n$gifPath'),
              backgroundColor: const Color(0xFF10B981),
              duration: const Duration(seconds: 6),
              action: Platform.isWindows
                  ? SnackBarAction(
                      label: '폴더 열기',
                      textColor: Colors.white,
                      onPressed: () => Process.run('explorer', [outDir.path.replaceAll('/', r'\')]),
                    )
                  : null,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('GIF 내보내기 오류: $e'), backgroundColor: Colors.redAccent));
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingGif = false);
        if (wasPlaying) _startPlayback();
      }
    }
  }

  Future<void> _exportLottieJsonFile() async {
    final jsonStr = AnimationStudioService.generateLottieJson(_project);
    final base = widget.projectRoot != null && Directory(widget.projectRoot!).existsSync()
        ? Directory('${widget.projectRoot}/motion_exports')
        : Directory('${Directory.systemTemp.path}/deckstudio_motion');
    if (!base.existsSync()) base.createSync(recursive: true);
    final safe = _project.name.replaceAll(RegExp(r'[^a-zA-Z0-9_가-힣]'), '_');
    final filePath = '${base.path}/${safe}_lottie.json';
    await File(filePath).writeAsString(jsonStr);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Lottie JSON 애니메이션 저장 완료!\n$filePath'),
        backgroundColor: const Color(0xFF10B981),
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Future<void> _insertSnapshotToCanvas() async {
    try {
      final boundary = _stageCaptureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;

      final dir = widget.projectRoot != null && Directory(widget.projectRoot!).existsSync()
          ? Directory('${widget.projectRoot}/motion_exports')
          : Directory('${Directory.systemTemp.path}/deckstudio_motion');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final path = '${dir.path}/motion_frame_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(path).writeAsBytes(bytes.buffer.asUint8List());

      if (widget.onInsertToCanvas != null) {
        widget.onInsertToCanvas!(DeckElement(
          id: 'motion_${DateTime.now().millisecondsSinceEpoch}',
          type: ElementType.mockupPlaceholder,
          name: '모션 프로토타입 (${_project.name})',
          x: 340,
          y: 180,
          width: 480,
          height: 480,
          boxStyle: DeckBoxStyle(backgroundColor: Color(_project.bgColor), borderRadius: 16),
          props: {'title': _project.name, 'imagePath': path, 'isCapturedScreen': true},
        ));
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('캡처 오류: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sel = _selectedLayer;
    final t = _controller.value;

    return Dialog(
      backgroundColor: const Color(0xFF1E1E1E),
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF3E3E3E)),
      ),
      child: SizedBox(
        width: 1340,
        height: 830,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Row(
                children: [
                  // Left Sidebar: Layers & Project Images
                  Container(
                    width: 248,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2C2C2C),
                      border: Border(right: BorderSide(color: Color(0xFF3E3E3E))),
                    ),
                    child: _buildLayersPanel(),
                  ),

                  // Center: Live Preview Stage + Bottom Timeline
                  Expanded(
                    child: Column(
                      children: [
                        // Live 60fps Stage
                        Expanded(
                          child: Container(
                            color: const Color(0xFF16161A),
                            alignment: Alignment.center,
                            child: RepaintBoundary(
                              key: _stageCaptureKey,
                              child: Container(
                                width: 380,
                                height: 380,
                                decoration: BoxDecoration(
                                  color: Color(_project.bgColor),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: const Color(0xFF3E3E3E)),
                                  boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30)],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(19),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: _project.layers
                                        .where((l) => l.isVisible)
                                        .map((layer) => _buildAnimatedLayerWidget(layer, t))
                                        .toList(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Bottom Multi-Track Keyframe Timeline
                        _buildTimelineDock(t),
                      ],
                    ),
                  ),

                  // Right Sidebar: Keyframe Property Inspector
                  Container(
                    width: 288,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2C2C2C),
                      border: Border(left: BorderSide(color: Color(0xFF3E3E3E))),
                    ),
                    child: sel == null
                        ? const Center(
                            child: Text(
                              '레이어를 선택하면 키프레임의\n위치·크기·회전·벡터 드로우·이징을 편집합니다.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF8C8C8C), fontSize: 11.5, height: 1.5),
                            ),
                          )
                        : _buildKeyframeInspector(sel, t),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Color(0xFF2C2C2C),
        border: Border(bottom: BorderSide(color: Color(0xFF3E3E3E))),
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF43F5E).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.animation_rounded, size: 15, color: Color(0xFFFB7185)),
                        SizedBox(width: 6),
                        Text('Motion Studio', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _presetBtn('checkmark_draw', '체크 드로우'),
                  _presetBtn('heart_pop', '하트 바운스'),
                  _presetBtn('spinner', '로딩 스피너'),
                  _presetBtn('bell_shake', '알림 스윙'),
                  _presetBtn('blank', '빈 타임라인'),
                  const SizedBox(width: 10),
                  _headerAction(Icons.image_outlined, '이미지 불러오기', _pickLocalImageLayer),
                  const SizedBox(width: 4),
                  _headerAction(
                    Icons.flutter_dash,
                    'Flutter 코드',
                    () => _showCodeExportDialog('Flutter AnimationController 코드 (.dart)', AnimationStudioService.generateFlutterAnimationCode(_project)),
                  ),
                  const SizedBox(width: 4),
                  _headerAction(
                    Icons.code_rounded,
                    'React/CSS',
                    () => _showCodeExportDialog('React / CSS @keyframes 코드 (.tsx)', AnimationStudioService.generateReactCssCode(_project)),
                  ),
                  const SizedBox(width: 4),
                  _headerAction(Icons.file_download_outlined, 'Lottie JSON', _exportLottieJsonFile),
                  const SizedBox(width: 4),
                  _headerAction(
                    _isExportingGif ? Icons.hourglass_top : Icons.gif_box_outlined,
                    _isExportingGif ? 'GIF 생성 중...' : 'GIF / PNG 시퀀스',
                    _exportAnimatedGifAndSequence,
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add_to_photos_rounded, size: 14),
                    label: const Text('슬라이드 삽입', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0C8CE9),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    ),
                    onPressed: _insertSnapshotToCanvas,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: Color(0xFFB3B3B3)),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _presetBtn(String id, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => _loadPreset(id),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(6)),
          child: Text(label, style: const TextStyle(color: Color(0xFFE5E5E5), fontSize: 10.5)),
        ),
      ),
    );
  }

  Widget _headerAction(IconData icon, String label, VoidCallback onTap) {
    return OutlinedButton.icon(
      icon: Icon(icon, size: 13.5, color: const Color(0xFFD4D4D4)),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFF444444)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      ),
      onPressed: onTap,
    );
  }

  Widget _buildLayersPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // AI Motion Generator Box
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome, size: 13, color: Color(0xFFC084FC)),
                  SizedBox(width: 5),
                  Text('AI 모션 자동 생성', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _aiMotionCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                      decoration: InputDecoration(
                        hintText: '예: 아이콘 통통 튀기...',
                        hintStyle: const TextStyle(color: Color(0xFF7A7A7A), fontSize: 10.5),
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFF383838),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
                      ),
                      onSubmitted: _runAiMotionGenerate,
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => _runAiMotionGenerate(_aiMotionCtrl.text),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: const Color(0xFF9747FF), borderRadius: BorderRadius.circular(6)),
                      child: Icon(_isGeneratingAi ? Icons.hourglass_top : Icons.send_rounded, size: 13, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: ['아이콘 바운스', '로켓 발사', '하트 좋아요'].map((p) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      _aiMotionCtrl.text = p;
                      _runAiMotionGenerate(p);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(10)),
                      child: Text(p, style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 9.5)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFF3E3E3E)),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              _addChip(Icons.star_outline, '아이콘', () => _addLayer(MotionLayerType.icon)),
              _addChip(Icons.category_outlined, '벡터', () => _addLayer(MotionLayerType.vectorShape)),
              _addChip(Icons.image_outlined, '이미지', _pickLocalImageLayer),
              _addChip(Icons.title_rounded, '텍스트', () => _addLayer(MotionLayerType.text)),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFF3E3E3E)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 6),
            children: [
              ..._project.layers.map((l) {
                final sel = l.id == _selectedLayerId;
                return InkWell(
                  onTap: () => setState(() => _selectedLayerId = l.id),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                    decoration: BoxDecoration(
                      color: sel ? const Color(0xFF0C8CE9).withValues(alpha: 0.25) : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          l.type == MotionLayerType.icon
                              ? Icons.star_rounded
                              : (l.type == MotionLayerType.image
                                  ? Icons.image_rounded
                                  : (l.type == MotionLayerType.text ? Icons.title : Icons.polyline)),
                          size: 14,
                          color: sel ? const Color(0xFF38BDF8) : const Color(0xFF999999),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            l.name,
                            style: TextStyle(color: l.isVisible ? Colors.white : const Color(0xFF666666), fontSize: 11.5),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        InkWell(
                          onTap: () => setState(() => l.isVisible = !l.isVisible),
                          child: Icon(l.isVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 13, color: const Color(0xFF8C8C8C)),
                        ),
                        const SizedBox(width: 5),
                        InkWell(
                          onTap: () {
                            setState(() {
                              _project.layers.removeWhere((x) => x.id == l.id);
                              if (_selectedLayerId == l.id) _selectedLayerId = null;
                            });
                          },
                          child: const Icon(Icons.delete_outline, size: 13, color: Color(0xFFF87171)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (_projectImages.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 12, 12, 6),
                  child: Text('프로젝트 에셋 이미지 (클릭하여 추가)', style: TextStyle(color: Color(0xFF999999), fontSize: 10.5, fontWeight: FontWeight.w600)),
                ),
                ..._projectImages.map((f) {
                  final name = f.path.replaceAll(r'\', '/').split('/').last;
                  return InkWell(
                    onTap: () => _addLayer(MotionLayerType.image, imagePath: f.path),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(color: const Color(0xFF363636), borderRadius: BorderRadius.circular(6)),
                      child: Row(
                        children: [
                          const Icon(Icons.add_photo_alternate_outlined, size: 13, color: Color(0xFF34D399)),
                          const SizedBox(width: 6),
                          Expanded(child: Text(name, style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 10.5), overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _addChip(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(6)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: const Color(0xFF38BDF8)),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 10.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedLayerWidget(MotionLayer layer, double t) {
    final s = AnimationStudioService.evaluateLayerAt(layer, t);
    Widget child;

    switch (layer.type) {
      case MotionLayerType.icon:
        final iconData = AnimationStudioService.curatedIcons
            .firstWhere(
              (item) => item.icon.codePoint == layer.iconCodePoint,
              orElse: () => AnimationStudioService.curatedIcons.first,
            )
            .icon;
        child = Icon(iconData, size: layer.size, color: s.color);
        break;
      case MotionLayerType.image:
        if (layer.imagePath != null && File(layer.imagePath!).existsSync()) {
          child = ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(File(layer.imagePath!), width: layer.size, height: layer.size, fit: BoxFit.contain),
          );
        } else {
          child = Icon(Icons.broken_image_outlined, size: layer.size, color: s.color);
        }
        break;
      case MotionLayerType.text:
        child = Text(
          layer.text,
          style: TextStyle(color: s.color, fontSize: layer.size, fontWeight: FontWeight.w800),
        );
        break;
      case MotionLayerType.vectorShape:
        child = SizedBox(
          width: layer.size,
          height: layer.size,
          child: CustomPaint(
            painter: _VectorMotionPainter(
              shape: layer.vectorShape,
              color: s.color,
              strokeProgress: s.strokeProgress,
            ),
          ),
        );
        break;
    }

    return Opacity(
      opacity: s.opacity,
      child: Transform.translate(
        offset: Offset(s.x, s.y),
        child: Transform.rotate(
          angle: s.rotation * math.pi / 180.0,
          child: Transform.scale(scale: s.scale, child: child),
        ),
      ),
    );
  }

  Widget _buildTimelineDock(double t) {
    final curSec = (t * _project.durationMs / 1000.0).toStringAsFixed(2);
    final totalSec = (_project.durationMs / 1000.0).toStringAsFixed(2);
    return Container(
      height: 195,
      decoration: const BoxDecoration(
        color: Color(0xFF242428),
        border: Border(top: BorderSide(color: Color(0xFF3E3E3E))),
      ),
      child: Column(
        children: [
          // Transport Controls + Playhead Scrubber
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              color: Color(0xFF2C2C2C),
              border: Border(bottom: BorderSide(color: Color(0xFF3E3E3E))),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 19, color: const Color(0xFF38BDF8)),
                  onPressed: _togglePlayPause,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                ),
                IconButton(
                  icon: const Icon(Icons.replay_rounded, size: 16, color: Color(0xFFB3B3B3)),
                  onPressed: () {
                    _controller.value = 0.0;
                    _startPlayback();
                  },
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                ),
                const SizedBox(width: 6),
                Text('${curSec}s / ${totalSec}s', style: const TextStyle(color: Color(0xFFE5E5E5), fontSize: 11, fontFamily: 'monospace')),
                const SizedBox(width: 10),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    ),
                    child: Slider(
                      value: t.clamp(0.0, 1.0),
                      activeColor: const Color(0xFF0C8CE9),
                      inactiveColor: const Color(0xFF424242),
                      onChanged: (v) {
                        _controller.stop();
                        setState(() {
                          _isPlaying = false;
                          _controller.value = v;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() => _project.loop = !_project.loop);
                    if (_isPlaying) _startPlayback();
                  },
                  child: Icon(Icons.repeat_rounded, size: 16, color: _project.loop ? const Color(0xFF0C8CE9) : const Color(0xFF666666)),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() => _project.autoReverse = !_project.autoReverse);
                    if (_isPlaying) _startPlayback();
                  },
                  child: Icon(Icons.sync_alt_rounded, size: 16, color: _project.autoReverse ? const Color(0xFF10B981) : const Color(0xFF666666)),
                ),
              ],
            ),
          ),

          // Multi-Track Keyframe Diamond Lanes
          Expanded(
            child: ListView.builder(
              itemCount: _project.layers.length,
              itemBuilder: (_, idx) {
                final layer = _project.layers[idx];
                final isSel = layer.id == _selectedLayerId;
                return Container(
                  height: 34,
                  decoration: BoxDecoration(
                    color: isSel ? const Color(0xFF0C8CE9).withValues(alpha: 0.12) : Colors.transparent,
                    border: const Border(bottom: BorderSide(color: Color(0xFF333338))),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _selectedLayerId = layer.id),
                        child: Container(
                          width: 140,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.centerLeft,
                          decoration: const BoxDecoration(border: Border(right: BorderSide(color: Color(0xFF38383E)))),
                          child: Text(layer.name, style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 10.5), overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (ctx, c) => Stack(
                            alignment: Alignment.centerLeft,
                            children: [
                              // Playhead vertical line
                              Positioned(
                                left: (t * (c.maxWidth - 16) + 8).clamp(0.0, c.maxWidth - 2),
                                top: 0,
                                bottom: 0,
                                child: Container(width: 1.5, color: const Color(0xFF0C8CE9)),
                              ),
                              // Keyframe diamonds (◆)
                              ...layer.keyframes.map((kf) {
                                final px = (kf.time * (c.maxWidth - 16)).clamp(0.0, c.maxWidth - 14);
                                return Positioned(
                                  left: px,
                                  child: GestureDetector(
                                    onTap: () {
                                      _controller.stop();
                                      setState(() {
                                        _isPlaying = false;
                                        _selectedLayerId = layer.id;
                                        _controller.value = kf.time;
                                      });
                                    },
                                    child: Transform.rotate(
                                      angle: math.pi / 4,
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: (kf.time - t).abs() < 0.04 ? const Color(0xFFF59E0B) : const Color(0xFF38BDF8),
                                          border: Border.all(color: Colors.white, width: 1),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyframeInspector(MotionLayer layer, double t) {
    final eval = AnimationStudioService.evaluateLayerAt(layer, t);
    final hasKfHere = layer.keyframes.any((k) => (k.time - t).abs() < 0.04);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('키프레임 속성', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ElevatedButton.icon(
              icon: const Icon(Icons.diamond_outlined, size: 12),
              label: Text(hasKfHere ? '키프레임 편집 중' : '키프레임 추가', style: const TextStyle(fontSize: 10)),
              style: ElevatedButton.styleFrom(
                backgroundColor: hasKfHere ? const Color(0xFFF59E0B) : const Color(0xFF0C8CE9),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              onPressed: () {
                setState(() => _getOrCreateKeyframeAtCurrentTime(layer));
              },
            ),
          ],
        ),
        const SizedBox(height: 10),

        _sliderRow('X', eval.x, -160, 160, (v) => setState(() => _getOrCreateKeyframeAtCurrentTime(layer).x = v)),
        _sliderRow('Y', eval.y, -160, 160, (v) => setState(() => _getOrCreateKeyframeAtCurrentTime(layer).y = v)),
        _sliderRow('크기', eval.scale, 0.1, 2.5, (v) => setState(() => _getOrCreateKeyframeAtCurrentTime(layer).scale = v)),
        _sliderRow('회전°', eval.rotation, -360, 360, (v) => setState(() => _getOrCreateKeyframeAtCurrentTime(layer).rotation = v)),
        _sliderRow('투명도', eval.opacity, 0.0, 1.0, (v) => setState(() => _getOrCreateKeyframeAtCurrentTime(layer).opacity = v)),
        if (layer.type == MotionLayerType.vectorShape)
          _sliderRow('드로우', eval.strokeProgress, 0.0, 1.0, (v) => setState(() => _getOrCreateKeyframeAtCurrentTime(layer).strokeProgress = v)),

        const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1, color: Color(0xFF3E3E3E))),
        const Text('이징 곡선 (Easing)', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: MotionEasing.values.map((e) {
            return InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _getOrCreateKeyframeAtCurrentTime(layer).easing = e),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(6)),
                child: Text(e.label, style: const TextStyle(color: Colors.white, fontSize: 10)),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 10),
        const Text('색상', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: _palette.map((c) {
            return GestureDetector(
              onTap: () => setState(() => _getOrCreateKeyframeAtCurrentTime(layer).colorValue = c),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle),
              ),
            );
          }).toList(),
        ),

        if (layer.type == MotionLayerType.icon) ...[
          const SizedBox(height: 12),
          const Text('아이콘 변경', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: AnimationStudioService.curatedIcons.map((item) {
              final act = layer.iconCodePoint == item.icon.codePoint;
              return InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => setState(() => layer.iconCodePoint = item.icon.codePoint),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: act ? const Color(0xFF0C8CE9) : const Color(0xFF383838),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(item.icon, size: 17, color: Colors.white),
                ),
              );
            }).toList(),
          ),
        ],

        if (layer.type == MotionLayerType.vectorShape) ...[
          const SizedBox(height: 12),
          const Text('벡터 도형 종류', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: AnimationStudioService.vectorShapes.map((vs) {
              final act = layer.vectorShape == vs.id;
              return InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => setState(() => layer.vectorShape = vs.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: act ? const Color(0xFF0C8CE9) : const Color(0xFF383838),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(vs.label, style: const TextStyle(color: Colors.white, fontSize: 10.5)),
                ),
              );
            }).toList(),
          ),
        ],

        if (layer.type == MotionLayerType.text) ...[
          const SizedBox(height: 12),
          const Text('텍스트 내용', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
          const SizedBox(height: 4),
          TextFormField(
            key: ValueKey('txt_${layer.id}'),
            initialValue: layer.text,
            style: const TextStyle(color: Colors.white, fontSize: 12),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: const Color(0xFF383838),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
            ),
            onChanged: (v) => setState(() => layer.text = v),
          ),
        ],

        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: Color(0xFF3E3E3E))),
        _sliderRow(
          '재생(s)',
          _project.durationMs / 1000.0,
          0.4,
          4.0,
          (v) {
            setState(() => _project.durationMs = (v * 1000).round());
            if (_isPlaying) _startPlayback();
          },
        ),
      ],
    );
  }

  Widget _sliderRow(String label, double value, double min, double max, ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(width: 40, child: Text(label, style: const TextStyle(color: Color(0xFF999999), fontSize: 10.5))),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              activeColor: const Color(0xFF0C8CE9),
              inactiveColor: const Color(0xFF424242),
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(width: 34, child: Text(value.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 10))),
      ],
    );
  }
}

/// Renders animated vector paths (including progressive stroke draw via PathMetrics!)
class _VectorMotionPainter extends CustomPainter {
  final String shape;
  final Color color;
  final double strokeProgress;

  _VectorMotionPainter({
    required this.shape,
    required this.color,
    required this.strokeProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(cx, cy) * 0.85;

    if (shape == 'circle') {
      canvas.drawCircle(Offset(cx, cy), r, Paint()..color = color);
      return;
    }
    if (shape == 'rect') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: r * 1.8, height: r * 1.8), const Radius.circular(18)),
        Paint()..color = color,
      );
      return;
    }
    if (shape == 'ring') {
      final sweep = math.pi * 2 * strokeProgress.clamp(0.05, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    final path = Path();
    if (shape == 'checkmark') {
      path
        ..moveTo(size.width * 0.22, size.height * 0.52)
        ..lineTo(size.width * 0.44, size.height * 0.72)
        ..lineTo(size.width * 0.78, size.height * 0.30);
      final drawPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (final metric in path.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * strokeProgress.clamp(0.0, 1.0)), drawPaint);
      }
      return;
    }

    if (shape == 'star') {
      for (int i = 0; i < 10; i++) {
        final rad = i.isEven ? r : r * 0.45;
        final ang = -math.pi / 2 + i * math.pi / 5;
        final pt = Offset(cx + math.cos(ang) * rad, cy + math.sin(ang) * rad);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color);
      return;
    }

    if (shape == 'heart') {
      path
        ..moveTo(cx, cy + r * 0.75)
        ..cubicTo(cx - r * 1.2, cy + r * 0.1, cx - r * 0.9, cy - r * 0.9, cx, cy - r * 0.25)
        ..cubicTo(cx + r * 0.9, cy - r * 0.9, cx + r * 1.2, cy + r * 0.1, cx, cy + r * 0.75)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _VectorMotionPainter oldDelegate) => true;
}
