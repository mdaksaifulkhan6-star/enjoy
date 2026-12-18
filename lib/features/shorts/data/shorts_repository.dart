import 'dart:async';
import '../../video/data/video_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ShortsRepository {
  ShortsRepository._();
  static final _db = Supabase.instance.client;

  /// ✅ Vertical swipe feed — Timer-based fetch (realtime stream publish
  ///    না থাকলেও data আসবে — আগের চির-লোডিং-এর সমাধান)
  static Stream<List<Video>> shortsFeed() {
    Future<List<Video>> fetch() async {
      Set<String> boosted = {};
      try {
        final rows = await _db.rpc('active_boosted_video_ids');
        boosted = (rows as List).map((e) => e.toString()).toSet();
      } catch (_) {}
      final rows = await _db
          .from('videos')
          .select()
          .eq('is_short', true)
          .eq('privacy', 'public')
          .eq('status', 'published')
          .order('created_at', ascending: false)
          .limit(50);
      final list =
          (rows as List).map((x) => Video.fromMap(x)).toList();
      // 🚀 Active boost থাকা short সবার আগে
      list.sort((a, b) {
        final ab = boosted.contains(a.id) ? 0 : 1;
        final bb = boosted.contains(b.id) ? 0 : 1;
        return ab.compareTo(bb);
      });
      return list;
    }

    Timer? timer;
    late StreamController<List<Video>> controller;
    controller = StreamController<List<Video>>(
      onListen: () async {
        try {
          controller.add(await fetch());
        } catch (_) {}
        timer = Timer.periodic(const Duration(seconds: 4), (_) async {
          if (controller.isClosed) return;
          try {
            controller.add(await fetch());
          } catch (_) {}
        });
      },
      onCancel: () => timer?.cancel(),
    );
    return controller.stream;
  }
}