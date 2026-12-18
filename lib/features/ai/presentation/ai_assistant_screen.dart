import 'dart:async';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../feed/data/post_repository.dart';
import '../data/ai_service.dart';

/// ⭐ AI Chat — attachment-এর ছবি বাবলে থাম্বনেইল হিসেবে দেখায়,
/// আর পাঠানোর সময় ছবি upload করে Gemini-কে আসলে দেখায় (vision)
class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _Attach {
  final String label;
  final Uint8List? bytes;
  final bool isPhoto;
  _Attach(this.label, this.bytes, this.isPhoto);
}

class _AiMessage {
  final String text;
  final bool mine;
  final List<_Attach> attachments;
  _AiMessage(this.text, this.mine, [this.attachments = const []]);
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _ctrl = TextEditingController();
  final _picker = ImagePicker();
  final List<_AiMessage> _msgs = [
    _AiMessage(
        'Hi! I am ENJOY AI 🤖\nPick a mode — General / Learning / Live / AI Creation. '
        'Tap ⊕ to attach Camera, Photos or Files. I can SEE photos when Gemini is connected!',
        false),
  ];
  final List<_Attach> _pending = [];
  bool _typing = false;
  int _modeIndex = 0;

  static const _modes = [
    ('🤖 General', null),
    ('📚 Learning', AiService.kSystemLearning),
    ('🔴 Live', AiService.kSystemLive),
    ('🎨 AI Creation', AiService.kSystemCreate),
  ];

  @override
  void initState() {
    super.initState();
    _greet();
  }

  Future<void> _greet() async {
    final mem = await AiService.memory('profile');
    final q = mem?['last_question']?.toString();
    if (q != null && q.isNotEmpty && mounted) {
      setState(() => _msgs.add(_AiMessage(
          'Welcome back! Last time you asked: "$q"', false)));
    }
  }

