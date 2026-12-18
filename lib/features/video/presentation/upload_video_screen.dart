import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../../core/l10n/app_strings.dart';
import '../data/video_repository.dart';

class UploadVideoScreen extends StatefulWidget {
  final bool asShort;
  final String? recordedPath; // ⭐ Create স্ক্রিন থেকে সরাসরি রেকর্ড
  const UploadVideoScreen({super.key, this.asShort = false, this.recordedPath});

  @override
  State<UploadVideoScreen> createState() => _UploadVideoScreenState();
}

class _UploadVideoScreenState extends State<UploadVideoScreen> {
  PlatformFile? _videoFile;
  VideoPlayerController? _previewCtrl;
  PlatformFile? _thumbFile;

  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();

  String _category = 'General';
  String _privacy = 'public';
  bool _allowDownload = false;
  bool _copyright = false;
  bool _borrowEligible = false;
  bool _publishing = false;

  static const _categories = [
    'General', 'Gaming', 'Education', 'Music', 'Vlog', 'Comedy', 'Sports'
  ];

  @override
  void initState() {
    super.initState();
    final rec = widget.recordedPath;
    if (rec != null) _loadRecorded(rec);
  }

  Future<void> _loadRecorded(String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      // ⭐ FIX: size বাধ্যতামূলক
      _videoFile = PlatformFile(
          name: path.split('/').last,
          path: path,
          bytes: bytes,
          size: bytes.length);
      _previewCtrl = kIsWeb
          ? VideoPlayerController.networkUrl(Uri.parse(path))
          : VideoPlayerController.file(File(path));
      await _previewCtrl!.initialize();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _previewCtrl?.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _tagsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final res = await FilePicker.platform
        .pickFiles(type: FileType.video, withData: true);
    if (res == null) return;
    setState(() => _videoFile = res.files.single);
    await _previewCtrl?.dispose();
    _previewCtrl = kIsWeb
        ? VideoPlayerController.networkUrl(Uri.parse(_videoFile!.path!))
        : VideoPlayerController.file(File(_videoFile!.path!));
    _previewCtrl!.initialize().then((_) => setState(() {}));
  }

  Future<void> _pickThumbnail() async {
    final res = await FilePicker.platform
        .pickFiles(type: FileType.image, withData: true);
    if (res != null) setState(() => _thumbFile = res.files.single);
  }

  Future<void> _publish() async {
    if (_videoFile == null || _titleCtrl.text.trim().isEmpty) return;
    if (_videoFile!.bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read video — pick again')));
      return;
    }
    setState(() => _publishing = true);
    try {
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${_videoFile!.name}';
      final videoUrl = await VideoRepository.uploadVideoBytes(
          _videoFile!.bytes!, fileName);

      String? thumbUrl;
      if (_thumbFile?.bytes != null) {
        thumbUrl = await VideoRepository.uploadThumbnailBytes(
            _thumbFile!.bytes!, 'thumb_$fileName.jpg');
      }

      final duration = _previewCtrl?.value.duration.inSeconds ?? 0;

      await VideoRepository.publishVideo(
        title: _titleCtrl.text.trim(),
        description:
            _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        videoUrl: videoUrl,
        thumbnailUrl: thumbUrl,
        category: _category,
        tags: _tagsCtrl.text.split(' ').where((t) => t.isNotEmpty).toList(),
        privacy: _privacy,
        allowDownload: _allowDownload,
        copyrightProtected: _copyright,
        borrowEligible: _borrowEligible,
        isShort: widget.asShort,
        durationSeconds: duration,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'Publish failed: ${e.toString().replaceAll('Exception: ', '')}')));
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.asShort
              ? AppStrings.t('upload_short')
              : AppStrings.t('upload_video'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_videoFile == null)
            OutlinedButton.icon(
              onPressed: _pickVideo,
              icon: const Icon(Icons.videocam_outlined, size: 32),
              label: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(AppStrings.t('select_video')),
              ),
            )
          else if (_previewCtrl != null &&
              _previewCtrl!.value.isInitialized)
            AspectRatio(
              aspectRatio: _previewCtrl!.value.aspectRatio,
              child: VideoPlayer(_previewCtrl!),
            ),
          if (_previewCtrl != null &&
              _previewCtrl!.value.isInitialized) ...[
            const SizedBox(height: 8),
            Text(
                '${AppStrings.t('duration_prefix')}: ${_previewCtrl!.value.duration.inSeconds}s • ${_videoFile!.name}'),
          ],
          if (_publishing) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
            Text(AppStrings.t('uploading_msg')),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _titleCtrl,
            maxLength: 100,
            decoration: InputDecoration(labelText: AppStrings.t('title_label')),
          ),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            maxLength: 2000,
            decoration:
                InputDecoration(labelText: AppStrings.t('description_label')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickThumbnail,
            icon: const Icon(Icons.image_outlined),
            label: Text(_thumbFile == null
                ? AppStrings.t('select_thumbnail')
                : AppStrings.t('thumbnail_selected')),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration:
                InputDecoration(labelText: AppStrings.t('category_label')),
            items: [
              for (final c in _categories)
                DropdownMenuItem(value: c, child: Text(c))
            ],
            onChanged: (v) => setState(() => _category = v!),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _tagsCtrl,
            decoration: InputDecoration(
                labelText: AppStrings.t('tags_label'),
                hintText: AppStrings.t('tags_hint')),
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                  value: 'public',
                  label: Text(AppStrings.t('privacy_public')),
                  icon: const Icon(Icons.public)),
              ButtonSegment(
                  value: 'friends',
                  label: Text(AppStrings.t('privacy_fnf')),
                  icon: const Icon(Icons.group)),
              ButtonSegment(
                  value: 'private',
                  label: Text(AppStrings.t('privacy_private')),
                  icon: const Icon(Icons.lock)),
            ],
            selected: {_privacy},
            onSelectionChanged: (s) => setState(() => _privacy = s.first),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: Text(AppStrings.t('allow_download')),
            value: _allowDownload,
            onChanged: (v) => setState(() => _allowDownload = v),
          ),
          SwitchListTile(
            title: Text(AppStrings.t('copyright')),
            value: _copyright,
            onChanged: (v) => setState(() => _copyright = v),
          ),
          SwitchListTile(
            title: Text(AppStrings.t('borrow_eligible')),
            value: _borrowEligible,
            onChanged: (v) => setState(() => _borrowEligible = v),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: (_videoFile == null || _publishing) ? null : _publish,
            icon: _publishing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.publish),
            label: Text(
                _publishing ? AppStrings.t('publishing') : AppStrings.t('publish')),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}