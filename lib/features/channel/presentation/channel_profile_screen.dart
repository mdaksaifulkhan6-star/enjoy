import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../feed/data/post_repository.dart';
import '../../feed/presentation/post_card.dart';
import '../../fnf/data/fnf_repository.dart';
import '../../fnf/presentation/user_profile_screen.dart';
import '../../video/data/video_repository.dart';
import '../../video/presentation/video_player_screen.dart';
import '../data/channel_repository.dart';
import 'channel_analytics_screen.dart';
import 'edit_channel_screen.dart';

/// Channel Profile — প্ল্যান অনুযায়ী:
/// Header (ফটো/নাম/handle/FNF Count/Content Count) • Analytics + Edit (owner)
/// Shorts / Posts ট্যাব • Latest/Popular/Oldest • থাম্বনেইল গ্রিড
/// Subscribe নেই — Channel Relationship = FNF
class ChannelProfileScreen extends StatefulWidget {
  final Channel channel;
  const ChannelProfileScreen({super.key, required this.channel});

  @override
  State<ChannelProfileScreen> createState() => _ChannelProfileScreenState();
}

class _ChannelProfileScreenState extends State<ChannelProfileScreen> {
  String _relation = 'none';
  int _fnfCount = 0;
  int _contentCount = 0;
  String _sort = 'latest';
  int _tick = 0;

