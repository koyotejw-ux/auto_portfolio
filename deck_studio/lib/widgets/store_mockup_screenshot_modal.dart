import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../models/deck_model.dart';
import '../utils/flutter_project_parser.dart';

enum StoreDeviceMockup {
  androidPhone('Android Phone (1080×1920)', 'android_phone', 1080, 1920, false, Icons.phone_android_rounded),
  iphone('iPhone (1242×2208)', 'iphone', 1242, 2208, false, Icons.phone_iphone_rounded),
  tablet7Port('7인치 태블릿 세로 (1200×1920)', 'tablet7_port', 1200, 1920, true, Icons.tablet_android_rounded),
  tablet7Land('7인치 태블릿 가로 (1920×1200)', 'tablet7_land', 1920, 1200, true, Icons.tablet_rounded),
  tablet10Port('10인치 태블릿 세로 (1600×2560)', 'tablet10_port', 1600, 2560, true, Icons.tablet_mac_rounded),
  tablet10Land('10인치 태블릿 가로 (2560×1600)', 'tablet10_land', 2560, 1600, true, Icons.laptop_mac_rounded);

  final String label;
  final String fileTag;
  final int targetWidth;
  final int targetHeight;
  final bool isTablet;
  final IconData icon;

  const StoreDeviceMockup(
    this.label,
    this.fileTag,
    this.targetWidth,
    this.targetHeight,
    this.isTablet,
    this.icon,
  );

  bool get isLandscape => targetWidth > targetHeight;
}

class StoreMockupScreenshotModal extends StatefulWidget {
  final DeckSlide activeSlide;
  final String? projectRoot;

  const StoreMockupScreenshotModal({
    super.key,
    required this.activeSlide,
    this.projectRoot,
  });

  @override
  State<StoreMockupScreenshotModal> createState() => _StoreMockupScreenshotModalState();
}

class _StoreMockupScreenshotModalState extends State<StoreMockupScreenshotModal> {
  StoreDeviceMockup _selectedDevice = StoreDeviceMockup.androidPhone;
  int _bgThemeIdx = 0;
  bool _showMarketingHeader = true;
  bool _isCapturing = false;
  String _statusMessage = '원하는 디바이스 목업을 선택하고 스토어 규격 PNG로 저장하거나 전 기종 일괄 캡처를 실행하세요.';
  String? _lastSavedDir;

  late final TextEditingController _headlineCtrl;
  late final TextEditingController _subtitleCtrl;
  final GlobalKey _captureKey = GlobalKey();

  final List<(String, List<Color>)> _bgPresets = const [
    ('딥 네이비', [Color(0xFF0A0F1E), Color(0xFF15223D)]),
    ('브랜드 블루', [Color(0xFF0051FF), Color(0xFF7928CA)]),
    ('다크 에메랄드', [Color(0xFF062C2B), Color(0xFF0F766E)]),
    ('퍼플 네온', [Color(0xFF1A0B2E), Color(0xFF6B21A8)]),
    ('클린 라이트', [Color(0xFFF1F5F9), Color(0xFFE2E8F0)]),
  ];

  @override
  void initState() {
    super.initState();
    final cleanTitle = widget.activeSlide.title.replaceAll(RegExp(r'\[[^\]]+\]\s*'), '');
    _headlineCtrl = TextEditingController(text: cleanTitle.isEmpty ? '스마트 모바일 앱' : cleanTitle);
    _subtitleCtrl = TextEditingController(text: '직관적인 인터페이스와 실시간 데이터 동기화');
  }

  @override
  void dispose() {
    _headlineCtrl.dispose();
    _subtitleCtrl.dispose();
    super.dispose();
  }

  String? _findSlideScreenshotPath() {
    for (final el in widget.activeSlide.elements) {
      final sp = el.props['screenshotPath'] as String?;
      if (sp != null && File(sp).existsSync()) return sp;
    }
    return null;
  }

  String _resolveOutputDirectory() {
    String? base = widget.projectRoot;
    if (base == null) {
      for (final el in widget.activeSlide.elements) {
        final fp = el.props['sourceFilePath'] as String?;
        if (fp != null && File(fp).existsSync()) {
          base = FlutterProjectParser.findProjectRoot(File(fp));
          break;
        }
      }
    }
    base ??= Directory.current.path;
    final outDir = Directory('${base.replaceAll(r'\', '/')}/store_screenshots');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    return outDir.path;
  }

