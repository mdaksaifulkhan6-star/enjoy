import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/l10n/app_strings.dart';
import '../data/quick_call_repository.dart';
import 'quick_call_screen.dart';

/// ★ Plan: প্রথম call → user acceptance লাগবে; তারপর auto-accept ON থাকলে
/// trusted caller অটো কানেক্ট। Quiet Mode ON থাকলে client-ও কল ব্লক করে।
class QuickCallListener extends StatefulWidget {
  final Widget child;
  const QuickCallListener({super.key, required this.child});

  @override
  State<QuickCallListener> createState() => _QuickCallListenerState();
}

class _QuickCallListenerState extends State<QuickCallListener> {
  RealtimeChannel? _channel;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  Future<void> _listen() async {
    _channel = QuickCallRepository.incomingChannel((payload) {
      _onIncoming(payload);
    });
    _channel!.subscribe();
  }

  Future<void> _onIncoming(Map<String, dynamic> payload) async {
    if (!mounted || _busy || QuickCallRepository.callInProgress) return;
    final s = await QuickCallRepository.settings();
    if (s.quietMode) return; // ★ Quiet Mode: incoming call আসবেই না
    final sessionId = payload['session_id']?.toString() ?? '';
    final callerId = payload['caller_id']?.toString() ?? '';
    final callerName = payload['caller_name']?.toString() ?? '…';
    if (sessionId.isEmpty || callerId.isEmpty) return;

    final trusted = (await Supabase.instance.client
            .from('quick_call_trust').select()
            .eq('caller_id', callerId)
            .eq('callee_id', Supabase.instance.client.auth.currentUser!.id))
        .isNotEmpty;

    // ★ Plan: Auto-Accept ON + trusted → সরাসরি accept (camera auto-চালু হবে screen-এ)
    if (s.autoAccept && trusted) {
      await QuickCallRepository.respond(sessionId, true);
      if (mounted) _openCall(sessionId, callerId);
      return;
    }
    // ★ নাহলে manual acceptance dialog
    _busy = true;
    if (!mounted) return;
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('incoming_call')),
        content: Text('$callerName — 15s'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppStrings.t('decline'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppStrings.t('accept'))),
        ],
      ),
    );
    _busy = false;
    if (accepted == true && mounted) {
      await QuickCallRepository.respond(sessionId, true);
      _openCall(sessionId, callerId);
    } else {
      await QuickCallRepository.respond(sessionId, false);
    }
  }

  void _openCall(String sessionId, String peerId) {
    QuickCallRepository.callInProgress = true;
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
        builder: (_) => QuickCallScreen(
            sessionId: sessionId, peerId: peerId, isCaller: false)));
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}