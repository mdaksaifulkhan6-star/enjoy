import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/l10n/app_strings.dart';
import '../../video/presentation/upload_video_screen.dart';
import '../../live/presentation/go_live_screen.dart';
import '../../feed/presentation/create_post_screen.dart';

/// ⭐ Create — YouTube-স্টাইল ক্রিয়েশন হাব:
/// লাইভ ক্যামেরা প্রিভিউ • রেকর্ড বাটন (ট্যাপ স্টার্ট/স্টপ) • 15s/60s টাইমার
/// ফ্লিপ ক্যামেরা • গ্যালারি থেকে ভিডিও • ট্যাব: Video / Short / Live / Post
class CreateScreen extends StatefulWidget {
  final VoidCallback onClose;
  const CreateScreen({super.key, required this.onClose});

  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends State<CreateScreen> {
  CameraController? _cam;
  List<CameraDescription> _cams = [];
  bool _camError = false;
  int _timerLimit = 15; // 15s / 60s
  Timer? _recTimer;
  int _recSeconds = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    if (kIsWeb) {
      setState(() => _camError = true);
      return;
    }
    try {
      _cams = await availableCameras();
      if (_cams.isEmpty) throw Exception('no camera');
      await _useCamera(_cams.first);
    } catch (_) {
      if (mounted) setState(() => _camError = true);
    }
  }

  Future<void> _useCamera(CameraDescription d) async {
    await _cam?.dispose();
    final c = CameraController(
        d, ResolutionPreset.veryHigh,
        enableAudio: true);
    try {
      await c.initialize();
      if (mounted) setState(() => _cam = c);
    } catch (_) {
      if (mounted) setState(() => _camError = true);
    }
  }

  Future<void> _flip() async {
    if (_cams.length < 2 || _cam == null) return;
    final cur = _cams.indexWhere(
        (e) => e.lensDirection == _cam!.description.lensDirection);
    await _useCamera(_cams[(cur + 1) % _cams.length]);
  }

  Future<void> _toggleRecord() async {
    final c = _cam;
    if (c == null || !c.value.isInitialized || _busy) return;
    setState(() => _busy = true);
    try {
      if (c.value.isRecordingVideo) {
        final file = await c.stopVideoRecording();
        _recTimer?.cancel();
        setState(() {
          _busy = false;
          _recSeconds = 0;
        });
        _openEditor(file.path);
      } else {
        await c.startVideoRecording();
        _recTimer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!mounted) return;
          setState(() => _recSeconds++);
          if (_recSeconds >= _timerLimit) _toggleRecord();
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _busy = false);
  }

  void _openEditor(String path) {
    Navigator.push(context, MaterialPageRoute(
        builder: (_) => UploadVideoScreen(
            recordedPath: path,
            asShort: _timerLimit == 15))).then((_) => _initCamera());
  }

  Future<void> _pickFromGallery() async {
    final r = await ImagePicker()
        .pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 10));
    if (r != null) _openEditor(r.path);
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what — coming soon ✨')));
  }

  @override
  void dispose() {
    _recTimer?.cancel();
    _cam?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recording = _cam?.value.isRecordingVideo ?? false;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        // ── ক্যামেরা প্রিভিউ ──
        if (_cam != null && _cam!.value.isInitialized)
          CameraPreview(_cam!)
        else if (_camError)
          Container(
            color: Colors.black,
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.videocam_off_outlined,
                    size: 64, color: Colors.white38),
                const SizedBox(height: 12),
                const Text('Camera unavailable',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 12),
                FilledButton.tonal(
                    onPressed: _pickFromGallery,
                    child: const Text('Pick from gallery')),
              ]),
            ),
          )
        else
          const Center(child: CircularProgressIndicator()),

        // ── টপ বার ──
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              _RoundBtn(
                  icon: Icons.close,
                  onTap: () {
                    if (recording) return;
                    widget.onClose();
                  }),
              const Spacer(),
              _PillChip(
                icon: Icons.music_note,
                label: 'Add sound',
                onTap: () => _soon('Sound library'),
              ),
              const SizedBox(width: 8),
              _RoundBtn(
                  icon: Icons.auto_awesome,
                  onTap: () => _soon('AI Effects')),
            ]),
          ),
        ),

        // ── রাইট রেল (YouTube-স্টাইল) ──
        Positioned(
          right: 12,
          top: MediaQuery.of(context).size.height * 0.25,
          child: Column(children: [
            _RailBtn(icon: Icons.flip_camera_ios_outlined,
                label: 'Flip', onTap: _flip),
            const SizedBox(height: 16),
            _RailBtn(
              icon: Icons.timer_outlined,
              label: '${_timerLimit}s',
              onTap: () => setState(
                  () => _timerLimit = _timerLimit == 15 ? 60 : 15),
            ),
            const SizedBox(height: 16),
            _RailBtn(icon: Icons.auto_awesome_outlined,
                label: 'FX', onTap: () => _soon('Effects')),
            const SizedBox(height: 16),
            _RailBtn(icon: Icons.speed, label: '1x',
                onTap: () => _soon('Speed')),
            const SizedBox(height: 16),
            _RailBtn(icon: Icons.unfold_more,
                label: '', onTap: () => _soon('More tools')),
          ]),
        ),

        // ── রেকর্ড সেকেন্ড কাউন্টার ──
        if (recording)
          Positioned(
            top: MediaQuery.of(context).padding.top + 60,
            left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20)),
                child: Text(
                  '● $_recSeconds / $_timerLimit s',
                  style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),

        // ── বটম: গ্যালারি + রেকর্ড + ট্যাব ──
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: _pickFromGallery,
                        child: Column(children: [
                          Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: Colors.white, width: 2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.photo_library_outlined,
                                color: Colors.white, size: 22),
                          ),
                          const SizedBox(height: 4),
                          const Text('Aad',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 12)),
                        ]),
                      ),
                      // রেকর্ড বাটন
                      GestureDetector(
                        onTap: _toggleRecord,
                        child: Container(
                          width: 84, height: 84,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white, width: 5),
                          ),
                          padding: const EdgeInsets.all(5),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: recording
                                  ? Colors.white
                                  : Colors.redAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 44), // balance
                    ]),
              ),
              const SizedBox(height: 10),
              // ট্যাব: Video / Short / Live / Post
              DefaultTabController(
                length: 4,
                child: TabBar(
                  indicatorColor: Colors.white,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white54,
                  onTap: (i) {
                    if (recording) return;
                    if (i == 2) {
                      Navigator.push(context, MaterialPageRoute(
                          builder: (_) => const GoLiveScreen()));
                    } else if (i == 3) {
                      Navigator.push(context, MaterialPageRoute(
                          builder: (_) => const CreatePostScreen()));
                    } else {
                      setState(() => _timerLimit = i == 1 ? 15 : 60);
                    }
                  },
                  tabs: const [
                    Tab(text: 'Video'),
                    Tab(text: 'Short'),
                    Tab(text: 'Live'),
                    Tab(text: 'Post'),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: CircleAvatar(
          backgroundColor: Colors.black45,
          child: Icon(icon, color: Colors.white),
        ),
      );
}

class _PillChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PillChip(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

class _RailBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _RailBtn(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Column(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          if (label.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    color: Colors.white, fontSize: 11)),
          ],
        ]),
      );
}