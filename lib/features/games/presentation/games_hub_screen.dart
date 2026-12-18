import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/game_repository.dart';
import 'create_game_screen.dart';
import 'tictactoe_screen.dart';
import 'twenty48_screen.dart';
import 'galaxy_racer_screen.dart';

class GamesHubScreen extends StatefulWidget {
  const GamesHubScreen({super.key});

  @override
  State<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends State<GamesHubScreen> {
  int _tick = 0;
  String? get _myId => Supabase.instance.client.auth.currentUser?.id;

  Future<void> _play1v1(Game g) async {
    final match = await GameRepository.quickMatch(g.id);
    if (match != null && mounted) {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => TicTacToeScreen(
                  matchId: match.id, gameTitle: g.title)));
    }
  }

  Future<void> _inviteFnf(Game g) async {
    final match = await GameRepository.createMatch(g.id);
    if (!mounted) return;
    final shortCode = match.id.substring(0, 8);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('invite_fnf')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Share this code — your friend enters it in "Join by Code"'),
          const SizedBox(height: 12),
          SelectableText(shortCode,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2)),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppStrings.t('cancel'))),
          FilledButton.icon(
            onPressed: () {
              Share.share(
                  '🎮 Play 1v1 with me on ENJOY! Games → Join by Code → $shortCode');
              Navigator.pop(ctx);
            },
            icon: const Icon(Icons.share),
            label: const Text('Share'),
          ),
        ],
      ),
    );
  }

  Future<void> _joinByCode() async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('join_by_code')),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Match code'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppStrings.t('cancel'))),
          FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, ctrl.text.trim()),
              child: Text(AppStrings.t('join_btn'))),
        ],
      ),
    );
    if (code == null || code.isEmpty || !mounted) return;
    final match = await GameRepository.joinByCode(code);
    if (!mounted) return;
    if (match == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid or expired code')));
      return;
    }
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                TicTacToeScreen(matchId: match.id, gameTitle: '1v1')));
  }

  Future<void> _deleteGame(Game g) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('delete_game')),
        content: Text('"${g.title}" will be permanently deleted'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppStrings.t('cancel'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await GameRepository.deleteGame(g.id);
        setState(() => _tick++);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(e.toString().replaceAll('Exception: ', ''))));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(AppStrings.t('games_title')),
          actions: [
            TextButton.icon(
              onPressed: _joinByCode,
              icon: const Icon(Icons.login, size: 18),
              label: Text(AppStrings.t('join_by_code'),
                  style: const TextStyle(fontSize: 12)),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const CreateGameScreen())),
          icon: const Icon(Icons.add),
          label: Text(AppStrings.t('new_game')),
        ),
        body: ListView(
          key: ValueKey(_tick),
          padding: const EdgeInsets.all(12),
          children: [
            Text(AppStrings.t('builtin_games'),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 8),

            // ── ⭐ Galaxy Racer 3D ──
            Card(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                      colors: [Color(0xFF1A1040), Color(0xFF070B1A)]),
                ),
                child: ListTile(
                  leading: const Icon(Icons.rocket_launch,
                      size: 36, color: Color(0xFF2DD4BF)),
                  title: const Text('Galaxy Racer 3D 🚀',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                  subtitle: const Text(
                      'High-speed 3D flight — dodge towers, chase rings!',
                      style: TextStyle(color: Colors.white70)),
                  trailing: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2DD4BF),
                        foregroundColor: Colors.black),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const GalaxyRacerScreen())),
                    child: const Text('Play'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // ── 2048 ──
            Card(
              child: ListTile(
                leading: const Icon(Icons.grid_4x4,
                    size: 36, color: AppColors.primary),
                title: Text(AppStrings.t('game_2048'),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(AppStrings.t('game_2048_sub')),
                trailing: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const Twenty48Screen())),
                  child: const Text('Play'),
                ),
              ),
            ),
            const Divider(height: 28),

            // ── Community games ──
            FutureBuilder<List<Game>>(
              future: GameRepository.list(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return AppStates.error(
                      message: AppStrings.t('loading_failed'),
                      onRetry: () => setState(() => _tick++));
                }
                if (!snap.hasData) return AppStates.loading();
                if (snap.data!.isEmpty) {
                  return AppStates.empty(
                      title: 'No games yet',
                      subtitle: 'Create one with the + button!',
                      icon: Icons.sports_esports);
                }
                return Column(children: [
                  for (final g in snap.data!)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                  backgroundImage: g.coverUrl != null
                                      ? NetworkImage(g.coverUrl!)
                                      : null,
                                  child: g.coverUrl == null
                                      ? const Icon(Icons.sports_esports)
                                      : null),
                              title: Text(g.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              subtitle: Text(
                                  '${g.playersMin}v${g.playersMax} • ${g.ranked ? 'Ranked ⚔️' : 'Casual'}'),
                              trailing: g.creatorId == _myId
                                  ? IconButton(
                                      tooltip: AppStrings.t('delete_game'),
                                      icon: const Icon(Icons.delete_outline,
                                          color: Colors.red),
                                      onPressed: () => _deleteGame(g),
                                    )
                                  : null,
                            ),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primary),
                                  onPressed: () => _play1v1(g),
                                  icon: const Icon(Icons.sports_kabaddi,
                                      size: 18),
                                  label: Text(AppStrings.t('play_1v1'),
                                      style: const TextStyle(fontSize: 12))),
                              OutlinedButton.icon(
                                  onPressed: () => _inviteFnf(g),
                                  icon: const Icon(Icons.person_add_alt,
                                      size: 18),
                                  label: Text(AppStrings.t('invite_fnf'),
                                      style: const TextStyle(fontSize: 12))),
                              OutlinedButton.icon(
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => _LeaderboardView(
                                              gameId: g.id, title: g.title))),
                                  icon: const Icon(Icons.leaderboard,
                                      size: 18),
                                  label: Text(AppStrings.t('leaderboard'),
                                      style: const TextStyle(fontSize: 12))),
                            ]),
                            const SizedBox(height: 8),
                            _TournamentStrip(game: g),
                          ],
                        ),
                      ),
                    ),
                ]);
              },
            ),
          ],
        ),
      );
}

