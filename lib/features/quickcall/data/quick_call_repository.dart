import 'package:supabase_flutter/supabase_flutter.dart';

class QcSettings {
  final bool autoAccept, autoCamera, quietMode;
  const QcSettings({this.autoAccept = true, this.autoCamera = true, this.quietMode = false});
  factory QcSettings.fromJson(Map<String, dynamic> j) => QcSettings(
    autoAccept: j['auto_accept'] ?? true,
    autoCamera: j['auto_camera'] ?? true,
    quietMode: j['quiet_mode'] ?? false);
}

class QuickCallResult {
  final bool ok;
  final String? sessionId, error, costType;
  final int coinsSpent;
  final bool trusted, calleeAutoAccept;
  const QuickCallResult({required this.ok, this.sessionId, this.error,
      this.costType, this.coinsSpent = 0, this.trusted = false,
      this.calleeAutoAccept = true});
  factory QuickCallResult.fromJson(Map<String, dynamic> j) => QuickCallResult(
    ok: j['ok'] ?? false,
    sessionId: j['session_id'],
    error: j['error'],
    costType: j['cost_type'],
    coinsSpent: j['coins_spent'] ?? 0,
    trusted: j['trusted'] ?? false,
    calleeAutoAccept: j['callee_auto_accept'] ?? true);
}

/// Phase 04/05 (Updated Plan): Quick Borrow Call — Engine client
/// ★ Plan অনুযায়ী: NO recording, NO replay, NO download, NO history display
class QuickCallRepository {
  QuickCallRepository._();
  static final _db = Supabase.instance.client;
  static String get _myId => _db.auth.currentUser!.id;

  /// একসাথে একটির বেশি call গার্ড (repeat protection-এর client অংশ)
  static bool callInProgress = false;

  static Future<Map<String, dynamic>> status() async {
    final res = await _db.rpc('quick_call_status');
    return Map<String, dynamic>.from(res as Map);
  }

  static Future<QcSettings> settings() async {
    final row = await _db.from('quick_call_settings')
        .select().eq('user_id', _myId).maybeSingle();
    return QcSettings.fromJson(row == null ? {} : Map<String, dynamic>.from(row));
  }

  static Future<void> saveSettings(QcSettings s) async {
    await _db.from('quick_call_settings').upsert({
      'user_id': _myId,
      'auto_accept': s.autoAccept,
      'auto_camera': s.autoCamera,
      'quiet_mode': s.quietMode,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  // ── Favorites (★ Plan: Favorite People) ──
  static Future<void> toggleFavorite(String userId) async {
    final ex = await _db.from('quick_call_favorites').select()
        .eq('user_id', _myId).eq('favorite_id', userId).maybeSingle();
    if (ex != null) {
      await _db.from('quick_call_favorites').delete()
          .eq('user_id', _myId).eq('favorite_id', userId);
    } else {
      await _db.from('quick_call_favorites')
          .insert({'user_id': _myId, 'favorite_id': userId});
    }
  }

  static Future<bool> isFavorite(String userId) async =>
      (await _db.from('quick_call_favorites').select()
          .eq('user_id', _myId).eq('favorite_id', userId)).isNotEmpty;

  static Future<List<String>> favoriteIds() async {
    final rows = await _db.from('quick_call_favorites')
        .select('favorite_id').eq('user_id', _myId);
    return (rows as List).map((r) => r['favorite_id'] as String).toList();
  }

  static Future<bool> isTrustedCaller(String calleeId) async =>
      (await _db.from('quick_call_trust').select()
          .eq('caller_id', _myId).eq('callee_id', calleeId)).isNotEmpty;

  // ── Engine ──
  static Future<QuickCallResult> requestCall(String calleeId) async {
    final res = await _db.rpc('request_quick_call',
        params: {'p_callee': calleeId});
    return QuickCallResult.fromJson(Map<String, dynamic>.from(res as Map));
  }

  static Future<Map<String, dynamic>> respond(String sessionId, bool accept) async {
    final res = await _db.rpc('respond_quick_call',
        params: {'p_session': sessionId, 'p_accept': accept});
    return Map<String, dynamic>.from(res as Map);
  }

  static Future<void> end(String sessionId) async {
    await _db.rpc('end_quick_call', params: {'p_session': sessionId});
  }

  // ── WebRTC Signaling (Realtime stream on signals table) ──
  static Stream<List<Map<String, dynamic>>> signalStream(String sessionId) {
    return _db.from('quick_call_signals').stream(primaryKey: ['id'])
        .eq('session_id', sessionId).order('id')
        .map((r) => r.map((x) => Map<String, dynamic>.from(x as Map)).toList());
  }

  static Future<void> sendSignal(
      String sessionId, String kind, Map<String, dynamic> payload) async {
    await _db.from('quick_call_signals').insert({
      'session_id': sessionId,
      'sender_id': _myId,
      'kind': kind,
      'payload': payload,
    });
  }

  /// Incoming call push (Realtime broadcast — caller → callee channel)
  static RealtimeChannel incomingChannel(
          void Function(Map<String, dynamic> payload) onIncoming) =>
      _db.channel('quickcall-incoming-$_myId')
        ..onBroadcast(event: 'incoming', callback: onIncoming);

  static Future<void> notifyIncoming(String calleeId, Map<String, dynamic> payload) async {
    await _db.channel('quickcall-incoming-$calleeId')
        .sendBroadcastMessage(event: 'incoming', payload: payload);
  }
}