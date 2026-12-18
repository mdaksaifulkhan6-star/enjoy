import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/course_repository.dart';
import 'course_detail_screen.dart';
import 'create_course_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late Future<List<Course>> _future = CourseRepository.list();
  int _tick = 0;

  void _retry() => setState(() {
        _tick++;
        _future = CourseRepository.list();
      });

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
              title: Text(AppStrings.t('courses_title')),
              bottom: TabBar(tabs: [
                Tab(text: AppStrings.t('tab_all_courses')),
                Tab(text: AppStrings.t('tab_certificates')),
                Tab(text: AppStrings.t('tab_history')),
              ])),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const CreateCourseScreen())),
            icon: const Icon(Icons.add),
            label: Text(AppStrings.t('create_course')),
          ),
          body: TabBarView(children: [
            // ── All Courses (✅ error handling) ──
            FutureBuilder<List<Course>>(
              key: ValueKey('c$_tick'),
              future: _future,
              builder: (context, snap) {
                if (snap.hasError) {
                  return AppStates.error(
                      message: AppStrings.t('loading_failed'),
                      onRetry: _retry);
                }
                if (!snap.hasData) return AppStates.loading();
                if (snap.data!.isEmpty) {
                  return AppStates.empty(
                      title: AppStrings.t('empty_courses'),
                      subtitle: AppStrings.t('empty_courses_sub'),
                      icon: Icons.school_outlined);
                }
                return RefreshIndicator(
                  onRefresh: () async => _retry(),
                  child: ListView.builder(
                    itemCount: snap.data!.length,
                    itemBuilder: (_, i) {
                      final c = snap.data![i];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        child: ListTile(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      CourseDetailScreen(course: c))),
                          leading: c.thumbnailUrl != null
                              ? Image.network(c.thumbnailUrl!,
                                  width: 56, height: 56, fit: BoxFit.cover)
                              : const CircleAvatar(
                                  child: Icon(Icons.school)),
                          title: Text(c.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${c.creatorName ?? ''}${c.rating != null ? ' • ⭐${c.rating!.toStringAsFixed(1)} (${c.reviewCount})' : ''}'),
                          trailing: Text(
                              c.priceBdt == 0
                                  ? AppStrings.t('free_badge')
                                  : '৳${c.priceBdt}',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: c.priceBdt == 0
                                      ? AppColors.online
                                      : AppColors.primary)),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            // ── Certificates ──
            FutureBuilder<List<Certificate>>(
              future: CourseRepository.myCertificates(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return AppStates.error(
                      message: AppStrings.t('loading_failed'),
                      onRetry: () => setState(() {}));
                }
                if (!snap.hasData) return AppStates.loading();
                if (snap.data!.isEmpty) {
                  return AppStates.empty(
                      title: AppStrings.t('empty_certs'),
                      subtitle: AppStrings.t('empty_certs_sub'),
                      icon: Icons.workspace_premium_outlined);
                }
                return ListView.builder(
                  itemCount: snap.data!.length,
                  itemBuilder: (_, i) {
                    final c = snap.data![i];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: const Icon(Icons.workspace_premium,
                            color: AppColors.accent, size: 36),
                        title: Text(c.courseTitle ?? 'Course',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            'Serial: ${c.serial}\n${c.issuedAt.toLocal().toString().substring(0, 10)}'),
                        isThreeLine: true,
                      ),
                    );
                  },
                );
              },
            ),
            // ── Learning History ──
            FutureBuilder<List<Map<String, dynamic>>>(
              future: CourseRepository.myLearningHistory(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return AppStates.error(
                      message: AppStrings.t('loading_failed'),
                      onRetry: () => setState(() {}));
                }
                if (!snap.hasData) return AppStates.loading();
                if (snap.data!.isEmpty) {
                  return AppStates.empty(
                      title: AppStrings.t('empty_history'),
                      subtitle: AppStrings.t('empty_history_sub'),
                      icon: Icons.history_edu_outlined);
                }
                return ListView.builder(
                  itemCount: snap.data!.length,
                  itemBuilder: (_, i) {
                    final h = snap.data![i];
                    final progress =
                        (h['progress'] as num?)?.toDouble() ?? 0;
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading:
                            const Icon(Icons.menu_book_outlined),
                        title: Text('${h['title']}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700)),
                        subtitle: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${AppStrings.t('enrolled_on')}: ${(h['enrolled_at']?.toString() ?? '').substring(0, 10)}'
                                '${h['completed_at'] != null ? ' • ${AppStrings.t('completed')}' : ''}'),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                                value: progress / 100,
                                minHeight: 6,
                                borderRadius:
                                    BorderRadius.circular(3)),
                          ],
                        ),
                        trailing:
                            Text('${progress.toStringAsFixed(0)}%'),
                      ),
                    );
                  },
                );
              },
            ),
          ]),
        ),
      );
}