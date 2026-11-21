import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../video/data/video_repository.dart';
import '../data/course_repository.dart';

/// 📚 Course Creator — কোর্স + লেসন + কুইজ তৈরি
class CreateCourseScreen extends StatefulWidget {
  final Course? existing;
  const CreateCourseScreen({super.key, this.existing});

  @override
  State<CreateCourseScreen> createState() => _CreateCourseScreenState();
}

class _CreateCourseScreenState extends State<CreateCourseScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(text: '0');
  String _category = 'জেনারেল';
  String? _thumbUrl;
  bool _saving = false;
  bool _created = false;
  Course? _course;
  List<Lesson> _lessons = [];

  static const _cats = ['জেনারেল', 'প্রোগ্রামিং', 'ডিজাইন', 'ব্যবসা', 'ভাষা', 'অন্যান্য'];

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _course = widget.existing;
      _created = true;
      _titleCtrl.text = widget.existing!.title;
      _loadLessons();
    }
  }

  Future<void> _loadLessons() async {
    if (_course == null) return;
    final l = await CourseRepository.lessons(_course!.id);
    if (mounted) setState(() => _lessons = l);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickThumb() async {
    final img = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1200);
    if (img == null) return;
    final bytes = await img.readAsBytes();
    final url = await CourseRepository.uploadThumbnail(
        bytes, 'course_${DateTime.now().millisecondsSinceEpoch}.jpg');
    setState(() => _thumbUrl = url);
  }

  Future<void> _createCourse() async {
    if (_titleCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      final c = await CourseRepository.createCourse(
        title: _titleCtrl.text.trim(),
        description:
            _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        category: _category,
        priceBdt: double.tryParse(_priceCtrl.text) ?? 0,
        thumbnailUrl: _thumbUrl,
      );
      setState(() {
        _course = c;
        _created = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ কোর্স তৈরি! এবার লেসন যোগ করুন')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addLesson() async {
    final titleCtrl = TextEditingController();
    String? videoUrl;
    bool freePreview = false;
    bool uploading = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('নতুন লেসন'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: titleCtrl,
                decoration:
                    const InputDecoration(labelText: 'লেসনের নাম *')),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.videocam_outlined),
              label: Text(uploading
                  ? 'আপলোড হচ্ছে…'
                  : (videoUrl != null ? '✅ ভিডিও আপলোডেড' : 'ভিডিও আপলোড')),
              onPressed: uploading
                  ? null
                  : () async {
                      setD(() => uploading = true);
                      try {
                        final r = await FilePicker.platform.pickFiles(
                            type: FileType.video, withData: true);
                        if (r == null || r.files.single.bytes == null) {
                          setD(() => uploading = false);
                          return;
                        }
                        final f = r.files.single;
                        final url = await VideoRepository.uploadVideoBytes(
                            f.bytes!,
                            'lesson_${DateTime.now().millisecondsSinceEpoch}_${f.name}');
                        videoUrl = url;
                      } finally {
                        if (ctx.mounted) setD(() => uploading = false);
                      }
                    },
            ),
            SwitchListTile(
              dense: true,
              title: const Text('ফ্রি প্রিভিউ'),
              value: freePreview,
              onChanged: (v) => setD(() => freePreview = v),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('বাতিল')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('যোগ করুন')),
          ],
        ),
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty && _course != null) {
      await CourseRepository.addLesson(
        courseId: _course!.id,
        title: titleCtrl.text.trim(),
        videoUrl: videoUrl,
        isFreePreview: freePreview,
      );
      _loadLessons();
    }
  }

  Future<void> _addQuiz(Lesson lesson) async {
    final qCtrl = TextEditingController();
    final optCtrls = List.generate(4, (_) => TextEditingController());
    int correct = 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('কুইজ — ${lesson.title}'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: qCtrl,
                  decoration:
                      const InputDecoration(labelText: 'প্রশ্ন *')),
              const SizedBox(height: 8),
              // ✅ fix: deprecated groupValue/onChanged বাদ — RadioGroup ancestor ব্যবহার
              RadioGroup<int>(
                groupValue: correct,
                onChanged: (v) => setD(() => correct = v ?? 0),
                child: Column(children: [
                  for (var i = 0; i < 4; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: TextField(
                        controller: optCtrls[i],
                        decoration: InputDecoration(
                          labelText:
                              'অপশন ${i + 1}${i < 2 ? ' *' : ''}',
                          prefixIcon: Radio<int>(value: i),
                        ),
                      ),
                    ),
                ]),
              ),
              const Text('✓ = সঠিক উত্তর',
                  style: TextStyle(fontSize: 12)),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('বাতিল')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('সেভ')),
          ],
        ),
      ),
    );
    if (ok == true && qCtrl.text.trim().isNotEmpty) {
      try {
        await CourseRepository.addQuizQuestion(
          lessonId: lesson.id,
          question: qCtrl.text.trim(),
          options: optCtrls
              .map((c) => c.text.trim())
              .where((t) => t.isNotEmpty)
              .toList(),
          correctIndex: correct,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('✅ কুইজ প্রশ্ন যোগ হয়েছে')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content:
                  Text(e.toString().replaceAll('Exception: ', ''))));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(_created ? 'লেসন ম্যানেজ করুন' : 'নতুন কোর্স 📚')),
      body: !_created
          ? ListView(padding: const EdgeInsets.all(20), children: [
              OutlinedButton.icon(
                onPressed: _pickThumb,
                icon: const Icon(Icons.image_outlined),
                label: Text(_thumbUrl == null
                    ? 'থাম্বনেইল বাছুন (ঐচ্ছিক)'
                    : '✅ থাম্বনেইল সেট'),
              ),
              TextField(
                  controller: _titleCtrl,
                  maxLength: 100,
                  decoration:
                      const InputDecoration(labelText: 'কোর্সের নাম *')),
              TextField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration:
                      const InputDecoration(labelText: 'বিবরণ')),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration:
                    const InputDecoration(labelText: 'ক্যাটাগরি'),
                items: [
                  for (final c in _cats)
                    DropdownMenuItem(value: c, child: Text(c))
                ],
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 8),
              TextField(
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'দাম (৳) — 0 = ফ্রি')),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _saving ? null : _createCourse,
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.school),
                label:
                    Text(_saving ? 'তৈরি হচ্ছে…' : 'কোর্স তৈরি করুন'),
              ),
            ])
          : Column(children: [
              Card(
                margin: const EdgeInsets.all(12),
                child: ListTile(
                  leading: _course!.thumbnailUrl != null
                      ? Image.network(_course!.thumbnailUrl!,
                          width: 56, height: 56, fit: BoxFit.cover)
                      : const Icon(Icons.school, size: 40),
                  title: Text(_course!.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800)),
                  subtitle: Text(
                      '${_lessons.length} লেসন • ${_course!.priceBdt == 0 ? 'ফ্রি' : '৳${_course!.priceBdt}'}'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  const Text('📖 লেসনসমূহ',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16)),
                  const Spacer(),
                  TextButton.icon(
                      onPressed: _addLesson,
                      icon: const Icon(Icons.add),
                      label: const Text('লেসন যোগ')),
                ]),
              ),
              Expanded(
                child: _lessons.isEmpty
                    ? const Center(
                        child: Text('কোনো লেসন নেই — যোগ করুন 👆'))
                    : ListView.builder(
                        itemCount: _lessons.length,
                        itemBuilder: (_, i) {
                          final l = _lessons[i];
                          return ListTile(
                            leading: CircleAvatar(
                                child: Text('${l.position}')),
                            title: Text(l.title),
                            subtitle: Text(l.videoUrl != null
                                ? '🎬 ভিডিও আছে'
                                : 'ভিডিও নেই'),
                            trailing: IconButton(
                              tooltip: 'কুইজ যোগ',
                              icon: const Icon(Icons.quiz_outlined,
                                  color: AppColors.primary),
                              onPressed: () => _addQuiz(l),
                            ),
                          );
                        },
                      ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.check),
                    label: const Text('সম্পন্ন ✅'),
                  ),
                ),
              ),
            ]),
    );
  }
}