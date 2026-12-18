import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../ai/data/ai_service.dart';
import '../../feed/presentation/create_post_screen.dart';
import '../../video/data/video_repository.dart';
import '../../video/presentation/upload_video_screen.dart';
import '../data/channel_repository.dart';

/// ✅ চ্যানেল কনটেন্ট ম্যানেজার — ভিডিও/অডিও/ছবি পোস্ট + পরে এডিট + AI সাহায্য
/// (অডিও = mp3 আপলোড করে ক্যাটাগরি 'অডিও' — ভিডিও প্লেয়ারে শোনা যায়)
class ChannelContentScreen extends StatefulWidget {
  final Channel channel;
  const ChannelContentScreen({super.key, required this.channel});

  @override
  State<ChannelContentScreen> createState() => _ChannelContentScreenState();
}

class _ChannelContentScreenState extends State<ChannelContentScreen> {
  Future<void> _editVideo(Video v) async {
    final titleCtrl = TextEditingController(text: v.title);
    final descCtrl = TextEditingController(text: v.description ?? '');
    final tagsCtrl = TextEditingController(text: v.tags.join(' '));
    String privacy = v.privacy;
    bool borrow = v.borrowEligible;
    bool aiBusy = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('ভিডিও এডিট করুন ✏️'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: titleCtrl,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'টাইটেল *')),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: descCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(labelText: 'বিবরণ'))),
                // ★ AI ক্যাপশন সাহায্য
                IconButton(
                  tooltip: '✨ AI ক্যাপশন',
                  icon: aiBusy
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.auto_awesome,
                          color: AppColors.accent),
                  onPressed: aiBusy
                      ? null
                      : () async {
                          setD(() => aiBusy = true);
                          final caption = await AiService.chat(
                              'ভিডিও টাইটেল: "${titleCtrl.text}" — '
                              'এর জন্য ২ লাইনের আকর্ষণীয় বিবরণ + ৫টা hashtag বাংলায় লিখো');
                          if (ctx.mounted) {
                            descCtrl.text = caption.replaceAll('\n', ' ');
                            setD(() => aiBusy = false);
                          }
                        },
                ),
              ]),
              TextField(
                  controller: tagsCtrl,
                  decoration: const InputDecoration(
                      labelText: 'ট্যাগস (স্পেস দিয়ে)')),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'public', label: Text('Public')),
                  ButtonSegment(value: 'friends', label: Text('FNF')),
                  ButtonSegment(value: 'private', label: Text('Private')),
                ],
                selected: {privacy},
                onSelectionChanged: (s) => setD(() => privacy = s.first),
              ),
              SwitchListTile(
                dense: true,
                title: const Text('🔄 Life-Borrow Eligible'),
                value: borrow,
                onChanged: (x) => setD(() => borrow = x),
              ),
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

    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await VideoRepository.updateVideo(
        v.id,
        title: titleCtrl.text.trim(),
        description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
        tags: tagsCtrl.text.split(' ').where((t) => t.isNotEmpty).toList(),
        privacy: privacy,
        borrowEligible: borrow,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ ভিডিও আপডেট হয়েছে')));
        setState(() {});
      }
    }
  }

  Future<void> _deleteVideo(Video v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ভিডিও মুছবেন?'),
        content: Text('"${v.title}" চিরতরে মুছে যাবে'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('বাতিল')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('মুছুন')),
        ],
      ),
    );
    if (ok == true) {
      await VideoRepository.deleteVideo(v.id);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${widget.channel.name} — কনটেন্ট')),
        body: Column(children: [
          // ── নতুন কনটেন্ট পোস্ট ──
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const UploadVideoScreen())),
                  icon: const Icon(Icons.videocam),
                  label: const Text('ভিডিও', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const UploadVideoScreen(asShort: true))),
                  icon: const Icon(Icons.music_note),
                  label: const Text('অডিও/শর্ট', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const CreatePostScreen())),
                  icon: const Icon(Icons.photo),
                  label: const Text('ছবি পোস্ট', style: TextStyle(fontSize: 12)),
                ),
              ),
            ]),
          ),
          // ── আমার কনটেন্ট (এডিট/ডিলিট সহ) ──
          Expanded(
            child: StreamBuilder<List<Video>>(
              stream: VideoRepository.myVideos(),
              builder: (context, snap) {
                if (!snap.hasData) return AppStates.loading();
                if (snap.data!.isEmpty) {
                  return AppStates.empty(
                      title: 'কোনো কনটেন্ট নেই',
                      subtitle: 'উপরের বাটনে চেপে প্রথমটা পোস্ট করুন!',
                      icon: Icons.video_library_outlined);
                }
                return ListView.builder(
                  itemCount: snap.data!.length,
                  itemBuilder: (_, i) {
                    final v = snap.data![i];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      child: ListTile(
                        leading: v.thumbnailUrl != null
                            ? Image.network(v.thumbnailUrl!,
                                width: 64, height: 48, fit: BoxFit.cover)
                            : const Icon(Icons.play_circle_outline, size: 36),
                        title: Text(v.title,
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: Text(
                            '${v.isShort ? "শর্ট" : v.category ?? "ভিডিও"} • ${v.views} ভিউ • ${v.likeCount} লাইক'),
                        trailing: Row(
                            mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            tooltip: 'এডিট',
                            icon: const Icon(Icons.edit_outlined,
                                size: 20, color: AppColors.primary),
                            onPressed: () => _editVideo(v),
                          ),
                          IconButton(
                            tooltip: 'মুছুন',
                            icon: const Icon(Icons.delete_outline,
                                size: 20, color: Colors.red),
                            onPressed: () => _deleteVideo(v),
                          ),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      );
}