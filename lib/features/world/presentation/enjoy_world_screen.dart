import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';

class _Player {
  final String key;
  String name;
  double x, y;
  _Player(this.key, this.name, this.x, this.y);
}

class _Bubble {
  final String name, text;
  final double x, y;
  final DateTime at;
  _Bubble(this.name, this.text, this.x, this.y, this.at);
  bool get alive => DateTime.now().difference(at).inSeconds < 6;
}

/// ENJOY World 2.0 — seeded value-noise terrain:
/// পানি/বালি/ঘাস/বন/পাথর • সাইন-রোড • বাড়ি/গাছ/ফুল • দিন-রাত • আবহাওয়া
class EnjoyWorldScreen extends StatefulWidget {
  const EnjoyWorldScreen({super.key});

  @override
  State<EnjoyWorldScreen> createState() => _EnjoyWorldScreenState();
}

class _EnjoyWorldScreenState extends State<EnjoyWorldScreen> {
  static const _worldW = 128.0, _worldH = 128.0;
  final _me = _Player('me', 'Me', 64, 64);
  final Map<String, _Player> _others = {};
  final List<_Bubble> _bubbles = [];
  RealtimeChannel? _channel;
  Timer? _animTimer, _weatherTimer;
  double _anim = 0;
  String? _weather; // rain | snow | null
  final _chatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _connect();
    _animTimer = Timer.periodic(const Duration(milliseconds: 100),
        (_) => setState(() => _anim += 0.15));
    _weatherTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      if (mounted) {
        setState(() =>
            _weather = ['rain', 'snow', null][Random().nextInt(3)]);
      }
    });
  }

  Future<void> _connect() async {
    final db = Supabase.instance.client;
    final myName =
        db.auth.currentUser?.userMetadata?['full_name']?.toString() ??
            'Player';
    _me.name = myName;
    _channel = db.channel('enjoy-world-v2')
      ..onPresenceSync((_) => _syncPresence())
      ..onBroadcast(event: 'chat', callback: (payload) {
        _bubbles.add(_Bubble(
            payload['name']?.toString() ?? '',
            payload['text']?.toString() ?? '',
            (payload['x'] as num?)?.toDouble() ?? 64,
            (payload['y'] as num?)?.toDouble() ?? 64,
            DateTime.now()));
        if (mounted) setState(() {});
      })
      ..subscribe((status, [_]) async {
        if (status == RealtimeSubscribeStatus.subscribed) {
          await _channel?.track({'name': myName, 'x': _me.x, 'y': _me.y});
        }
      });
  }

  // ⭐ FIX: explicit `dynamic` — promotion/dead-code conflict সম্পূর্ণ দূর।
  //    Map.from() দিয়ে non-null copy নিই, তারপর entries নিশ্চিন্তে ব্যবহার করি।
  void _syncPresence() {
    final dynamic raw = _channel?.presenceState();
    _others.clear();
    if (raw is Map) {
      final map = Map<dynamic, dynamic>.from(raw);
      for (final entry in map.entries) {
        final dynamic presences = entry.value;
        if (presences is List) {
          for (final dynamic p in presences) {
            if (p is Map) {
              final dynamic inner = p['presence'];
              final dynamic data = inner is Map ? inner : p;
              final name = data['name']?.toString();
              if (name != null) {
                _others[entry.key.toString()] = _Player(
                  entry.key.toString(),
                  name,
                  (data['x'] as num?)?.toDouble() ?? 64,
                  (data['y'] as num?)?.toDouble() ?? 64,
                );
              }
            }
          }
        }
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _move(double dx, double dy) async {
    setState(() {
      _me.x = (_me.x + dx).clamp(4, _worldW - 4);
      _me.y = (_me.y + dy).clamp(4, _worldH - 4);
    });
    await _channel?.track({'name': _me.name, 'x': _me.x, 'y': _me.y});
  }

  Future<void> _sendChat() async {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    _chatCtrl.clear();
    _bubbles.add(_Bubble(_me.name, text, _me.x, _me.y, DateTime.now()));
    await _channel?.sendBroadcastMessage(event: 'chat', payload: {
      'name': _me.name,
      'text': text,
      'x': _me.x,
      'y': _me.y
    });
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    _animTimer?.cancel();
    _weatherTimer?.cancel();
    _chatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final isNight = hour < 6 || hour >= 18;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isNight
                ? const [Color(0xFF0B1026), Color(0xFF141C3A)]
                : const [Color(0xFF87CEEB), Color(0xFFB7E4F0)],
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(isNight ? '🌙 Night' : '☀️ Day',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white70)),
            ),
            Expanded(
              child: GestureDetector(
                onPanUpdate: (d) => _move(d.delta.dx / 16, d.delta.dy / 16),
                onTapDown: (d) {
                  final size = context.size!;
                  _move((d.localPosition.dx - size.width / 2) / 28,
                      (d.localPosition.dy - size.height / 2) / 28);
                },
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _WorldPainter(
                      me: _me,
                      others: _others.values.toList(),
                      bubbles: _bubbles,
                      night: isNight,
                      weather: _weather,
                      anim: _anim),
                ),
              ),
            ),
            Container(
              color: Colors.black54,
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Row(children: [
                Text('🌐 Online: ${_others.length + 1}',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 12)),
                const Spacer(),
                for (final (icon, dx, dy) in [
                  (Icons.arrow_upward, 0.0, -1.0),
                  (Icons.arrow_downward, 0.0, 1.0),
                  (Icons.arrow_back, -1.0, 0.0),
                  (Icons.arrow_forward, 1.0, 0.0),
                ])
                  IconButton(
                    icon: Icon(icon, color: Colors.white, size: 20),
                    onPressed: () => _move(dx * 1.6, dy * 1.6),
                  ),
              ]),
            ),
            Container(
              color: Colors.black87,
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _chatCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                        hintText: 'World chat…',
                        hintStyle: TextStyle(color: Colors.white38),
                        isDense: true,
                        border: InputBorder.none),
                    onSubmitted: (_) => _sendChat(),
                  ),
                ),
                IconButton(
                    icon: const Icon(Icons.send, color: AppColors.primary),
                    onPressed: _sendChat),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ═══ Seeded value-noise terrain ═══