class _LeaderboardView extends StatelessWidget {
  final String gameId, title;
  const _LeaderboardView({required this.gameId, required this.title});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text('🏆 $title — ${AppStrings.t('leaderboard')}')),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: GameRepository.leaderboard(gameId),
          builder: (context, snap) {
            if (!snap.hasData) return AppStates.loading();
            if (snap.data!.isEmpty) {
              return AppStates.empty(title: 'No ranked players yet');
            }
            return ListView.builder(
              itemCount: snap.data!.length,
              itemBuilder: (_, i) {
                final r = snap.data![i];
                final p = r['profiles'] as Map<String, dynamic>?;
                return ListTile(
                  leading: Text('#${i + 1}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: AppColors.primary)),
                  title: Text(p?['full_name'] ?? 'Player'),
                  subtitle: Text('${r['wins']}W / ${r['losses']}L'),
                  trailing: Text('${r['elo']} ELO',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                );
              },
            );
          },
        ),
      );
}

class _TournamentStrip extends StatelessWidget {
  final Game game;
  const _TournamentStrip({required this.game});

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Tournament>>(
        future: GameRepository.tournaments(game.id),
        builder: (context, snap) {
          final ts = (snap.data ?? [])
              .where((t) => t.status == 'open')
              .toList();
          if (ts.isEmpty) return const SizedBox.shrink();
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.t('tournaments'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13)),
                for (final t in ts)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.emoji_events,
                        color: AppColors.accent),
                    title: Text(t.title),
                    subtitle: Text(
                        '${t.joined}/${t.maxPlayers} • Entry ${t.entryFeeCoins} Coin • Prize 🏆 ${t.prizeCoins} Coin'),
                    trailing: FilledButton.tonal(
                      onPressed: t.joined >= t.maxPlayers
                          ? null
                          : () async {
                              final res = await GameRepository
                                  .joinTournament(t.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(
                                        content: Text(res['ok'] == true
                                            ? '✅ Joined!'
                                            : '❌ ${res['error']}')));
                              }
                            },
                      child: Text(AppStrings.t('join_btn')),
                    ),
                  ),
              ]);
        },
      );
}