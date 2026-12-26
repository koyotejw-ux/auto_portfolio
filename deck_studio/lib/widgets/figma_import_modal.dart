import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';
import '../utils/figma_url_import_service.dart';

class FigmaImportModal extends StatefulWidget {
  final ValueChanged<PortfolioProject> onImported;

  const FigmaImportModal({super.key, required this.onImported});

  @override
  State<FigmaImportModal> createState() => _FigmaImportModalState();
}

class _FigmaImportModalState extends State<FigmaImportModal> {
  final TextEditingController _urlCtrl = TextEditingController();
  final TextEditingController _tokenCtrl = TextEditingController();
  bool _isLoading = false;
  String _status = 'Figma URL(REST API) 또는 로컬 파일(.svg / .json / .fig)을 불러와 레이어·텍스트·벡터·이미지를 그대로 편집합니다.';

  @override
  void initState() {
    super.initState();
    _tokenCtrl.text = FigmaUrlImportService.loadSavedToken();
  }

  Future<void> _startImport() async {
    final url = _urlCtrl.text.trim();
    final token = _tokenCtrl.text.trim();
    if (url.isEmpty) {
      setState(() => _status = '❌ Figma 주소를 입력해주세요.');
      return;
    }

    setState(() {
      _isLoading = true;
      _status = '🌐 Figma 서버에서 파일 구조 및 레이어 불러오는 중...';
    });

    try {
      final project = await FigmaUrlImportService.importFromFigmaUrl(
        url: url,
        accessToken: token,
        onLog: (m) {
          if (mounted) setState(() => _status = m);
        },
      );

      if (!mounted) return;
      widget.onImported(project);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _status = '❌ 가져오기 실패: $e';
      });
    }
  }

  Future<void> _startLocalFileImport() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: '로컬 Figma 파일 (.svg / .json / .fig) 선택',
      type: FileType.custom,
      allowedExtensions: ['svg', 'json', 'fig'],
    );
    if (picked.isEmpty || picked.first.path == null) return;

    setState(() {
      _isLoading = true;
      _status = '📂 로컬 파일 분석 중: ${picked.first.name}';
    });

    try {
      final project = await FigmaUrlImportService.importFromLocalFile(
        picked.first.path!,
        onLog: (m) {
          if (mounted) setState(() => _status = m);
        },
      );
      if (!mounted) return;
      widget.onImported(project);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _status = '❌ 로컬 파일 가져오기 실패: $e';
      });
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF18181B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF27272A), width: 1.5),
      ),
      child: SizedBox(
        width: 580,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFA259FF).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.design_services_rounded, color: Color(0xFFA259FF), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Figma URL 직접 임포트 (실제 레이어 가져오기)',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Figma 주소만으로 프레임·텍스트·색상·폰트·라운딩·오토레이아웃·앵커를 그대로 가져와 편집합니다.',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 20),
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              const Text('1. Figma 디자인 주소 (URL)', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _urlCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'),
                decoration: InputDecoration(
                  hintText: 'https://www.figma.com/design/AbCdEf123456/MyApp?node-id=1-2',
                  hintStyle: const TextStyle(color: Color(0xFF475569), fontSize: 11),
                  filled: true,
                  fillColor: const Color(0xFF0F172A),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 14),

              const Text('2. Figma Personal Access Token (로컬 안전 보관)', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _tokenCtrl,
                obscureText: true,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'),
                decoration: InputDecoration(
                  hintText: 'figd_... (Figma Settings → Personal access tokens에서 1회 발급)',
                  hintStyle: const TextStyle(color: Color(0xFF475569), fontSize: 11),
                  filled: true,
                  fillColor: const Color(0xFF0F172A),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 14),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF141821),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF27272A)),
                ),
                child: Text(
                  _status,
                  style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11.5),
                ),
              ),
              const SizedBox(height: 18),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    child: const Text('취소', style: TextStyle(color: Color(0xFF94A3B8))),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _isLoading ? null : _startLocalFileImport,
                    icon: const Icon(Icons.folder_open_rounded, size: 15),
                    label: const Text('로컬 파일 (.svg/.json/.fig)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF38BDF8),
                      side: const BorderSide(color: Color(0xFF38BDF8)),
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _startImport,
                    icon: Icon(_isLoading ? Icons.hourglass_top_rounded : Icons.cloud_download_rounded, size: 16),
                    label: Text(_isLoading ? 'Figma 레이어 가져오는 중...' : 'Figma URL 가져오기', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFA259FF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
