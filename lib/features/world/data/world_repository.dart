import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

class WorldScene {
  final String id, creatorId, name;
  final int gridW, gridH, version;
  final List<int> tiles;
  final List<Map<String, dynamic>> objects;
  final bool isPublished;
  const WorldScene({
    required this.id,
    required this.creatorId,
    required this.name,
    this.gridW = 32,
    this.gridH = 32,
    this.version = 1,
    this.tiles = const [],
    this.objects = const [],
    this.isPublished = false,
  });
  factory WorldScene.fromMap(Map<String, dynamic> m) => WorldScene(
        id: m['id'],
        creatorId: m['creator_id'],
        name: m['name'],
        gridW: m['grid_w'] ?? 32,
        gridH: m['grid_h'] ?? 32,
        version: m['version'] ?? 1,
        tiles: (m['tiles'] as List).map((e) => (e as num).toInt()).toList(),
        objects: (m['objects'] as List).cast<Map<String, dynamic>>(),
        isPublished: m['is_published'] ?? false,
      );
}

class WorldRepository {
  WorldRepository._();
  static final _db = Supabase.instance.client;
  static String get _myId => _db.auth.currentUser!.id;

  /// Tiles: 0=grass 1=water 2=sand 3=road 4=forest 5=building
  static const tileEmojis = ['🟩', '🟦', '🟨', '⬛', '🌲', '🏠'];

  static Future<List<WorldScene>> myScenes() async {
    final rows = await _db
        .from('world_scenes')
        .select()
        .eq('creator_id', _myId)
        .order('updated_at', ascending: false);
    return (rows as List)
        .map((r) => WorldScene.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  static Future<WorldScene> save({
    String? sceneId,
    required String name,
    required int gridW,
    required int gridH,
    required List<int> tiles,
    required List<Map<String, dynamic>> objects,
    bool publish = false,
  }) async {
    Map<String, dynamic> row;
    if (sceneId == null) {
      row = await _db.from('world_scenes').insert({
        'creator_id': _myId,
        'name': name,
        'grid_w': gridW,
        'grid_h': gridH,
        'tiles': tiles,
        'objects': objects,
        'is_published': publish,
      }).select().single();
    } else {
      row = await _db.rpc('save_scene', params: {
        'p_scene_id': sceneId,
        'p_name': name,
        'p_tiles': tiles,
        'p_objects': objects,
        'p_publish': publish,
      });
    }
    return WorldScene.fromMap(row);
  }

  static Future<List<Map<String, dynamic>>> assets() async {
    final rows = await _db.from('asset_library').select().order('category');
    return (rows as List).cast<Map<String, dynamic>>();
  }

  /// 🧠 AI-Assisted (seeded procedural terrain — foundation)
  static List<int> aiGenerate(int w, int h, {int seed = 7}) {
    final rnd = Random(seed);
    final tiles = List<int>.filled(w * h, 0);
    final riverX = rnd.nextInt(w);
    for (var y = 0; y < h; y++) {
      final rx = (riverX + sin(y / 3) * 2).round();
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if ((x - rx).abs() <= 0) {
          tiles[i] = 1;
        } else if ((x - rx).abs() == 1) {
          tiles[i] = 2;
        } else if (rnd.nextDouble() < 0.08) {
          tiles[i] = 4;
        } else if (rnd.nextDouble() < 0.02) {
          tiles[i] = 5;
        }
      }
    }
    return tiles;
  }

  /// 🧠🎮 AI Game Creator — বাংলা/English text prompt থেকে scene তৈরি
  /// যেমন: "নদী, পাহাড় ও বন দিয়ে একটা গ্রাম" / "city with road and lake"
  static List<int> aiGenerateFromPrompt(String prompt,
      {int w = 32, int h = 32}) {
    final p = prompt.toLowerCase();
    final rnd = Random(prompt.hashCode);
    final tiles = List<int>.filled(w * h, 0);

    bool has(String bn, String en) => p.contains(bn) || p.contains(en);

    // বেস: মরুভূমি/সৈকত হলে বালি
    if (has('মরু', 'desert') || has('সৈকত', 'beach')) {
      tiles.fillRange(0, tiles.length, 2);
    }

    // পাহাড়/পর্বত — উপরের সারিতে ঘন বন (পাহাড়ি অঞ্চল)
    if (has('পাহাড়', 'mountain') || has('পর্বত', 'hill')) {
      for (var y = 0; y < 5; y++) {
        for (var x = 0; x < w; x++) {
          if (rnd.nextDouble() < 0.8 - y * 0.1) tiles[y * w + x] = 4;
        }
      }
    }

    // নদী — উল্লম্ব ভাঁজ
    if (has('নদী', 'river')) {
      final riverX = rnd.nextInt(w);
      for (var y = 0; y < h; y++) {
        final rx = (riverX + sin(y / 3) * 2).round();
        for (var x = 0; x < w; x++) {
          final i = y * w + x;
          if ((x - rx).abs() <= 0) {
            tiles[i] = 1;
          } else if ((x - rx).abs() == 1 && tiles[i] != 1) {
            tiles[i] = 2; // তীর
          }
        }
      }
    }

    // হ্রদ — মাঝখানে গোলাকার পানি
    if (has('হ্রদ', 'lake')) {
      final cx = w ~/ 2, cy = h ~/ 2, r = 4;
      for (var y = cy - r; y <= cy + r; y++) {
        for (var x = cx - r; x <= cx + r; x++) {
          if (x >= 0 && y >= 0 && x < w && y < h && (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r) {
            tiles[y * w + x] = 1;
          }
        }
      }
    }

    // রাস্তা — মাঝখানে অনুভূমিক রাস্তা
    if (has('রাস্তা', 'road')) {
      final ry = h ~/ 2;
      for (var x = 0; x < w; x++) {
        tiles[ry * w + x] = 3;
      }
    }

    // শহর/গ্রাম — রাস্তার পাশে বাড়ি (না থাকলে স্ক্যাটার)
    if (has('শহর', 'city') || has('গ্রাম', 'village')) {
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = y * w + x;
          if (tiles[i] == 0 && rnd.nextDouble() < 0.12) tiles[i] = 5;
        }
      }
    }

    // বন — ঘন গাছ
    if (has('বন', 'forest') || has('জঙ্গল', 'jungle')) {
      for (var i = 0; i < tiles.length; i++) {
        if (tiles[i] == 0 && rnd.nextDouble() < 0.35) tiles[i] = 4;
      }
    }

    // কিছুই মেলেনি → fallback seeded terrain
    final matched = has('মরু', 'desert') || has('সৈকত', 'beach') ||
        has('পাহাড়', 'mountain') || has('পর্বত', 'hill') ||
        has('নদী', 'river') || has('হ্রদ', 'lake') ||
        has('রাস্তা', 'road') || has('শহর', 'city') ||
        has('গ্রাম', 'village') || has('বন', 'forest') ||
        has('জঙ্গল', 'jungle');
    if (!matched) return aiGenerate(w, h, seed: prompt.hashCode.abs() % 1000);

    // default scatter
    for (var i = 0; i < tiles.length; i++) {
      if (tiles[i] == 0 && rnd.nextDouble() < 0.06) tiles[i] = 4;
    }
    return tiles;
  }
}