  bool get _isOwner =>
      widget.channel.ownerId ==
      Supabase.instance.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await FnfRepository.relationshipWith(widget.channel.ownerId);
    final c = await FnfRepository.friendCount();
    // Content count: shorts + videos + posts (মালিকের)
    var count = 0;
    try {
      final v = await Supabase.instance.client
          .from('videos')
          .select('id')
          .eq('author_id', widget.channel.ownerId);
      count += (v as List).length;
    } catch (_) {}
    try {
      final p = await Supabase.instance.client
          .from('posts')
          .select('id')
          .eq('author_id', widget.channel.ownerId);
      count += (p as List).length;
    } catch (_) {}
    if (mounted) {
      setState(() {
        _relation = r;
        _fnfCount = c;
        _contentCount = count;
      });
    }
  }

  // ── ডেটা fetch ──
  Future<List<Video>> _fetchVideos(bool isShort) async {
    final rows = await Supabase.instance.client
        .from('videos')
        .select()
        .eq('author_id', widget.channel.ownerId)
        .eq('is_short', isShort)
        .eq('privacy', 'public')
        .eq('status', 'published')
        .order('created_at', ascending: false)
        .limit(60);
    return (rows as List).map((x) => Video.fromMap(x)).toList();
  }

  Future<List<Post>> _fetchPosts() async {
    final all = await PostRepository.feedStream().first;
    return all.where((p) => p.authorId == widget.channel.ownerId).toList();
  }

  void _applySort(List list, int Function(dynamic) views) {
    switch (_sort) {
      case 'popular':
        list.sort((a, b) => views(b).compareTo(views(a)));
        break;
      case 'oldest':
        list.sort((a, b) => (a as dynamic).createdAt
            .compareTo((b as dynamic).createdAt));
        break;
      default: // latest
        list.sort((a, b) => (b as dynamic).createdAt
            .compareTo((a as dynamic).createdAt));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.channel;
    return Scaffold(
      body: DefaultTabController(
        length: 2,
        child: NestedScrollView(
          headerSliverBuilder: (_, __) => [
            SliverAppBar(
              pinned: true,
              title: Row(children: [
                Flexible(
                    child: Text(c.name, overflow: TextOverflow.ellipsis)),
                if (c.verified) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.verified, size: 18, color: Colors.white),
                ],
              ]),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  // ── Channel Header (প্ল্যান 03-A) ──
                  CircleAvatar(
                    radius: 44,
                    backgroundImage: c.avatarUrl != null
                        ? CachedNetworkImageProvider(c.avatarUrl!)
                        : null,
                    child: c.avatarUrl == null
                        ? const Icon(Icons.tv, size: 44)
                        : null,
                  ),
                  const SizedBox(height: 10),
                  Text(c.name,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  Text('@${c.handle}',
                      style: TextStyle(color: Colors.grey.shade600)),
                  const SizedBox(height: 8),
                  // FNF Count + Content Count
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _CountChip(
                        icon: Icons.group_outlined, label: 'FNF $_fnfCount'),
                    const SizedBox(width: 12),
                    _CountChip(
                        icon: Icons.video_library_outlined,
                        label: '$_contentCount কনটেন্ট'),
                  ]),
                  const SizedBox(height: 14),

                  // ── Channel Owner Actions (প্ল্যান 03-B) ──
                  if (_isOwner) ...[
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => ChannelAnalyticsScreen(
                                      channel: c))),
                          icon: const Icon(Icons.bar_chart, size: 20),
                          label: const Text('Analytics'),
                          style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(24))),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () async {
                            await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        EditChannelScreen(channel: c)));
                            setState(() => _tick++);
                            _load();
                          },
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          label: const Text('Edit Channel'),
                          style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(24))),
                        ),
                      ),
                    ]),
                  ] else ...[
                    // অন্য ইউজার — FNF রিলেশন (প্ল্যান 08)
                    _relation == 'accepted'
                        ? FilledButton.tonalIcon(
                            onPressed: () async {
                              await FnfRepository.removeFriend(c.ownerId);
                              _load();
                            },
                            icon: const Icon(Icons.how_to_reg),
                            label: const Text('FNF ✓'))
                        : FilledButton.icon(
                            onPressed: _relation.startsWith('pending')
                                ? null
                                : () async {
                                    await FnfRepository.sendRequest(
                                        c.ownerId);
                                    _load();
                                  },
                            icon: const Icon(Icons.person_add_alt),
                            label: Text(_relation == 'pending_sent'
                                ? 'রিকোয়েস্ট পাঠানো হয়েছে'
                                : 'FNF করুন'),
                          ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => UserProfileScreen(
                                  user: FnfUser(
                                      id: c.ownerId,
                                      name: c.name,
                                      avatar: c.avatarUrl)))),
                      icon: const Icon(Icons.person_outline, size: 18),
                      label: const Text('মালিকের প্রোফাইল'),
                    ),
                  ],
                  if (c.description != null) ...[
                    const SizedBox(height: 6),
                    Text(c.description!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13)),
                  ],
                ]),
              ),
            ),
            // ── Content Tabs (প্ল্যান 04) ──
            const SliverToBoxAdapter(
              child: TabBar(tabs: [
                Tab(text: 'Shorts'),
                Tab(text: 'Posts'),
              ]),
            ),
          ],
          body: TabBarView(children: [
            _VideoGrid(
                key: ValueKey('s$_tick$_sort'),
                fetch: () => _fetchVideos(true),
                sort: _sort,
                onSort: (s) => setState(() => _sort = s),
                applySort: _applySort),
            _PostsGrid(
                key: ValueKey('p$_tick$_sort'),
                fetch: _fetchPosts,
                sort: _sort,
                onSort: (s) => setState(() => _sort = s),
                applySort: _applySort),
          ]),
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _CountChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: Colors.grey.shade700),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: Colors.grey.shade700)),
        ]),
      );
}

/// Sort chips (প্ল্যান 05: Latest / Popular / Oldest)
class _SortChips extends StatelessWidget {
  final String sort;
  final ValueChanged<String> onSort;
  const _SortChips({required this.sort, required this.onSort});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final (key, label) in [
              ('latest', 'Latest'),
              ('popular', 'Popular'),
              ('oldest', 'Oldest'),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(label),
                  selected: sort == key,
                  onSelected: (_) => onSort(key),
                ),
              ),
          ],
        ),
      );
}

