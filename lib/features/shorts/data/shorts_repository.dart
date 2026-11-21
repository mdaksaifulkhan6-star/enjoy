import '../../video/data/video_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ShortsRepository {
  ShortsRepository._();
  static final _db = Supabase.instance.client;

  /// ✅ Vertical swipe feed — active boost আগে
  static Stream<List<Video>> shortsFeed() {
    return _db
        .from('videos')
        .stream(primaryKey: ['id'])
        .eq('is_short', true)
        .eq('privacy', 'public')
        .eq('status', 'published')
        .order('created_at')
        .asyncMap((r) async {
      Set<String> boosted = {};
      try {
        final rows = await _db.rpc('active_boosted_video_ids');
        boosted = (rows as List).map((e) => e.toString()).toSet();
      } catch (_) {}
      // ✅ cast বাদ (stream rows ইতিমধ্যে Map<String, dynamic>)
      final list = r
          .map((x) => Video.fromMap(x))
          .toList()
          .reversed
          .toList();
      // 🚀 Active boost থাকা short সবার আগে
      list.sort((a, b) {
        final ab = boosted.contains(a.id) ? 0 : 1;
        final bb = boosted.contains(b.id) ? 0 : 1;
        return ab.compareTo(bb);
      });
      return list;
    });
  }
}