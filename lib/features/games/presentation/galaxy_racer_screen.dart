import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/l10n/app_strings.dart';

/// ⭐ Galaxy Racer 3D — আসল 3D perspective projection:
/// গতি ক্রমশ বাড়ে • রিং +২৫ বোনাস • টাওয়ারে ধাক্কা = Game Over • Drag করে চালাও
class GalaxyRacerScreen extends StatefulWidget {
  const GalaxyRacerScreen({super.key});

  @override
  State<GalaxyRacerScreen> createState() => _GalaxyRacerScreenState();
}

class _Obj {
  double x, y, z;
  bool ring;
  bool hit;
  _Obj(this.x, this.y, this.z, this.ring, [this.hit = false]);
}

class _GalaxyRacerScreenState extends State<GalaxyRacerScreen> {
  final _rng = Random();
  Timer? _loop;
  final List<_Obj> _objs = [];
  final List<(double, double)> _stars = [];

  double _px = 0;
  double _speed = 10;
  double _dist = 0;
  int _score = 0;
  int _best = 0;
  bool _over = false;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < 140; i++) {
      _stars.add((_rng.nextDouble() * 2 - 1, _rng.nextDouble()));
    }
    SharedPreferences.getInstance()
        .then((p) => setState(() => _best = p.getInt('best_galaxy') ?? 0));
    _start();
  }

  void _start() {
    _objs.clear();
    _speed = 10;
    _dist = 0;
    _score = 0;
    _px = 0;
    _over = false;
    _loop?.cancel();
    _loop = Timer.periodic(const Duration(milliseconds: 33), (_) => _tick());
  }

  void _tick() {
    if (_over || !mounted) return;
    const dt = 0.033;
    setState(() {
      _speed += dt * 0.5;
      _dist += _speed * dt;
      _score = _dist.floor();

      if (_objs.length < 14 && _rng.nextDouble() < 0.22) {
        final ring = _rng.nextDouble() < 0.35;
        _objs.add(_Obj(
            (_rng.nextDouble() * 4.4) - 2.2,
            _rng.nextDouble() * 1.4 - 0.2,
            60,
            ring));
      }
      for (final o in _objs) {
        o.z -= _speed * dt;
        if (!o.hit && o.z < 1.4 && o.z > 0.4) {
          final dx = (o.x - _px).abs();
          if (o.ring) {
            if (dx < 0.8) {
              o.hit = true;
              _dist += 25;
            }
          } else if (dx < 0.75 && o.y.abs() < 1.1) {
            _crash();
          }
        }
      }
      _objs.removeWhere((o) => o.z < 0.8);
    });
  }

  void _crash() {
    _over = true;
    _loop?.cancel();
    if (_score > _best) {
      _best = _score;
      SharedPreferences.getInstance()
          .then((p) => p.setInt('best_galaxy', _best));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _showOver());
  }

  void _showOver() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('game_over')),
        content: Text(
            '${AppStrings.t('score')}: $_score • ${AppStrings.t('best')}: $_best'),
        actions: [
          FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _start();
              },
              child: Text(AppStrings.t('try_again'))),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _loop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF070B1A),
        body: GestureDetector(
          onPanUpdate: (d) =>
              setState(() => _px = (_px - d.delta.dx / 110).clamp(-2.2, 2.2)),
          child: Stack(fit: StackFit.expand, children: [
            CustomPaint(
              size: Size.infinite,
              painter: _RacerPainter(_objs, _stars, _px, _dist),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _hud(AppStrings.t('score'), '$_score'),
                      _hud(AppStrings.t('best'), '$_best'),
                    ]),
              ),
            ),
            const Positioned(
              bottom: 18, left: 0, right: 0,
              child: Center(
                child: Text('Drag to steer — dodge towers, fly through rings!',
                    style: TextStyle(color: Colors.white54, fontSize: 12)),
              ),
            ),
          ]),
        ),
      );

  Widget _hud(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900)),
        ]),
      );
}

class _RacerPainter extends CustomPainter {
  final List<_Obj> objs;
  final List<(double, double)> stars;
  final double px, dist;

  _RacerPainter(this.objs, this.stars, this.px, this.dist);

  double _s(double z) => 1 / (1 + z * 0.12);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.42;

    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A1040),
              Color(0xFF070B1A),
              Color(0xFF0D1B3D),
            ],
          ).createShader(Offset.zero & size));

    for (var i = 0; i < stars.length; i++) {
      final (sx, sy) = stars[i];
      final tw = 0.5 + 0.5 * sin(dist * 2 + i);
      canvas.drawCircle(
          Offset((sx * 0.5 + 0.5) * size.width, sy * size.height * 0.6),
          1.2 * tw + 0.4,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.3 + 0.6 * tw));
    }

    final gridPaint = Paint()..strokeWidth = 1;
    for (var z = 2.0; z < 60; z += 3) {
      final s = _s(z);
      final y = cy + (size.height - cy) * s;
      canvas.drawLine(
          Offset(0, y), Offset(size.width, y),
          gridPaint
            ..color = const Color(0xFF2DD4BF)
                .withValues(alpha: 0.28 * s));
    }
    for (var gx = -4; gx <= 4; gx++) {
      final nearX = cx + gx * size.width * 0.28;
      final farX = cx + gx * size.width * 0.28 * _s(60);
      canvas.drawLine(
          Offset(nearX, size.height),
          Offset(farX, cy + (size.height - cy) * _s(60)),
          gridPaint
            ..color = const Color(0xFF2DD4BF).withValues(alpha: 0.18));
    }

    final sorted = List<_Obj>.from(objs)
      ..sort((a, b) => b.z.compareTo(a.z));
    for (final o in sorted) {
      final s = _s(o.z);
      final ox = cx + o.x * 120 * s;
      final oy = cy + (size.height - cy) * s - o.y * 90 * s;
      if (o.ring) {
        final r = 46 * s;
        canvas.drawCircle(
            Offset(ox, oy - r * 0.5),
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = (10 * s).clamp(2, 10)
              ..color = o.hit
                  ? Colors.white24
                  : const Color(0xFFFFC400));
      } else {
        final w = 56 * s, h = 110 * s;
        final rect = Rect.fromLTWH(ox - w / 2, oy - h, w, h);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(6 * s)),
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFF5C8A), Color(0xFF7A0E3B)],
              ).createShader(rect));
        canvas.drawRect(
            Rect.fromLTWH(ox - w / 2, oy - h - 8 * s, w, 8 * s),
            Paint()..color = const Color(0xFFFF8FB1));
      }
    }

    final sx = cx + px * 120;
    final sy = size.height * 0.8;
    final flame = 14 + 8 * sin(dist * 10);
    final ship = Path()
      ..moveTo(sx, sy - 26)
      ..lineTo(sx - 20, sy + 14)
      ..lineTo(sx, sy + 4)
      ..lineTo(sx + 20, sy + 14)
      ..close();
    canvas.drawPath(
        ship,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFFC400), Color(0xFFE6007E)],
          ).createShader(Rect.fromLTWH(sx - 20, sy - 26, 40, 40)));
    canvas.drawCircle(
        Offset(sx, sy + 16 + flame / 2),
        5,
        Paint()
          ..color = const Color(0xFF64B5F6).withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(covariant _RacerPainter old) => true;
}