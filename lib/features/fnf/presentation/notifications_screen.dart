import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';

/// Notifications — Realtime (Like / Comment / FNF / Message / Borrow)
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _db = Supabase.instance.client;
  bool _unreadOnly = false;

  String get _myId => _db.auth.currentUser!.id;

  /// Realtime stream (নতুন → পুরনো)
  Stream<List<Map<String, dynamic>>> _stream() {
    return _db
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', _myId)
        .order('created_at')
        .map((rows) => rows.reversed
            .map((r) => Map<String, dynamic>.from(r))
            .toList());
  }

  Future<void> _markRead(String id) async {
    await _db.from('notifications').update({'is_read': true}).eq('id', id);
  }

  Future<void> _delete(String id) async {
    await _db.from('notifications').delete().eq('id', id);
  }

  Future<void> _markAllRead() async {
    await _db
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', _myId)
        .eq('is_read', false);
  }

  /// Type অনুযায়ী icon + color + label (Phase 02 + 04)
  (IconData, Color, String) _meta(Map<String, dynamic> n) {
    final type = n['type']?.toString() ?? '';
    final msg = n['message']?.toString() ?? '';
    return switch (type) {
      'like' => (Icons.favorite, AppColors.primary, 'আপনার পোস্টে লাইক দিয়েছে ❤️'),
      'comment' => (Icons.mode_comment, AppColors.secondary,
          msg.isEmpty ? 'আপনার পোস্টে কমেন্ট করেছে' : 'কমেন্ট: $msg'),
      'fnf_request' =>
        (Icons.person_add_alt, AppColors.primary, 'FNF রিকোয়েস্ট পাঠিয়েছে'),
      'message' => (Icons.chat_bubble, AppColors.secondary,
          msg.isEmpty ? 'নতুন মেসেজ' : 'মেসেজ: $msg'),
      'borrow_request' =>
        (Icons.autorenew, AppColors.primary, 'আপনার কনটেন্ট Borrow চেয়েছে 🔄'),
      'borrow_accepted' =>
        (Icons.check_circle, AppColors.online, 'Borrow রিকোয়েস্ট গৃহীত হয়েছে ✅'),
      'borrow_rejected' =>
        (Icons.cancel_outlined, Colors.red, 'Borrow রিকোয়েস্ট বাতিল ❌'),
      'group_invite' =>
        (Icons.group_add, AppColors.accent, 'গ্রুপে ইনভাইট করেছে'),
      _ => (Icons.notifications, Colors.grey, msg.isEmpty ? type : msg),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('নোটিফিকেশন'),
        actions: [
          IconButton(
            tooltip: _unreadOnly ? 'সব দেখুন' : 'শুধু অপঠিত',
            icon: Icon(
                _unreadOnly ? Icons.filter_list : Icons.filter_list_off),
            onPressed: () => setState(() => _unreadOnly = !_unreadOnly),
          ),
          TextButton(onPressed: _markAllRead, child: const Text('সব পঠিত')),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _stream(),
        builder: (context, snap) {
          if (!snap.hasData) return AppStates.loading();
          final all = snap.data!;
          final items = _unreadOnly
              ? all.where((n) => n['is_read'] != true).toList()
              : all;
          if (items.isEmpty) {
            return AppStates.empty(
              title: _unreadOnly
                  ? 'কোনো অপঠিত নোটিফিকেশন নেই'
                  : 'কোনো নোটিফিকেশন নেই',
              icon: Icons.notifications_none,
            );
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) {
              final n = items[i];
              final m = _meta(n);
              final isRead = n['is_read'] == true;
              final at = DateTime.tryParse('${n['created_at']}');
              return Dismissible(
                key: ValueKey('${n['id']}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) => _delete('${n['id']}'),
                child: Container(
                  color: isRead
                      ? null
                      : AppColors.primary.withValues(alpha: 0.06),
                  child: ListTile(
                    leading: Stack(children: [
                      CircleAvatar(
                        backgroundColor: m.$2.withValues(alpha: 0.12),
                        child: Icon(m.$1, color: m.$2, size: 20),
                      ),
                      if (!isRead)
                        const Positioned(
                          top: 0,
                          right: 0,
                          child: CircleAvatar(
                              radius: 4,
                              backgroundColor: AppColors.primary),
                        ),
                    ]),
                    title: Text(
                      m.$3,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight:
                            isRead ? FontWeight.w400 : FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: at != null
                        ? Text(timeago.format(at),
                            style: const TextStyle(fontSize: 11))
                        : null,
                    onTap: () => _markRead('${n['id']}'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}