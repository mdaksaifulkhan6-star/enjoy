import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../data/channel_repository.dart';

/// চ্যানেল এডিটিং — নাম • বিবরণ • জিমেল এড • ছবি • ব্যানার
class EditChannelScreen extends StatefulWidget {
  final Channel channel;
  const EditChannelScreen({super.key, required this.channel});

  @override
  State<EditChannelScreen> createState() => _EditChannelScreenState();
}

class _EditChannelScreenState extends State<EditChannelScreen> {
  late final _nameCtrl = TextEditingController(text: widget.channel.name);
  late final _descCtrl =
      TextEditingController(text: widget.channel.description ?? '');
  late final _emailCtrl =
      TextEditingController(text: widget.channel.email ?? '');
  final _picker = ImagePicker();
  String? _avatarUrl, _bannerUrl;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final img = await _picker.pickImage(
        source: ImageSource.gallery, maxWidth: 800);
    if (img == null) return;
    final url = await ChannelRepository.uploadAvatarBytes(
        await img.readAsBytes(), widget.channel.id);
    setState(() => _avatarUrl = url);
  }

  Future<void> _pickBanner() async {
    final img = await _picker.pickImage(
        source: ImageSource.gallery, maxWidth: 1600);
    if (img == null) return;
    final url = await ChannelRepository.uploadBannerBytes(
        await img.readAsBytes(), widget.channel.id);
    setState(() => _bannerUrl = url);
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await ChannelRepository.updateChannel(
        widget.channel.id,
        name: _nameCtrl.text.trim(),
        description:
            _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        avatarUrl: _avatarUrl,
        bannerUrl: _bannerUrl,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ চ্যানেল আপডেট হয়েছে')));
        Navigator.pop(context, true);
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

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('চ্যানেল এডিট করুন ✏️')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Center(
            child: Stack(children: [
              CircleAvatar(
                radius: 48,
                backgroundImage: _avatarUrl != null
                    ? NetworkImage(_avatarUrl!)
                    : (widget.channel.avatarUrl != null
                        ? NetworkImage(widget.channel.avatarUrl!)
                        : null),
                child: (_avatarUrl == null && widget.channel.avatarUrl == null)
                    ? const Icon(Icons.tv, size: 40)
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primary,
                  child: IconButton(
                    icon: const Icon(Icons.photo_camera,
                        size: 18, color: Colors.white),
                    onPressed: _pickAvatar,
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Center(
              child: Text('@${widget.channel.handle}',
                  style: const TextStyle(color: Colors.grey))),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            maxLength: 60,
            decoration: const InputDecoration(labelText: 'চ্যানেলের নাম *'),
          ),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'বিবরণ'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
                labelText: 'জিমেল / ইমেইল (যোগাযোগের জন্য)'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickBanner,
            icon: const Icon(Icons.wallpaper),
            label: Text(_bannerUrl != null || widget.channel.bannerUrl != null
                ? '✅ ব্যানার সেট আছে — বদলাতে চাপুন'
                : 'ব্যানার ছবি বাছুন (ঐচ্ছিক)'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save),
            label: Text(_saving ? 'সেভ হচ্ছে…' : 'সেভ করুন'),
          ),
        ]),
      );
}