import 'package:flutter/material.dart';
import '../../../core/services/admob_service.dart';
import '../../../core/widgets/state_views.dart';
import '../data/post_repository.dart';
import 'post_card.dart'; // ✅ fix: একই ফোল্ডারে আছে (widgets/ না)
import 'create_post_screen.dart';

/// Home Feed: For You (latest) • Trending • Native Ad (ফিডের মাঝে)
/// ⚠️ অ্যাপ ওপেনে কোনো এড নয় — Native শুধু ফিডের মাঝে,
/// Interstitial শুধু deliberate action-এ (frequency ≥5 min, ad_settings থেকে)
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  bool _interstitialArmed = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (_tab.index == 1 &&
          !(_interstitialArmed && _tab.indexIsChanging)) {
        _interstitialArmed = true;
        AdmobService.maybeShowInterstitial();
      }
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverToBoxAdapter(
            child: TabBar(
              controller: _tab,
              tabs: const [
                Tab(text: 'আপনার জন্য'),
                Tab(text: '🔥 ট্রেন্ডিং')
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tab,
          children: [
            // Personalized Feed (latest, realtime) + Native Ad
            StreamBuilder<List<Post>>(
              stream: PostRepository.feedStream(),
              builder: (context, snap) {
                if (!snap.hasData) return AppStates.loading();
                if (snap.data!.isEmpty) {
                  return AppStates.empty(
                      title: 'এখনো কোনো পোস্ট নেই',
                      subtitle: 'প্রথম পোস্টটি করুন!',
                      icon: Icons.dynamic_feed_outlined);
                }
                final native = AdmobService.nativeWidget();
                final posts = snap.data!;
                final itemCount = posts.length +
                    (native != null && posts.length >= 2 ? 1 : 0);
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.builder(
                    itemCount: itemCount,
                    itemBuilder: (_, i) {
                      if (native != null && posts.length >= 2 && i == 2) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          child: native,
                        );
                      }
                      final postIndex =
                          (native != null && posts.length >= 2 && i > 2)
                              ? i - 1
                              : i;
                      return PostCard(post: posts[postIndex]);
                    },
                  ),
                );
              },
            ),
            // Trending
            FutureBuilder<List<Post>>(
              future: PostRepository.trending(),
              builder: (context, snap) {
                if (!snap.hasData) return AppStates.loading();
                if (snap.data!.isEmpty) {
                  return AppStates.empty(title: 'কোনো ট্রেন্ডিং নেই');
                }
                return ListView.builder(
                  itemCount: snap.data!.length,
                  itemBuilder: (_, i) => PostCard(post: snap.data![i]),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreatePostScreen())),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('পোস্ট'),
      ),
    );
  }
}