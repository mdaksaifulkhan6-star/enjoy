import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../video/data/video_repository.dart';
import '../data/boost_repository.dart';

class BoostScreen extends StatefulWidget {
  const BoostScreen({super.key});

  @override
  State<BoostScreen> createState() => _BoostScreenState();
}

class _BoostScreenState extends State<BoostScreen> {
  Video? _selected;
  int _days = 3;
  bool _boosting = false;

  int get _cost => _days * BoostRepository.coinsPerDay;

  Future<void> _boost() async {
    if (_selected == null) return;
    setState(() => _boosting = true);
    try {
      final res = await BoostRepository.boost(_selected!.id, _days);
      if (!mounted) return;
      if (res['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                '🚀 Boost active! $_cost Coin spent')));
        setState(() => _selected = null);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(res['error'] == 'insufficient_coins'
                ? AppStrings.t('coin_needed')
                : '❌ ${res['error']}')));
      }
    } finally {
      if (mounted) setState(() => _boosting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.t('boost_title'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(AppStrings.t('select_shorts'),
            style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        FutureBuilder<List<Video>>(
          future: VideoRepository.myVideos().first,
          builder: (context, snap) {
            if (!snap.hasData) return AppStates.loading();
            final shorts =
                snap.data!.where((v) => v.isShort).toList();
            if (shorts.isEmpty) {
              return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(AppStrings.t('no_shorts_own')));
            }
            return RadioGroup<Video>(
              groupValue: _selected,
              onChanged: (x) => setState(() => _selected = x),
              child: Column(children: [
                for (final v in shorts)
                  RadioListTile<Video>(
                    value: v,
                    title: Text(v.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle:
                        Text('${v.views} ${AppStrings.t('views')}'),
                  ),
              ]),
            );
          },
        ),
        const SizedBox(height: 12),
        Text(AppStrings.t('duration'),
            style: const TextStyle(fontWeight: FontWeight.w800)),
        Wrap(spacing: 8, children: [
          for (final d in [1, 3, 7])
            ChoiceChip(
              label: Text('$d ${AppStrings.t('days')}'),
              selected: _days == d,
              onSelected: (_) => setState(() => _days = d),
            ),
        ]),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.monetization_on,
                color: AppColors.secondary),
            title: Text(AppStrings.t('total_cost')),
            trailing: Text('$_cost Coin',
                style: const TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 18)),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: (_selected == null || _boosting) ? null : _boost,
          style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary),
          icon: const Icon(Icons.rocket_launch),
          label: Text(
              _boosting ? AppStrings.t('boosting') : AppStrings.t('boost_btn')),
        ),
        const SizedBox(height: 20),
        Text(AppStrings.t('my_boosts'),
            style: const TextStyle(fontWeight: FontWeight.w800)),
        FutureBuilder<List<Boost>>(
          future: BoostRepository.myBoosts(),
          builder: (context, snap) {
            if (!snap.hasData) return const SizedBox.shrink();
            if (snap.data!.isEmpty) {
              return Text(AppStrings.t('no_boosts'));
            }
            return Column(children: [
              for (final b in snap.data!)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.rocket_launch,
                      color: b.isActive
                          ? AppColors.online
                          : Colors.grey),
                  title: Text(
                      '${b.coinsSpent} Coin • ${b.durationDays} ${AppStrings.t('days')}'),
                  subtitle: Text(b.isActive
                      ? '${AppStrings.t('active_until')}: ${b.endsAt.toLocal().toString().substring(0, 10)}'
                      : AppStrings.t('finished')),
                  trailing: Text('${b.viewsGained} ${AppStrings.t('views')}',
                      style: const TextStyle(fontSize: 12)),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}