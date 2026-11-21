import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../../core/l10n/app_strings.dart';
import '../data/quick_call_repository.dart';

/// ★ Plan: Live two-way video call • Max 15 seconds • Optional audio
/// Manual End + Auto-End after 15s • NO recording/replay/download
class QuickCallScreen extends StatefulWidget {
  final String sessionId, peerId;
  final bool isCaller;
  const QuickCallScreen({super.key, required this.sessionId,
      required this.peerId, required this.isCaller});

  @override
  State<QuickCallScreen> createState() => _QuickCallScreenState();
}

class _QuickCallScreenState extends State<QuickCallScreen> {
  final _localR = RTCVideoRenderer();
  final _remoteR = RTCVideoRenderer();
  RTCPeerConnection? _pc;
  MediaStream? _stream;
  StreamSubscription? _sigSub;
  int _remaining = 15;
  Timer? _timer;
  bool _muted = false;
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  // ✅ fix: flutter_webrtc-এ RTCSessionDescription.fromMap নেই — manually বানাই
  RTCSessionDescription _descFromMap(Map<String, dynamic> p) =>
      RTCSessionDescription(
        p['sdp']?.toString(),
        p['type']?.toString(),
      );

  // ✅ fix: RTCIceCandidate.fromMap version-ভেদে unstable — manually বানাই
  RTCIceCandidate _iceFromMap(Map<String, dynamic> p) => RTCIceCandidate(
        p['candidate']?.toString() ?? '',
        p['sdpMid']?.toString(),
        (p['sdpMLineIndex'] as num?)?.toInt() ?? 0,
      );

  Future<void> _init() async {
    await _localR.initialize();
    await _remoteR.initialize();
    final s = await QuickCallRepository.settings();
    final wantCamera = s.autoCamera;
    _stream = await navigator.mediaDevices.getUserMedia({
      'video': wantCamera,
      'audio': true,
    });
    _localR.srcObject = _stream;

    _pc = await createPeerConnection({
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
      ],
    });
    _stream!.getTracks().forEach((t) => _pc!.addTrack(t, _stream!));
    _pc!.onTrack = (event) {
      if (mounted) setState(() => _remoteR.srcObject = event.streams[0]);
    };
    _pc!.onIceCandidate = (c) =>
        QuickCallRepository.sendSignal(widget.sessionId, 'ice', c.toMap());

    final seen = <int>{};
    _sigSub =
        QuickCallRepository.signalStream(widget.sessionId).listen((rows) {
      for (final r in rows) {
        final id = r['id'] as int;
        if (seen.contains(id)) continue;
        seen.add(id);
        _onSignal(r['kind'] as String,
            Map<String, dynamic>.from(r['payload'] as Map));
      }
    });

    if (widget.isCaller) {
      final offer = await _pc!.createOffer();
      await _pc!.setLocalDescription(offer);
      await QuickCallRepository.sendSignal(
          widget.sessionId, 'offer', offer.toMap());
    }
    _startTimer();
  }

  Future<void> _onSignal(String kind, Map<String, dynamic> p) async {
    try {
      if (kind == 'offer') {
        await _pc!.setRemoteDescription(_descFromMap(p));
        final answer = await _pc!.createAnswer();
        await _pc!.setLocalDescription(answer);
        await QuickCallRepository.sendSignal(
            widget.sessionId, 'answer', answer.toMap());
      } else if (kind == 'answer') {
        await _pc!.setRemoteDescription(_descFromMap(p));
      } else if (kind == 'ice') {
        await _pc!.addCandidate(_iceFromMap(p));
      } else if (kind == 'bye') {
        _finish();
      }
    } catch (_) {}
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_remaining <= 1) {
        t.cancel();
        _endCall(); // ★ Auto end after 15 seconds
      } else {
        setState(() => _remaining--);
      }
    });
  }

  Future<void> _endCall() async {
    if (_ended) return;
    _ended = true;
    try {
      await QuickCallRepository.sendSignal(widget.sessionId, 'bye', {});
    } catch (_) {}
    _finish();
  }

  void _finish() {
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sigSub?.cancel();
    _stream?.getTracks().forEach((t) => t.stop());
    _stream?.dispose();
    _pc?.close();
    _localR.dispose();
    _remoteR.dispose();
    QuickCallRepository.callInProgress = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope( // ✅ fix: WillPopScope deprecated
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (!didPop) await _endCall();
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(fit: StackFit.expand, children: [
            RTCVideoView(_remoteR,
                objectFit:
                    RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
            Positioned(
              top: 50, left: 0, right: 0,
              child: Column(children: [
                Text(
                    '${AppStrings.t('call_ends_in')} $_remaining s',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(AppStrings.t('quick_call'),
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12)),
              ]),
            ),
            Positioned(
              top: 100, right: 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 100, height: 140,
                  child: RTCVideoView(_localR,
                      mirror: true,
                      objectFit:
                          RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
                ),
              ),
            ),
            Positioned(
              bottom: 40, left: 0, right: 0,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                FloatingActionButton(
                  heroTag: 'mute',
                  backgroundColor: Colors.white24,
                  onPressed: () {
                    setState(() => _muted = !_muted);
                    _stream?.getAudioTracks()
                        .forEach((t) => t.enabled = !_muted);
                  },
                  child: Icon(_muted ? Icons.mic_off : Icons.mic,
                      color: Colors.white),
                ),
                FloatingActionButton(
                  heroTag: 'end',
                  backgroundColor: Colors.red,
                  onPressed: _endCall,
                  child: const Icon(Icons.call_end, color: Colors.white),
                ),
                const SizedBox(width: 56),
              ]),
            ),
          ]),
        ),
      );
}