  Future<String?> _captureCurrentDeviceToFile() async {
    await WidgetsBinding.instance.endOfFrame;
    await Future.delayed(const Duration(milliseconds: 120));

    final boundary = _captureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;

    // Compute exact pixelRatio so output PNG matches the exact Store target width!
    final logicalW = boundary.size.width;
    final pixelRatio = (_selectedDevice.targetWidth / (logicalW > 0 ? logicalW : 360.0)).clamp(1.0, 6.0);

    final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;

    final outDir = _resolveOutputDirectory();
    final safeSlide = widget.activeSlide.title
        .replaceAll(RegExp(r'[^\w가-힣]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final filePath = '$outDir/${safeSlide}_${_selectedDevice.fileTag}_${_selectedDevice.targetWidth}x${_selectedDevice.targetHeight}.png';
    File(filePath).writeAsBytesSync(byteData.buffer.asUint8List());
    _lastSavedDir = outDir;
    return filePath;
  }

  Future<void> _saveSingleScreenshot() async {
    setState(() {
      _isCapturing = true;
      _statusMessage = '📸 ${_selectedDevice.label} 규격 스크린샷 렌더링 중...';
    });
    try {
      final saved = await _captureCurrentDeviceToFile();
      if (!mounted) return;
      setState(() {
        _isCapturing = false;
        _statusMessage = saved != null
            ? '✅ 저장 완료! $saved'
            : '❌ 캡처에 실패했습니다.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isCapturing = false;
        _statusMessage = '❌ 오류: $e';
      });
    }
  }

  Future<void> _saveAllStoreDevices() async {
    setState(() {
      _isCapturing = true;
      _statusMessage = '⚡ 스토어 전 기종(Android · iPhone · 7인치 · 10인치) 일괄 캡처 시작...';
    });

    final origDevice = _selectedDevice;
    final savedFiles = <String>[];

    try {
      for (final dev in StoreDeviceMockup.values) {
        if (!mounted) break;
        setState(() {
          _selectedDevice = dev;
          _statusMessage = '📸 캡처 중: ${dev.label} (${savedFiles.length + 1}/${StoreDeviceMockup.values.length})';
        });
        await Future.delayed(const Duration(milliseconds: 160));
        final path = await _captureCurrentDeviceToFile();
        if (path != null) savedFiles.add(path);
      }
      if (!mounted) return;
      setState(() {
        _selectedDevice = origDevice;
        _isCapturing = false;
        _statusMessage = '🎉 스토어 전 기종 ${savedFiles.length}장 일괄 저장 완료! 폴더: $_lastSavedDir';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _selectedDevice = origDevice;
        _isCapturing = false;
        _statusMessage = '❌ 일괄 캡처 중 오류: $e';
      });
    }
  }

  void _openOutputFolder() {
    final dir = _lastSavedDir ?? _resolveOutputDirectory();
    Process.run('explorer', [dir.replaceAll('/', r'\')]);
  }

  @override
  Widget build(BuildContext context) {
    final screenImgPath = _findSlideScreenshotPath();
    final bgColors = _bgPresets[_bgThemeIdx].$2;
    final isLightBg = _bgThemeIdx == 4;
    final aspect = _selectedDevice.targetWidth / _selectedDevice.targetHeight;

    return Dialog(
      backgroundColor: const Color(0xFF18181B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF27272A), width: 1.5),
      ),
      child: SizedBox(
        width: 980,
        height: 680,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF111114),
                borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
                border: Border(bottom: BorderSide(color: Color(0xFF27272A))),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06B6D4).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF22D3EE), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '스토어 규격 디바이스 목업 스크린샷 스튜디오',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Android Phone · iPhone · 7인치 태블릿 · 10인치 태블릿 정식 스토어 해상도로 실물 화면을 목업에 올려 촬영합니다.',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 20),
                    onPressed: _isCapturing ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Body: Left Live Mockup Preview | Right Controls
            Expanded(
              child: Row(
                children: [
                  // Left Preview Canvas
                  Expanded(
                    flex: 6,
                    child: Container(
                      color: const Color(0xFF0E0E11),
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: aspect,
                          child: RepaintBoundary(
                            key: _captureKey,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: bgColors,
                                ),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: _selectedDevice.isLandscape ? 32 : 22,
                                vertical: _selectedDevice.isLandscape ? 18 : 24,
                              ),
                              child: Column(
                                children: [
                                  if (_showMarketingHeader) ...[
                                    Text(
                                      _headlineCtrl.text,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: isLightBg ? const Color(0xFF0F172A) : Colors.white,
                                        fontSize: _selectedDevice.isLandscape ? 16 : 18,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.3,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _subtitleCtrl.text,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: isLightBg ? const Color(0xFF475569) : Colors.white70,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(height: _selectedDevice.isLandscape ? 10 : 14),
                                  ],
                                  Expanded(
                                    child: Center(
                                      child: _buildDeviceFrameBezel(screenImgPath),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Right Controls Panel
                  Container(
                    width: 340,
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      color: Color(0xFF18181B),
                      border: Border(left: BorderSide(color: Color(0xFF27272A))),
                    ),
                    child: ListView(
                      children: [
                        const Text('1. 디바이스 목업 & 스토어 규격 선택', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        ...StoreDeviceMockup.values.map((dev) {
                          final active = _selectedDevice == dev;
                          return GestureDetector(
                            onTap: _isCapturing ? null : () => setState(() => _selectedDevice = dev),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: active ? const Color(0xFF0052FF).withOpacity(0.2) : const Color(0xFF1F2229),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: active ? const Color(0xFF38BDF8) : const Color(0xFF2E333D)),
                              ),
                              child: Row(
                                children: [
                                  Icon(dev.icon, size: 16, color: active ? const Color(0xFF38BDF8) : const Color(0xFF94A3B8)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      dev.label,
                                      style: TextStyle(
                                        color: active ? Colors.white : const Color(0xFFCBD5E1),
                                        fontSize: 11.5,
                                        fontWeight: active ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 12),

                        const Text('2. 배경 테마', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: List.generate(_bgPresets.length, (i) {
                            final active = _bgThemeIdx == i;
                            return GestureDetector(
                              onTap: () => setState(() => _bgThemeIdx = i),
                              child: Container(
                                width: 52,
                                height: 28,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: _bgPresets[i].$2),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: active ? const Color(0xFF38BDF8) : Colors.white24,
                                    width: active ? 2 : 1,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 14),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('3. 스토어 홍보 타이틀 표시', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                            Switch(
                              value: _showMarketingHeader,
                              activeColor: const Color(0xFF0052FF),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              onChanged: (v) => setState(() => _showMarketingHeader = v),
                            ),
                          ],
                        ),
                        if (_showMarketingHeader) ...[
                          const SizedBox(height: 6),
                          TextField(
                            controller: _headlineCtrl,
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                            decoration: InputDecoration(
                              labelText: '상단 헤드라인',
                              labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
                              isDense: true,
                              filled: true,
                              fillColor: const Color(0xFF1F2229),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _subtitleCtrl,
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                            decoration: InputDecoration(
                              labelText: '서브 카피',
                              labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
                              isDense: true,
                              filled: true,
                              fillColor: const Color(0xFF1F2229),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Footer Action Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF111114),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(17)),
                border: Border(top: BorderSide(color: Color(0xFF27272A))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _statusMessage,
                      style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_lastSavedDir != null) ...[
                    OutlinedButton.icon(
                      onPressed: _openOutputFolder,
                      icon: const Icon(Icons.folder_open_rounded, size: 15, color: Color(0xFF10B981)),
                      label: const Text('폴더 열기', style: TextStyle(fontSize: 11, color: Color(0xFF10B981))),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF10B981))),
                    ),
                    const SizedBox(width: 8),
                  ],
                  OutlinedButton.icon(
                    onPressed: _isCapturing ? null : _saveSingleScreenshot,
                    icon: const Icon(Icons.camera_rounded, size: 15),
                    label: const Text('현재 기종 PNG 저장', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF38BDF8)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isCapturing ? null : _saveAllStoreDevices,
                    icon: const Icon(Icons.burst_mode_rounded, size: 15),
                    label: const Text('전 기종 6종 일괄 촬영', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0052FF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceFrameBezel(String? screenImgPath) {
    final isIphone = _selectedDevice == StoreDeviceMockup.iphone;
    final isAndroid = _selectedDevice == StoreDeviceMockup.androidPhone;
    final bezelRadius = _selectedDevice.isTablet ? 18.0 : (isIphone ? 28.0 : 20.0);
    final bezelThickness = _selectedDevice.isTablet ? 9.0 : 7.0;

    return Container(
      padding: EdgeInsets.all(bezelThickness),
      decoration: BoxDecoration(
        color: const Color(0xFF09090B),
        borderRadius: BorderRadius.circular(bezelRadius),
        border: Border.all(
          color: isIphone ? const Color(0xFF64748B) : const Color(0xFF334155),
          width: 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.55),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((bezelRadius - bezelThickness).clamp(8.0, 24.0)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (screenImgPath != null)
              Image.file(
                File(screenImgPath),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              )
            else
              Container(
                color: const Color(0xFF0F141C),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_selectedDevice.icon, color: const Color(0xFF38BDF8), size: 36),
                    const SizedBox(height: 8),
                    Text(
                      widget.activeSlide.title,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Flutter UI 불러오기(라이브 캡처) 후 촬영하면\n100% 실제 앱 화면이 목업 안에 표시됩니다.',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 9.5),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            // iPhone Dynamic Island
            if (isIphone)
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 56,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            // Android Punch-hole camera
            if (isAndroid)
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  margin: const EdgeInsets.only(top: 7),
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: Colors.black,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
