import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../data/live_repository.dart';
import 'live_watch_screen.dart';

class GoLiveScreen extends StatefulWidget {
  const GoLiveScreen({super.key});

  @override
  State<GoLiveScreen> createState() => _GoLiveScreenState();
}

class _GoLiveScreenState extends State<GoLiveScreen> {
  final _titleCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  String _category = 'General';
  bool _starting = false;

  static const _cats = [
    'General', 'Gaming', 'Education', 'Music', 'Talk Show', 'Event'
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_titleCtrl.text.trim().isEmpty || _urlCtrl.text.trim().isEmpty) return;
    setState(() => _starting = true);
    try {
      final id = await LiveRepository.goLive(
        title: _titleCtrl.text.trim(),
        streamUrl: _urlCtrl.text.trim(),
        category: _category,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => LiveWatchScreen(room: {
                    'id': id,
                    'title': _titleCtrl.text.trim(),
                    'stream_url': _urlCtrl.text.trim(),
                    'host_id': '',
                    'is_host': true,
                  })));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''))));
        setState(() => _starting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppStrings.t('go_live_title'))),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          TextField(
            controller: _titleCtrl,
            maxLength: 80,
            decoration:
                InputDecoration(labelText: AppStrings.t('live_title_label')),
          ),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration:
                InputDecoration(labelText: AppStrings.t('live_category')),
            items: [
              for (final c in _cats)
                DropdownMenuItem(value: c, child: Text(c))
            ],
            onChanged: (v) => setState(() => _category = v!),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _urlCtrl,
            decoration: InputDecoration(
                labelText: AppStrings.t('live_hls_label'),
                hintText: AppStrings.t('live_hls_hint')),
          ),
          const SizedBox(height: 12),
          // ⭐ অনুষ্ঠান/স্কুল লাইভের ধাপে ধাপে নির্দেশনা
          Card(
            color: const Color(0xFFFFF8E1),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.t('live_how_title'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(AppStrings.t('live_how_steps'),
                        style: const TextStyle(fontSize: 12, height: 1.5)),
                  ]),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _starting ? null : _start,
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            icon: _starting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.podcasts),
            label: Text(
                _starting ? AppStrings.t('live_starting') : AppStrings.t('live_start')),
          ),
        ]),
      );
}