import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';

/// ⭐ 2048 — হাই-প্রোফাইল built-in puzzle (off-line, saved best score)
class Twenty48Screen extends StatefulWidget {
  const Twenty48Screen({super.key});

  @override
  State<Twenty48Screen> createState() => _Twenty48ScreenState();
}

class _Twenty48ScreenState extends State<Twenty48Screen> {
  late List<List<int>> _grid;
  int _score = 0;
  int _best = 0;
  static const _size = 4;

  @override
  void initState() {
    super.initState();
    _newGame();
    SharedPreferences.getInstance()
        .then((p) => setState(() => _best = p.getInt('best_2048') ?? 0));
  }

  void _newGame() {
    _grid = List.generate(_size, (_) => List.filled(_size, 0));
    _score = 0;
    _spawn();
    _spawn();
  }

  void _spawn() {
    final empty = <(int, int)>[];
    for (var r = 0; r < _size; r++) {
      for (var c = 0; c < _size; c++) {
        if (_grid[r][c] == 0) empty.add((r, c));
      }
    }
    if (empty.isEmpty) return;
    final (r, c) = empty[Random().nextInt(empty.length)];
    _grid[r][c] = Random().nextDouble() < 0.9 ? 2 : 4;
  }

  bool _moveLeft() {
    var moved = false;
    for (var r = 0; r < _size; r++) {
      final row = _grid[r].where((v) => v != 0).toList();
      for (var i = 0; i < row.length - 1; i++) {
        if (row[i] == row[i + 1]) {
          row[i] *= 2;
          _score += row[i];
          row.removeAt(i + 1);
        }
      }
      while (row.length < _size) row.add(0);
      if (row.toString() != _grid[r].toString()) moved = true;
      _grid[r] = row;
    }
    return moved;
  }

  List<List<int>> _rotate(List<List<int>> g) => List.generate(
      _size, (c) => List.generate(_size, (r) => g[_size - 1 - r][c]));

  void _swipe(bool left, {int rotations = 0}) {
    setState(() {
      for (var i = 0; i < rotations; i++) {
        _grid = _rotate(_grid);
      }
      final moved = _moveLeft();
      for (var i = 0; i < (4 - rotations) % 4; i++) {
        _grid = _rotate(_grid);
      }
      if (moved) {
        _spawn();
        if (_score > _best) {
          _best = _score;
          SharedPreferences.getInstance()
              .then((p) => p.setInt('best_2048', _best));
        }
        if (_isGameOver()) _showGameOver();
      }
    });
  }

  bool _isGameOver() {
    for (var r = 0; r < _size; r++) {
      for (var c = 0; c < _size; c++) {
        if (_grid[r][c] == 0) return false;
        if (c < _size - 1 && _grid[r][c] == _grid[r][c + 1]) return false;
        if (r < _size - 1 && _grid[r][c] == _grid[r + 1][c]) return false;
      }
    }
    return true;
  }

  void _showGameOver() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('game_over')),
        content: Text(
            '${AppStrings.t('score')}: $_score • ${AppStrings.t('best')}: $_best'),
        actions: [
          FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(_newGame);
              },
              child: Text(AppStrings.t('try_again'))),
        ],
      ),
    );
  }

  Color _tileColor(int v) => switch (v) {
        0 => Colors.grey.shade200,
        2 => Colors.amber.shade50,
        4 => Colors.amber.shade100,
        8 => Colors.orange.shade200,
        16 => Colors.orange.shade400,
        32 => Colors.deepOrange.shade400,
        64 => Colors.red.shade400,
        128 => Colors.pink.shade300,
        256 => Colors.pink.shade500,
        512 => AppColors.primary,
        1024 => Colors.deepPurple,
        _ => Colors.black87,
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppStrings.t('game_2048'))),
        body: GestureDetector(
          onHorizontalDragEnd: (d) =>
              _swipe((d.primaryVelocity ?? 0) < 0),
          onVerticalDragEnd: (d) => _swipe(true,
              rotations: (d.primaryVelocity ?? 0) < 0 ? 3 : 1),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _scoreBox(AppStrings.t('score'), _score),
                    _scoreBox(AppStrings.t('best'), _best),
                    IconButton(
                        tooltip: AppStrings.t('new_game'),
                        onPressed: () => setState(_newGame),
                        icon: const Icon(Icons.refresh)),
                  ]),
            ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(12)),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: _size),
                      itemCount: _size * _size,
                      itemBuilder: (_, i) {
                        final v = _grid[i ~/ _size][i % _size];
                        return AnimatedContainer(
                          duration:
                              const Duration(milliseconds: 120),
                          margin: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: _tileColor(v),
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: v == 0
                                ? null
                                : Text('$v',
                                    style: TextStyle(
                                        fontWeight:
                                            FontWeight.w900,
                                        fontSize:
                                            v < 100 ? 22 : 16,
                                        color: v <= 4
                                            ? Colors.black87
                                            : Colors.white)),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(AppStrings.t('swipe_hint'),
                  style: const TextStyle(color: Colors.grey)),
            ),
          ]),
        ),
      );

  Widget _scoreBox(String label, int value) => Column(children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text('$value',
            style:
                const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      ]);
}