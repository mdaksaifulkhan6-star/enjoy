import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../ai/presentation/ai_assistant_screen.dart';
import '../../ai/presentation/app_doctor_screen.dart';
import '../../borrow/presentation/borrow_analytics_screen.dart';
import '../../borrow/presentation/borrow_history_screen.dart';
import '../../borrow/presentation/borrow_requests_screen.dart';
import '../../boost/presentation/boost_screen.dart';
import '../../channel/presentation/channels_screen.dart';
import '../../creator_studio/presentation/creator_studio_screen.dart';
import '../../fnf/presentation/fnf_screen.dart';
import '../../games/presentation/games_hub_screen.dart';
import '../../learning/presentation/courses_screen.dart';
import '../../live/presentation/live_list_screen.dart';
import '../../tv/presentation/tv_screen.dart';
import '../../world/presentation/enjoy_world_screen.dart';
import '../../world/presentation/world_editor_screen.dart';
import '../data/profile_repository.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Profile> _future = ProfileRepository.getMyProfile();

  Future<void> _refresh() async {
    setState(() => _future = ProfileRepository.getMyProfile());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('profile_title')),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: FutureBuilder<Profile>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return AppStates.loading();
          }
          if (snap.hasError) {
            return AppStates.error(
                message: AppStrings.t('profile_load_failed'),
                onRetry: _refresh);
          }
          final p = snap.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            color: AppColors.primary,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundImage: p.avatarUrl != null
                        ? NetworkImage(p.avatarUrl!)
                        : null,
                    child: p.avatarUrl == null
                        ? const Icon(Icons.person, size: 40)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Flexible(
                            child: Text(
                                p.fullName ?? AppStrings.t('anonymous'),
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800),
                                overflow: TextOverflow.ellipsis),
                          ),
                          if (p.displayOnline) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.circle,
                                size: 10, color: AppColors.online),
                          ],
                        ]),
                        Text('@${p.username ?? ''}',
                            style: TextStyle(color: Colors.grey.shade600)),
                        if (p.bio != null && p.bio!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(p.bio!),
                          ),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 20),
                FilledButton.tonalIcon(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const EditProfileScreen())),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(AppStrings.t('profile_edit_btn')),
                ),
                const Divider(height: 32),
                _Sec(AppStrings.t('sec_creator')),
                _Tile(Icons.tv_outlined, AppStrings.t('creator_studio'),
                    const CreatorStudioScreen()),
                _Tile(Icons.rocket_launch_outlined,
                    AppStrings.t('short_boost'), const BoostScreen()),
                _Tile(Icons.bar_chart, AppStrings.t('borrow_analytics'),
                    const BorrowAnalyticsScreen()),
                const Divider(height: 32),
                _Sec(AppStrings.t('sec_channel')),
                ListTile(
                  leading: const Icon(Icons.verified_outlined,
                      color: AppColors.primary),
                  title: Text(AppStrings.t('channel')),
                  subtitle: Text(AppStrings.t('channel_sub')),
                  trailing:
                      const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ChannelsScreen())),
                ),
                const Divider(height: 32),
                _Sec(AppStrings.t('sec_borrow')),
                _Tile(Icons.autorenew, AppStrings.t('borrow_requests'),
                    const BorrowRequestsScreen()),
                _Tile(Icons.history, AppStrings.t('borrow_history'),
                    const BorrowHistoryScreen()),
                const Divider(height: 32),
                _Sec(AppStrings.t('sec_monetization')),
                ListTile(
                  leading:
                      const Icon(Icons.account_balance_wallet_outlined),
                  title: Text(AppStrings.t('wallet')),
                  onTap: () => Navigator.pushNamed(context, '/wallet'),
                ),
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: Text(AppStrings.t('vip')),
                  onTap: () => Navigator.pushNamed(context, '/vip'),
                ),
                const Divider(height: 32),
                _Sec(AppStrings.t('sec_world')),
                _Tile(Icons.school_outlined, AppStrings.t('courses'),
                    const CoursesScreen()),
                _Tile(Icons.sports_esports, AppStrings.t('games'),
                    const GamesHubScreen()),
                _Tile(Icons.public, AppStrings.t('enjoy_world'),
                    const EnjoyWorldScreen()),
                _Tile(Icons.map_outlined, AppStrings.t('world_editor'),
                    const WorldEditorScreen()),
                const Divider(height: 32),
                _Sec(AppStrings.t('sec_ai_live')),
                _Tile(Icons.smart_toy_outlined, AppStrings.t('ai'),
                    const AiAssistantScreen()),
                _Tile(Icons.podcasts_outlined, AppStrings.t('live'),
                    const LiveListScreen()),
                _Tile(Icons.live_tv, AppStrings.t('tv'), const TvScreen()),
                _Tile(Icons.healing_outlined, AppStrings.t('app_doctor'),
                    const AppDoctorScreen()),
                const Divider(height: 32),
                ListTile(
                  leading: const Icon(Icons.group_outlined),
                  title: Text(AppStrings.t('fnf')),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const FnfScreen())),
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Sec extends StatelessWidget {
  final String text;
  const _Sec(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.primary)),
      );
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget screen;
  const _Tile(this.icon, this.label, this.screen);
  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => screen)),
      );
}