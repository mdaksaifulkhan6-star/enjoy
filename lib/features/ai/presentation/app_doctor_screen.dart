import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/ai_service.dart';

class AppDoctorScreen extends StatelessWidget {
  const AppDoctorScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppStrings.t('app_doctor'))),
        body: FutureBuilder<Map<String, dynamic>>(
          future: AiService.doctorReport(),
          builder: (context, snap) {
            if (!snap.hasData) return AppStates.loading();
            final d = snap.data!;
            final errorCount = (d['errorCount'] as num?)?.toInt() ?? 0;
            final avgLoad = (d['avgLoadMs'] as num?)?.toInt() ?? 0;
            final platform = d['platform'] as String? ?? '-';
            final status = d['status'] as String? ?? '';
            final rows = <(IconData, String, String, bool)>[
              (Icons.devices, AppStrings.t('platform'), platform, true),
              (Icons.bug_report, AppStrings.t('reported_errors'),
                  '$errorCount', errorCount == 0),
              (Icons.speed, AppStrings.t('avg_load'), '$avgLoad ms',
                  avgLoad < 500),
            ];
            return ListView(padding: const EdgeInsets.all(16), children: [
              for (final r in rows)
                Card(
                  child: ListTile(
                    leading: Icon(r.$1, color: r.$4 ? AppColors.online : Colors.red),
                    title: Text(r.$2),
                    trailing: Text(r.$3,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                  ),
                ),
              const SizedBox(height: 8),
              Card(
                color: AppColors.accent.withValues(alpha: 0.1),
                child: ListTile(
                  leading: const Icon(Icons.healing, color: AppColors.accent),
                  title: Text(AppStrings.t('health_report')),
                  subtitle: Text(
                      '$status — ${AppStrings.t('intelligence_active')}'),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () async {
                  await AiService.reportError(
                      'manual', 'Manual test report', null);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(AppStrings.t('test_sent'))));
                  }
                },
                icon: const Icon(Icons.send),
                label: Text(AppStrings.t('send_test')),
              ),
            ]);
          },
        ),
      );
}