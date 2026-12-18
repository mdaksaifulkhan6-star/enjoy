import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../feed/data/post_repository.dart';
import '../../video/data/video_repository.dart';
import '../data/channel_repository.dart';

/// Channel Analytics — প্ল্যান অনুযায়ী:
/// • Content Performance (মোট views/watch time/likes/comments/shares)
/// • Shorts View Count (প্রতিটা short-এর views)
/// • Posts Performance
class ChannelAnalyticsScreen extends StatelessWidget {
  final Channel channel;
  const ChannelAnalyticsScreen({super.key, required this.channel});

  Future<Map<String, dynamic>> _fetch() async {
    final db = Supabase.instance.client;
    final vRows = await db
        .from('videos')
        .select()
        .eq('author_id', channel.ownerId);
    final videos = (vRows as List)
        .map((x) => Video.fromMap(x))
        .toList();
    final posts = await PostRepository.feedStream().first
        .then((l) => l.where((p) => p.authorId == channel.ownerId).toList());

    final views = videos.fold<int>(0, (s, v) => s + v.views);
    final watchSec =
        videos.fold<int>(0, (s, v) => s + v.watchSeconds);
    final likes = videos.fold<int>(0, (s, v) => s + v.likeCount) +
        posts.fold<int>(0, (s, p) => s + p.likeCount);
    final comments = videos.fold<int>(0, (s, v) => s + v.commentCount) +
        posts.fold<int>(0, (s, p) => s + p.commentCount);
    final shares = videos.fold<int>(0, (s, v) => s + v.shareCount) +
        posts.fold<int>(0, (s, p) => s + p.shareCount);
    final shorts = videos.where((v) => v.isShort).toList()
      ..sort((a, b) => b.views.compareTo(a.views));

    return {
      'views': views,
      'watch_hours': (watchSec / 3600).toStringAsFixed(1),
      'likes': likes,
      'comments': comments,
      'shares': shares,
      'shorts': shorts,
      'posts': posts,
    };
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${channel.name} — Analytics')),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _fetch(),
          builder: (context, snap) {
            if (!snap.hasData) return AppStates.loading();
            final d = snap.data!;
            final shorts = d['shorts'] as List<Video>;
            final posts = d['posts'] as List<Post>;
            return ListView(padding: const EdgeInsets.all(16), children: [
              // ── Content Performance সারসংক্ষেপ ──
              Row(children: [
                _statCard('Views', '${d['views']}'),
                _statCard('Watch (h)', '${d['watch_hours']}'),
                _statCard('❤️', '${d['likes']}'),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                _statCard('Comments', '${d['comments']}'),
                _statCard('Shares', '${d['shares']}'),
                _statCard('Content',
                    '${shorts.length + posts.length}'),
              ]),
              const Divider(height: 32),

              // ── Shorts View Count ──
              const Text('🩳 Shorts — View Count',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 8),
              if (shorts.isEmpty)
                const Text('কোনো Shorts নেই')
              else
                for (final s in shorts)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.play_circle_outline,
                        color: AppColors.primary),
                    title: Text(s.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Text('${s.views} views',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700)),
                  ),
              const Divider(height: 32),

              // ── Posts Performance ──
              const Text('📝 Posts — Performance',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 8),
              if (posts.isEmpty)
                const Text('কোনো Post নেই')
              else
                for (final p in posts)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.article_outlined,
                        color: AppColors.secondary),
                    title: Text((p.text ?? '').isEmpty
                        ? '(ছবির পোস্ট)'
                        : (p.text!).split('\n').first),
                    subtitle: Text(
                        '❤️ ${p.likeCount} • 💬 ${p.commentCount} • ↗ ${p.shareCount}'),
                  ),
            ]);
          },
        ),
      );

  Widget _statCard(String label, String value) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900)),
              Text(label,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
          ),
        ),
      );
}