double _hash(int x, int y) {
  var h = x * 374761393 + y * 668265263;
  h = (h ^ (h >> 13)) * 1274126177;
  return ((h ^ (h >> 16)) & 0xFFFFFF) / 16777216.0;
}

double _sm(double t) => t * t * (3 - 2 * t);

double _noise(double x, double y) {
  final xi = x.floor(), yi = y.floor();
  final xf = x - xi, yf = y - yi;
  final a = _hash(xi, yi), b = _hash(xi + 1, yi);
  final c = _hash(xi, yi + 1), d = _hash(xi + 1, yi + 1);
  final u = _sm(xf), v = _sm(yf);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}

double _roadY(double x) => 64 + 10 * sin(x * 0.15);

int _chan(double v) => (v * 255).round().clamp(0, 255);

class _WorldPainter extends CustomPainter {
  final _Player me;
  final List<_Player> others;
  final List<_Bubble> bubbles;
  final bool night;
  final String? weather;
  final double anim;

  _WorldPainter(
      {required this.me,
      required this.others,
      required this.bubbles,
      required this.night,
      this.weather,
      required this.anim});

  Color _terrainColor(double e, double m) {
    if (e < 0.30) return const Color(0xFF1A5276); // গভীর পানি
    if (e < 0.36) return const Color(0xFF2E86C1); // পানি
    if (e < 0.40) return const Color(0xFFE8DAAB); // বালি
    if (e > 0.75) return const Color(0xFF7F8C8D); // পাথর
    if (m > 0.60) return const Color(0xFF1E6B34); // বন
    return const Color(0xFF4CAF50); // ঘাস
  }

  // ⭐ FIX: ব্যবহৃত হয় না এমন local function বাদ; নতুন .r/.g/.b API
  Color _nightify(Color c) => Color.fromARGB(
      255, _chan(c.r * 0.35), _chan(c.g * 0.35), _chan(c.b * 0.5));

