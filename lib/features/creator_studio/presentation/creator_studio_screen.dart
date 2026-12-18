import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../channel/presentation/channels_screen.dart';
import '../../video/presentation/upload_video_screen.dart';
import '../../shorts/presentation/create_short_screen.dart';
import '../../feed/presentation/create_post_screen.dart';
import '../../boost/presentation/boost_screen.dart';
import '../../borrow/presentation/borrow_analytics_screen.dart';
import '../../games/presentation/games_hub_screen.dart';
import '../../learning/presentation/courses_screen.dart';
import '../../live/presentation/go_live_screen.dart';
import '../../tv/presentation/tv_screen.dart';
import '../../ai/presentation/ai_assistant_screen.dart';
import '../../editor/presentation/photo_editor_screen.dart';
import '../../editor/presentation/video_editor_screen.dart';
import 'monetization_screen.dart';
import 'earnings_screen.dart';

class CreatorStudioScreen extends StatelessWidget {
  const CreatorStudioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final routes = <String, Widget>{
      'video': const UploadVideoScreen(),
      'short': const CreateShortScreen(),
      'post': const CreatePostScreen(),
      'photo_editor': const PhotoEditorScreen(),
      'video_editor': const VideoEditorScreen(),
      'channel': const ChannelsScreen(),
      'live': const GoLiveScreen(),
      'tv': const TvScreen(),
      'ai': const AiAssistantScreen(),
      'monetization': const MonetizationScreen(),
      'earnings': const EarningsScreen(),
      'boost': const BoostScreen(),
      'analytics': const BorrowAnalyticsScreen(),
      'courses': const CoursesScreen(),
      'games': const GamesHubScreen(),
    };
    final items = [
      (AppStrings.t('cs_video'), Icons.videocam, 'video'),
      (AppStrings.t('cs_shorts'), Icons.play_circle, 'short'),
      (AppStrings.t('cs_photo_post'), Icons.photo, 'post'),
      (AppStrings.t('cs_photo_editor'), Icons.photo_filter,
          'photo_editor'),
      (AppStrings.t('cs_video_editor'), Icons.movie_edit,
          'video_editor'),
      (AppStrings.t('cs_channel'), Icons.tv, 'channel'),
      (AppStrings.t('cs_live'), Icons.podcasts, 'live'),
      (AppStrings.t('cs_tv'), Icons.live_tv, 'tv'),
      (AppStrings.t('cs_ai'), Icons.smart_toy, 'ai'),
      (AppStrings.t('cs_monetization'), Icons.monetization_on,
          'monetization'),
      (AppStrings.t('cs_earnings'), Icons.account_balance_wallet,
          'earnings'),
      (AppStrings.t('cs_boost'), Icons.rocket_launch, 'boost'),
      (AppStrings.t('cs_analytics'), Icons.bar_chart, 'analytics'),
      (AppStrings.t('cs_courses'), Icons.school, 'courses'),
      (AppStrings.t('cs_games'), Icons.sports_esports, 'games'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.t('studio_title'))),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12),
        itemCount: items.length,
        itemBuilder: (_, i) => InkWell(
          onTap: () {
            final w = routes[items[i].$3];
            if (w != null) {
              Navigator.push(
                  context, MaterialPageRoute(builder: (_) => w));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(AppStrings.t('coming_soon'))));
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Card(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(items[i].$2, size: 32),
                  const SizedBox(height: 8),
                  Text(items[i].$1,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12)),
                ]),
          ),
        ),
      ),
    );
  }
}