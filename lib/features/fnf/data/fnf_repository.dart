import 'package:supabase_flutter/supabase_flutter.dart';

class FnfUser {
  final String id, name;
  final String? avatar;
  final bool isOnline;
  final bool showOnlineStatus;
  final DateTime? lastActive;
  const FnfUser(
      {required this.id,
      required this.name,
      this.avatar,
      this.isOnline = false,
      this.showOnlineStatus = true,
      this.lastActive});
  bool get displayOnline => isOnline && showOnlineStatus;
  factory FnfUser.fromMap(Map<String, dynamic> m) => FnfUser(
      id: m['id'],
      name: m['full_name'] ?? m['name'] ?? 'Anonymous',
      avatar: m['avatar_url'],
      isOnline: m['is_online'] ?? false,
      showOnlineStatus: m['show_online_status'] ?? true,
      lastActive:
          m['last_active'] != null ? DateTime.tryParse(m['last_active']) : null);
}

class FnfRequest {
  final String id, senderId, senderName;
  final String? senderAvatar;
  const FnfRequest(
      {required this.id,
      required this.senderId,
      required this.senderName,
      this.senderAvatar});
}

class FnfRepository {
  FnfRepository._();
  static final _db = Supabase.instance.client;
  static String get _myId => _db.auth.currentUser!.id;

  // ── ✅ Friends: embed নেই — আগে request rows, তারপর profiles (১টা query) ──
  static Future<List<FnfUser>> myFriends() async {
    final rows = await _db
        .from('fnf_requests')
        .select('sender_id, receiver_id')
        .or('sender_id.eq.$_myId,receiver_id.eq.$_myId')
        .eq('status', 'accepted');

    final ids = <String>{};
    for (final r in (rows as List)) {
      final other =
          r['sender_id'] == _myId ? r['receiver_id'] as String : r['sender_id'] as String;
      ids.add(other);
    }
    if (ids.isEmpty) return [];

    final profs =
        await _db.from('profiles').select().inFilter('id', ids.toList());
    return (profs as List)
        .map((r) => FnfUser.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  static Future<int> friendCount() async => (await myFriends()).length;

  // ── ✅ Incoming requests: একই পদ্ধতি ──
  static Future<List<FnfRequest>> incomingRequests() async {
    final rows = await _db
        .from('fnf_requests')
        .select('id, sender_id, created_at')
        .eq('receiver_id', _myId)
        .eq('status', 'pending')
        .order('created_at', ascending: false)
        .limit(100);
    final list = (rows as List);
    if (list.isEmpty) return [];

    final ids =
        list.map((r) => r['sender_id'] as String).toSet().toList();
    final profs =
        await _db.from('profiles').select().inFilter('id', ids);
    final pmap = <String, Map<String, dynamic>>{};
    for (final p in (profs as List)) {
      pmap[p['id'] as String] = p as Map<String, dynamic>;
    }

    return list.map((r) {
      final p = pmap[r['sender_id']];
      return FnfRequest(
        id: r['id'] as String,
        senderId: r['sender_id'] as String,
        senderName: p?['full_name']?.toString() ?? 'Anonymous',
        senderAvatar: p?['avatar_url']?.toString(),
      );
    }).toList();
  }

  static Future<void> sendRequest(String userId) async {
    await _db.from('fnf_requests')
        .insert({'sender_id': _myId, 'receiver_id': userId});
  }

  static Future<void> accept(String requestId) async {
    await _db
        .from('fnf_requests')
        .update({'status': 'accepted'}).eq('id', requestId);
  }

  static Future<void> reject(String requestId) async {
    await _db
        .from('fnf_requests')
        .update({'status': 'rejected'}).eq('id', requestId);
  }

  static Future<void> removeFriend(String friendId) async {
    await _db.from('fnf_requests').delete().or(
        'and(sender_id.eq.$_myId,receiver_id.eq.$friendId),'
        'and(sender_id.eq.$friendId,receiver_id.eq.$_myId)').eq('status', 'accepted');
  }

  static Future<String> relationshipWith(String userId) async {
    final row = await _db.from('fnf_requests').select('status, sender_id').or(
        'and(sender_id.eq.$_myId,receiver_id.eq.$userId),'
        'and(sender_id.eq.$userId,receiver_id.eq.$_myId)').maybeSingle();
    if (row == null) return 'none';
    if (row['status'] == 'accepted') return 'accepted';
    return row['sender_id'] == _myId ? 'pending_sent' : 'pending_received';
  }

  static Future<List<FnfUser>> searchUsers(String query) async {
    if (query.trim().isEmpty) return [];
    final rows = await _db
        .from('profiles')
        .select()
        .neq('id', _myId)
        .or('full_name.ilike.%$query%,username.ilike.%$query%')
        .limit(20);
    return (rows as List)
        .map((r) => FnfUser.fromMap(r as Map<String, dynamic>))
        .toList();
  }
}