  @override
  void paint(Canvas canvas, Size size) {
    final tile = size.width / 14;
    final ox = size.width / 2 - me.x * tile;
    final oy = size.height / 2 - me.y * tile;

    final gx0 = (me.x - 9).floor(), gx1 = (me.x + 9).ceil();
    final gy0 = (me.y - 14).floor(), gy1 = (me.y + 14).ceil();

    for (var wy = gy0; wy <= gy1; wy++) {
      for (var wx = gx0; wx <= gx1; wx++) {
        final e = _noise(wx * 0.09, wy * 0.09);
        final m = _noise(wx * 0.06 + 50, wy * 0.06 + 50);
        final isRoad = (wy - _roadY(wx.toDouble())).abs() < 0.7;

        var color =
            isRoad ? const Color(0xFF5D6D7E) : _terrainColor(e, m);
        if (!isRoad && e >= 0.30 && e < 0.36) {
          final shimmer = 0.06 * sin(anim + wx * 0.7 + wy * 0.5);
          color = Color.fromARGB(
              255,
              _chan(color.r * (1 + shimmer)),
              _chan(color.g * (1 + shimmer)),
              _chan(color.b));
        }
        if (night) color = _nightify(color);

        canvas.drawRect(
            Rect.fromLTWH(
                ox + wx * tile, oy + wy * tile, tile - 0.5, tile - 0.5),
            Paint()..color = color);

        final h = _hash(wx, wy);
        String? deco;
        if (!isRoad) {
          if (e > 0.40 && e <= 0.75 && m > 0.60 && h > 0.90) {
            deco = '🌲';
          } else if (e > 0.75 && h > 0.88) {
            deco = '⛰️';
          } else if (e >= 0.40 && e < 0.42 && h > 0.94) {
            deco = '🌸';
          } else if (e < 0.30 && h > 0.965) {
            deco = '🐟';
          } else if (e >= 0.36 && e < 0.40 && h > 0.96) {
            deco = '🐚';
          }
        } else if (h > 0.975) {
          deco = '🏠';
        }
        if (deco != null) {
          final tp = TextPainter(
              text: TextSpan(
                  text: deco, style: TextStyle(fontSize: tile * 0.75)),
              textDirection: TextDirection.ltr)
            ..layout();
          tp.paint(
              canvas, Offset(ox + wx * tile + tile * 0.1, oy + wy * tile));
        }
      }
    }

    for (final p in others) {
      _drawPlayer(canvas, ox + p.x * tile, oy + p.y * tile, tile,
          p.name, false);
    }
    _drawPlayer(
        canvas, ox + me.x * tile, oy + me.y * tile, tile, me.name, true);

    for (final b in bubbles.where((b) => b.alive)) {
      final cx = ox + b.x * tile, cy = oy + b.y * tile - tile * 1.5;
      final tp = TextPainter(
          text: TextSpan(
              text: '${b.name}: ${b.text}',
              style: const TextStyle(fontSize: 11, color: Colors.white)),
          textDirection: TextDirection.ltr)
        ..layout(maxWidth: size.width * 0.5);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(cx - tp.width / 2 - 6, cy - 4,
                  tp.width + 12, tp.height + 8),
              const Radius.circular(8)),
          Paint()..color = Colors.black.withValues(alpha: 0.75));
      tp.paint(canvas, Offset(cx - tp.width / 2, cy));
    }

    if (weather != null) {
      final wr = Random(7);
      for (var i = 0; i < 90; i++) {
        final px = wr.nextDouble() * size.width;
        final base = wr.nextDouble() * size.height;
        final py = (base + anim * 60) % size.height;
        canvas.drawCircle(
            Offset(px, py),
            weather == 'rain' ? 1.2 : 2.4,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.45));
      }
    }

    if (night) {
      canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..color = Colors.indigo.withValues(alpha: 0.30));
    }
  }

  void _drawPlayer(Canvas canvas, double cx, double cy, double tile,
      String name, bool isMe) {
    canvas.drawCircle(Offset(cx + tile / 2, cy + tile / 2), tile * 0.62,
        Paint()..color = Colors.black26);
    final tp = TextPainter(
        text: TextSpan(
            text: isMe ? '😀' : '🙂',
            style: TextStyle(fontSize: tile * 0.8)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas,
        Offset(cx + tile / 2 - tp.width / 2, cy + tile / 2 - tp.height / 2));
    final nameTp = TextPainter(
        text: TextSpan(
            text: name,
            style: const TextStyle(
                fontSize: 10,
                color: Colors.white,
                fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr)
      ..layout();
    nameTp.paint(canvas,
        Offset(cx + tile / 2 - nameTp.width / 2, cy - tile * 0.3));
  }

  @override
  bool shouldRepaint(covariant _WorldPainter old) => true;
}