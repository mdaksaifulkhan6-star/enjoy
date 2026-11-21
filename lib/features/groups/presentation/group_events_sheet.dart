import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';

void showGroupEventsSheet(BuildContext context, String conversationId) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _GroupEventsSheet(conversationId: conversationId),
  );
}

class _GroupEventsSheet extends StatefulWidget {
  final String conversationId;
  const _GroupEventsSheet({required this.conversationId});

  @override
  State<_GroupEventsSheet> createState() => _GroupEventsSheetState();
}

class _GroupEventsSheetState extends State<_GroupEventsSheet> {
  final _db = Supabase.instance.client;

  Future<void> _createEvent() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime? startsAt;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('নতুন ইভেন্ট 📅'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: titleCtrl,
                decoration:
                    const InputDecoration(labelText: 'ইভেন্টের নাম *')),
            TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'বিবরণ')),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.schedule),
              // ✅ fix: unnecessary_string_interpolations — '...' বদলে সরাসরি expression
              label: Text(startsAt == null
                  ? 'সময় বাছুন'
                  : startsAt!.toLocal().toString().substring(0, 16)),
              onPressed: () async {
                final d = await showDatePicker(
                  context: ctx,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate:
                      DateTime.now().add(const Duration(days: 365)),
                );
                // ✅ fix: use_build_context_synchronously — await-এর পর ctx আগে mounted চেক
                if (d == null || !ctx.mounted) return;
                final t = await showTimePicker(
                  context: ctx,
                  initialTime: TimeOfDay.now(),
                );
                if (t == null) return;
                setD(() => startsAt = DateTime(
                    d.year, d.month, d.day, t.hour, t.minute));
              },
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('বাতিল')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('তৈরি')),
          ],
        ),
      ),
    );
    if (ok != true || titleCtrl.text.trim().isEmpty || startsAt == null) {
      titleCtrl.dispose();
      descCtrl.dispose();
      return;
    }
    await _db.from('group_events').insert({
      'conversation_id': widget.conversationId,
      'title': titleCtrl.text.trim(),
      'description': descCtrl.text.trim().isEmpty
          ? null
          : descCtrl.text.trim(),
      'starts_at': startsAt!.toIso8601String(),
      'created_by': _db.auth.currentUser!.id,
    });
    titleCtrl.dispose();
    descCtrl.dispose();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Text('📅 গ্রুপ ইভেন্ট',
              style:
                  TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const Spacer(),
          TextButton.icon(
              onPressed: _createEvent,
              icon: const Icon(Icons.add),
              label: const Text('নতুন')),
        ]),
        Flexible(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _db
                .from('group_events')
                .select()
                .eq('conversation_id', widget.conversationId)
                .order('starts_at', ascending: false),
            builder: (context, snap) {
              final events = snap.data ?? [];
              if (!snap.hasData) {
                return const Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator());
              }
              if (events.isEmpty) {
                return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('কোনো ইভেন্ট নেই'));
              }
              return ListView.builder(
                shrinkWrap: true,
                itemCount: events.length,
                itemBuilder: (_, i) {
                  final e = events[i];
                  final at =
                      DateTime.tryParse(e['starts_at'].toString());
                  final timeStr = at == null
                      ? ''
                      : at.toLocal().toString().substring(0, 16);
                  final desc = e['description'];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event,
                        color: AppColors.primary),
                    title: Text(e['title'].toString(),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700)),
                    subtitle: Text(desc == null
                        ? timeStr
                        : '$timeStr\n$desc'),
                    isThreeLine: desc != null,
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}