  // ═══ 📎 Attachment picker ═══
  Future<void> _pickAttachment() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.photo_camera)),
            title: const Text('Camera'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.photo_library)),
            title: const Text('Photos'),
            onTap: () => Navigator.pop(ctx, 'photos'),
          ),
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.attach_file)),
            title: const Text('Files'),
            onTap: () => Navigator.pop(ctx, 'files'),
          ),
        ]),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice == 'camera') {
      final img = await _picker.pickImage(
          source: ImageSource.camera, maxWidth: 1600, imageQuality: 85);
      if (img != null) {
        final bytes = await img.readAsBytes();
        setState(() => _pending.add(_Attach(img.name, bytes, true)));
      }
    } else if (choice == 'photos') {
      final imgs = await _picker.pickMultiImage(maxWidth: 1600, imageQuality: 85);
      for (final img in imgs) {
        final bytes = await img.readAsBytes();
        if (mounted) {
          setState(() => _pending.add(_Attach(img.name, bytes, true)));
        }
      }
    } else {
      final r = await FilePicker.platform.pickFiles(withData: false);
      if (r != null && r.files.isNotEmpty) {
        final f = r.files.first;
        final sizeKb = (f.size / 1024).round();
        setState(() =>
            _pending.add(_Attach('${f.name} ($sizeKb KB)', null, false)));
      }
    }
  }

  // ═══ Send (ছবি থাকলে upload → vision) ═══
  Future<void> _send([String? preset]) async {
    final text = (preset ?? _ctrl.text).trim();
    if (text.isEmpty && _pending.isEmpty) return;
    _ctrl.clear();

    final attachments = List<_Attach>.from(_pending);
    _pending.clear();

    final firstPhoto = attachments.where((a) => a.isPhoto).firstOrNull;
    var displayText = text.isEmpty
        ? (attachments.isNotEmpty
            ? (attachments.first.isPhoto ? '📷 Photo' : '📎 File')
            : '')
        : text;

    setState(() {
      _msgs.add(_AiMessage(displayText, true, attachments));
      _typing = true;
    });

    if (text.isNotEmpty) {
      AiService.rememberAsync('profile', {'last_question': text});
    }

    String? imageUrl;
    var message = text;

    if (firstPhoto != null && firstPhoto.bytes != null) {
      // ⭐ ছবি upload → Gemini-কে URL দিয়ে আসলে দেখাই
      try {
        imageUrl = await PostRepository.uploadMediaBytes(
            firstPhoto.bytes!,
            'ai_${DateTime.now().millisecondsSinceEpoch}.jpg');
      } catch (_) {}
      message = text.isEmpty
          ? 'এই ছবিটা দেখো এবং বাংলায় ২ লাইনে বর্ণনা করো + ৫টা hashtag দাও।'
          : text;
    } else if (attachments.isNotEmpty) {
      message =
          '${attachments.map((a) => '[${a.isPhoto ? 'Photo' : 'File'}: ${a.label}]').join(' ')}\n$text'
              .trim();
    }

    final reply = await AiService.chat(message,
        system: _modes[_modeIndex].$2, imageUrl: imageUrl);
    if (mounted) {
      setState(() {
        _typing = false;
        _msgs.add(_AiMessage(reply, false));
      });
    }
  }

  Future<void> _translate() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('AI Translate 🌉'),
        content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
                hintText: 'Type text (Bengali → English)')),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Translate')),
        ],
      ),
    );
    if (ok == true && ctrl.text.isNotEmpty) {
      final en = await AiService.translate(ctrl.text, 'en');
      if (mounted) {
        setState(() =>
            _msgs.add(_AiMessage('🌉 ${ctrl.text}\n→ $en', true)));
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _attachPreview(_Attach a) {
    if (a.isPhoto && a.bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(a.bytes!,
            width: 150, height: 150, fit: BoxFit.cover),
      );
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.insert_drive_file, size: 16, color: Colors.white70),
      const SizedBox(width: 4),
      Flexible(
          child: Text(a.label,
              style:
                  const TextStyle(fontSize: 11, color: Colors.white70))),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('ENJOY AI 🤖'),
          actions: [
            IconButton(
                tooltip: 'Translate',
                icon: const Icon(Icons.translate),
                onPressed: _translate),
          ],
        ),
        body: Column(children: [
          // ── Mode chips ──
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (var i = 0; i < _modes.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(_modes[i].$1),
                      selected: _modeIndex == i,
                      onSelected: (_) => setState(() => _modeIndex = i),
                    ),
                  ),
              ],
            ),
          ),
          // ── Messages ──
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _msgs.length,
              itemBuilder: (_, i) {
                final m = _msgs[i];
                return Align(
                  alignment:
                      m.mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(
                        maxWidth:
                            MediaQuery.of(context).size.width * 0.8),
                    decoration: BoxDecoration(
                      gradient: m.mine ? AppColors.brandGradient : null,
                      color: m.mine ? null : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (m.attachments.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                for (final a in m.attachments)
                                  Padding(
                                    padding:
                                        const EdgeInsets.only(bottom: 4),
                                    child: m.mine
                                        ? _attachPreview(a)
                                        : Text(a.label,
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: Colors
                                                    .grey.shade700)),
                                  ),
                              ],
                            ),
                          ),
                        if (m.text.isNotEmpty)
                          Text(m.text,
                              style: TextStyle(
                                  color: m.mine
                                      ? Colors.white
                                      : Colors.black87)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_typing)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Row(children: [
                SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 8),
                Text('AI is typing…', style: TextStyle(fontSize: 12)),
              ]),
            ),
          // ── Pending chips ──
          if (_pending.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (var i = 0; i < _pending.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InputChip(
                        avatar: Icon(
                            _pending[i].isPhoto
                                ? Icons.photo
                                : Icons.insert_drive_file,
                            size: 16),
                        label: Text(_pending[i].label,
                            style: const TextStyle(fontSize: 12),
                            overflow: TextOverflow.ellipsis),
                        onDeleted: () =>
                            setState(() => _pending.removeAt(i)),
                      ),
                    ),
                ],
              ),
            ),
          // ── Quick prompts ──
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (final q in [
                  'What is Borrow?',
                  'Teach me Flutter',
                  'Live intro script',
                  'Caption + hashtags for my short',
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(
                        label: Text(q), onPressed: () => _send(q)),
                  ),
              ],
            ),
          ),
          SafeArea(
            child: Row(children: [
              IconButton(
                tooltip: 'Attach',
                icon: const Icon(Icons.add_circle_outline,
                    color: AppColors.primary),
                onPressed: _pickAttachment,
              ),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  decoration: const InputDecoration(
                      hintText: 'Ask ENJOY AI…'),
                  onSubmitted: (_) => _send(),
                ),
              ),
              IconButton(
                  icon: const Icon(Icons.send,
                      color: AppColors.primary),
                  onPressed: () => _send()),
            ]),
          ),
        ]),
      );
}