/// Shorts ট্যাব — থাম্বনেইল গ্রিড + View Count (প্ল্যান 04-A, 06)
class _VideoGrid extends StatelessWidget {
  final Future<List<Video>> Function() fetch;
  final String sort;
  final ValueChanged<String> onSort;
  final void Function(List, int Function(dynamic)) applySort;
  const _VideoGrid(
      {super.key,
      required this.fetch,
      required this.sort,
      required this.onSort,
      required this.applySort});

  @override
  Widget build(BuildContext context) => Column(children: [
        _SortChips(sort: sort, onSort: onSort),
        Expanded(
          child: FutureBuilder<List<Video>>(
            future: fetch(),
            builder: (context, snap) {
              if (snap.hasError) {
                return AppStates.error(
                    message: 'লোড করা যায়নি',
                    onRetry: () => (context as Element).markNeedsBuild());
              }
              if (!snap.hasData) return AppStates.loading();
              final list = List<Video>.from(snap.data!);
              if (list.isEmpty) {
                return AppStates.empty(
                    title: 'কোনো Shorts নেই', icon: Icons.play_circle_outline);
              }
              applySort(list, (v) => (v as Video).views);
              return GridView.builder(
                padding: const EdgeInsets.all(2),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 2,
                        crossAxisSpacing: 2,
                        childAspectRatio: 0.72),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final v = list[i];
                  return GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => VideoPlayerScreen(video: v))),
                    child: Stack(fit: StackFit.expand, children: [
                      v.thumbnailUrl != null
                          ? CachedNetworkImage(
                              imageUrl: v.thumbnailUrl!, fit: BoxFit.cover)
                          : Container(color: Colors.grey.shade300),
                      if (v.thumbnailUrl == null)
                        const Center(
                            child: Icon(Icons.play_circle_outline,
                                size: 32, color: Colors.white70)),
                      // View count (যেখানে প্রযোজ্য)
                      Positioned(
                        left: 4,
                        bottom: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('${v.views} views',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10)),
                        ),
                      ),
                    ]),
                  );
                },
              );
            },
          ),
        ),
      ]);
}

/// Posts ট্যাব — থাম্বনেইল গ্রিড (প্ল্যান 04-B, 06)
class _PostsGrid extends StatelessWidget {
  final Future<List<Post>> Function() fetch;
  final String sort;
  final ValueChanged<String> onSort;
  final void Function(List, int Function(dynamic)) applySort;
  const _PostsGrid(
      {super.key,
      required this.fetch,
      required this.sort,
      required this.onSort,
      required this.applySort});

  @override
  Widget build(BuildContext context) => Column(children: [
        _SortChips(sort: sort, onSort: onSort),
        Expanded(
          child: FutureBuilder<List<Post>>(
            future: fetch(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: Text('লোড করা যায়নি'));
              }
              if (!snap.hasData) return AppStates.loading();
              final list = List<Post>.from(snap.data!);
              if (list.isEmpty) {
                return AppStates.empty(
                    title: 'কোনো Post নেই', icon: Icons.article_outlined);
              }
              applySort(list, (p) => (p as Post).likeCount);
              return GridView.builder(
                padding: const EdgeInsets.all(2),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 2,
                        crossAxisSpacing: 2,
                        childAspectRatio: 0.72),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final p = list[i];
                  final img = p.mediaUrls.isNotEmpty ? p.mediaUrls.first : null;
                  return GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                Scaffold(body: PostCard(post: p)))),
                    child: Stack(fit: StackFit.expand, children: [
                      if (img != null)
                        CachedNetworkImage(imageUrl: img, fit: BoxFit.cover)
                      else
                        Container(
                          color: Colors.grey.shade200,
                          padding: const EdgeInsets.all(6),
                          child: Text(p.text ?? '',
                              maxLines: 6,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10)),
                        ),
                      // Performance count overlay
                      Positioned(
                        left: 4,
                        bottom: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('❤️ ${p.likeCount}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10)),
                        ),
                      ),
                    ]),
                  );
                },
              );
            },
          ),
        ),
      ]);
}