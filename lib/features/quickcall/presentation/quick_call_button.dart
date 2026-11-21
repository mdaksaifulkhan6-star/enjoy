import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/widgets/state_views.dart';
import '../../ads/data/ads_repository.dart';
import '../../ads/presentation/borrow_ad_overlay.dart';
import '../data/quick_call_repository.dart';
import 'quick_call_screen.dart';

/// Quick Borrow Call বাটন — User Profile / Channel Profile-এ বসে
/// ★ Plan Flow: Engine (free 1/day → VIP → 5 Coin debit) →
/// Coin হলে 5-Second Ad → Call Authorization → Call (15s)
class QuickCallButton extends StatelessWidget {
  final String calleeId, calleeName;
  const QuickCallButton({super.key, required this.calleeId,
      required this.calleeName});

  Future<void> _start(BuildContext context) async {
    if (QuickCallRepository.callInProgress) return;
    final messenger = ScaffoldMessenger.of(context); // await-এর আগে capture

    // ★ Android runtime permission (camera/mic)
    final cam = await Permission.camera.request();
    final mic = await Permission.microphone.request();
    if (mic.isDenied) {
      messenger.showSnackBar(const SnackBar(
          content: Text('🎙️ Microphone permission দরকার')));
      return;
    }
    if (!context.mounted) return; // ✅ fix: async gap guard

    final res = await QuickCallRepository.requestCall(calleeId);
    if (!context.mounted) return; // ✅ fix
    if (!res.ok) {
      messenger.showSnackBar(
          SnackBar(content: Text(_errorBn(res.error ?? 'unknown'))));
      return;
    }

    // ২. ★ Coin path-এ applicable 5-second ad
    if (res.coinsSpent > 0) {
      final ad = await AdsRepository.getAd();
      if (context.mounted && ad != null) { // ✅ fix: mounted guard
        await BorrowAdOverlay.show(context, ad);
      }
    }
    if (!context.mounted) return; // ✅ fix

    QuickCallRepository.callInProgress = true;
    if (res.calleeAutoAccept && res.trusted) {
      await QuickCallRepository.respond(res.sessionId!, true);
      if (context.mounted) _open(context, res.sessionId!);
    } else {
      _open(context, res.sessionId!);
    }
  }

  void _open(BuildContext context, String sessionId) {
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
        builder: (_) => QuickCallScreen(
            sessionId: sessionId, peerId: calleeId, isCaller: true)));
  }

  String _errorBn(String e) => {
        'own_call': 'নিজেকে কল করা যায় না',
        'blocked': 'ব্যবহারকারী unavailable',
        'callee_unavailable': 'কোয়ায়েট মোড ON — কল করা যাবে না',
        'repeat': 'একটু আগেই কল হয়েছে — ৩০ সেকেন্ড পরে চেষ্টা করুন',
        'insufficient_coins': 'Coin নেই — ৫ Coin লাগবে',
        'login_required': 'লগইন করুন',
      }[e] ??
      e;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: () => _start(context),
        icon: const Icon(Icons.videocam, color: Colors.red),
        label: Text('📹 ${AppStrings.t('quick_call')} (15s)'),
      );
}

/// Call-এর আগের status দেখানোর ছোট view — ঐচ্ছিক ব্যবহার
class QuickCallStatusView extends StatelessWidget {
  const QuickCallStatusView({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: QuickCallRepository.status(),
        builder: (context, snap) {
          if (!snap.hasData) return AppStates.loading();
          final d = snap.data!;
          final free = (d['free_used_today'] as num?)?.toInt() ?? 0;
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('📹 ${AppStrings.t('quick_call')}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(free < 1
                    ? '✅ আজকের ফ্রি কল available (১/দিন)'
                    : 'ফ্রি কল শেষ — ${d['coins_per_call']} Coin/কল'),
                if (d['vip'] == true)
                  const Text('🌟 VIP — Unlimited Call'),
              ]);
        },
      );
}