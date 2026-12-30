import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../models/demo_models.dart';
import '../services/demo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_orb.dart';
import '../widgets/complaint_cart_card.dart';
import '../widgets/voice_waveform.dart';
import 'complaint_registration_screen.dart';

/// Full-screen Voice Assistant backed by real on-device AAC/M4A recording
/// and the backend's free Groq Whisper STT (`whisper-large-v3`).
class VoiceAssistantScreen extends StatefulWidget {
  final DemoStore store;
  final VoidCallback onSwitchToChat;
  final VoidCallback onGoTickets;

  const VoiceAssistantScreen({
    super.key,
    required this.store,
    required this.onSwitchToChat,
    required this.onGoTickets,
  });

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  VoiceOrbState _orbState = VoiceOrbState.idle;
  String _leadText = 'Tap the mic and tell me';
  String _mutedText = 'what civic issue you want to report today (MR / HI / EN).';
  String? _activeRecordingPath;
  int _elapsedSeconds = 0;
  ComplaintDraft? _craftedDraft;
  Timer? _elapsedTimer;
  bool _recordingReal = false;
  bool _busy = false;

  static const int _maxRecordSeconds = 60;

  static const List<String> _sampleVoiceComplaints = [
    'Big pothole near Shivaji Nagar Chowk causing accidents since 3 days',
    'Clean water pipe is leaking near Vazirabad Municipal School',
    'Streetlights are off on CIDCO Ring Road Sector 3 at night',
  ];

  @override
  void initState() {
    super.initState();
    _craftedDraft = widget.store.activeDraft;
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    if (_recordingReal) {
      _recorder.stop().catchError((_) => null);
    }
    _recorder.dispose();
    super.dispose();
  }

  String _formatElapsed(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _toggleMic() async {
    if (_busy) return;
    if (_orbState == VoiceOrbState.listening) {
      await _finishListening();
      return;
    }

    try {
      final ok = await _recorder.hasPermission();
      if (!ok) {
        if (!mounted) return;
        setState(() {
          _orbState = VoiceOrbState.idle;
          _leadText = 'Microphone permission required';
          _mutedText = 'Allow microphone access in app settings and try again.';
        });
        return;
      }

      final dir = await getTemporaryDirectory();
      final outPath =
          '${dir.path}/voice_complaint_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 16000,
          bitRate: 64000,
          numChannels: 1,
        ),
        path: outPath,
      );

      if (!mounted) return;
      _activeRecordingPath = outPath;
      _recordingReal = true;
      _elapsedSeconds = 0;
      setState(() {
        _orbState = VoiceOrbState.listening;
        _leadText = 'Listening... 00:00';
        _mutedText = 'Speak clearly in Marathi, Hindi, or English. Tap stop when done.';
      });

      _elapsedTimer?.cancel();
      _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || _orbState != VoiceOrbState.listening) {
          t.cancel();
          return;
        }
        _elapsedSeconds++;
        if (_elapsedSeconds >= _maxRecordSeconds) {
          t.cancel();
          _finishListening();
          return;
        }
        setState(() {
          _leadText = 'Listening... ${_formatElapsed(_elapsedSeconds)}';
        });
      });
    } catch (e) {
      _recordingReal = false;
      if (!mounted) return;
      setState(() {
        _orbState = VoiceOrbState.idle;
        _leadText = 'Could not start recording';
        _mutedText = 'Check microphone availability or try a quick example below.';
      });
    }
  }

  Future<void> _triggerSamplePhrase(String phrase) async {
    if (_busy || _recordingReal) return;
    setState(() {
      _orbState = VoiceOrbState.thinking;
      _leadText = 'Processing example...';
      _mutedText = phrase;
      _busy = true;
    });
    await _sendToBackend(text: phrase, duration: const Duration(seconds: 5));
  }

  Future<void> _finishListening() async {
    _elapsedTimer?.cancel();
    String? stoppedPath = _activeRecordingPath;
    final recordedDuration = Duration(seconds: _elapsedSeconds > 0 ? _elapsedSeconds : 1);

    if (_recordingReal) {
      try {
        stoppedPath = await _recorder.stop() ?? _activeRecordingPath;
      } catch (_) {}
      _recordingReal = false;
    }

    if (stoppedPath == null || stoppedPath.isEmpty) {
      if (!mounted) return;
      setState(() {
        _orbState = VoiceOrbState.idle;
        _leadText = 'Tap the mic to start';
        _mutedText = 'No audio file was captured. Please try again.';
      });
      return;
    }

    final file = File(stoppedPath);
    if (!await file.exists() || await file.length() < 512) {
      if (!mounted) return;
      setState(() {
        _orbState = VoiceOrbState.idle;
        _leadText = 'Recording too short';
        _mutedText = 'Please hold for a moment and describe your issue clearly.';
      });
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
      return;
    }

    if (!mounted) return;
    setState(() {
      _busy = true;
      _orbState = VoiceOrbState.thinking;
      _leadText = 'Transcribing your voice...';
      _mutedText = 'Using Whisper STT (Marathi / Hindi / English)';
    });

    await _sendToBackend(
      text: '',
      audioFilePath: stoppedPath,
      duration: recordedDuration,
    );

    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
    _activeRecordingPath = null;
  }

  Future<void> _sendToBackend({
    required String text,
    String? audioFilePath,
    required Duration duration,
  }) async {
    try {
      await widget.store.sendUserMessage(
        text: text,
        isVoice: true,
        audioFilePath: audioFilePath,
        voiceDuration: duration,
      );

      final draft = widget.store.activeDraft;
      final msgs = widget.store.messages;
      final lastAssistant = msgs.reversed
          .where((m) => m.sender == ChatSender.assistant)
          .map((m) => m.text)
          .firstOrNull;
      final lastUser = msgs.reversed
          .where((m) => m.sender == ChatSender.user)
          .map((m) => m.text)
          .firstOrNull;

      if (!mounted) return;
      setState(() {
        _orbState = VoiceOrbState.speaking;
        _craftedDraft = draft;
        _leadText = (lastUser != null && lastUser.isNotEmpty)
            ? '"$lastUser"'
            : 'Voice complaint processed!';
        _mutedText = (lastAssistant != null && lastAssistant.isNotEmpty)
            ? lastAssistant
            : (draft != null
                ? 'Assigned to ${draft.departmentName}. Review details or tap mic to add more.'
                : 'Tap the mic to continue.');
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _orbState = VoiceOrbState.idle;
        _leadText = 'Could not process voice note';
        _mutedText = error.toString();
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _reviewDraft() {
    final draft = _craftedDraft;
    if (draft == null) return;
    showComplaintCartSheet(
      context: context,
      initialDraft: draft,
      onDraftUpdated: (updated) {
        widget.store.updateActiveDraft(updated);
        if (mounted) setState(() => _craftedDraft = updated);
      },
      onProceedRegistration: (readyDraft) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ComplaintRegistrationScreen(
              store: widget.store,
              draft: readyDraft,
              onDoneGoTickets: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
                widget.onGoTickets();
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final langLabel = widget.store.language.toUpperCase();
    final isActive = _orbState == VoiceOrbState.listening || _orbState == VoiceOrbState.speaking;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.voiceBackdrop),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar matching Image 3
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isActive ? AppColors.magenta : AppColors.violet,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            _orbState == VoiceOrbState.listening
                                ? 'Listening...'
                                : (_orbState == VoiceOrbState.thinking
                                    ? 'Thinking...'
                                    : (_orbState == VoiceOrbState.speaking ? 'AI Speaking' : 'Voice Assistant')),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.magenta,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        final next = widget.store.language == 'en'
                            ? 'mr'
                            : (widget.store.language == 'mr' ? 'hi' : 'en');
                        widget.store.setLanguage(next);
                        setState(() {});
                      },
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          langLabel,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.inkPrimary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(flex: 1),

              // Breathing dreamy petal aura orb (matching Image 3!)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AiOrbWidget(
                    size: 190,
                    style: AiOrbStyle.voiceAura,
                    voiceState: _orbState,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Dynamic two-tone transcript text (matching Image 3!)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    Text(
                      _leadText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkPrimary,
                        letterSpacing: -0.4,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _mutedText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkMuted,
                        letterSpacing: -0.2,
                        height: 1.32,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Live equalizer bars
              LiveVoiceBars(active: isActive),

              const Spacer(flex: 1),

              // Pop-up Complaint Ready Card CTA right after voice capture!
              if (_craftedDraft != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
                  child: InkWell(
                    onTap: _reviewDraft,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.violet.withValues(alpha: 0.3)),
                        boxShadow: AppColors.softShadow(color: AppColors.violet, opacity: 0.16, blur: 24, y: 10),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: AppColors.buttonGradient,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _craftedDraft!.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.inkPrimary),
                                ),
                                Text(
                                  '${_craftedDraft!.departmentName} · Tap to review & register',
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.violet, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_rounded, color: AppColors.violet),
                        ],
                      ),
                    ),
                  ),
                )
              else
                // Quick tappable voice prompts for effortless demo
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: SizedBox(
                    height: 36,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      itemCount: _sampleVoiceComplaints.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final label = i == 0 ? 'Speak: Pothole' : (i == 1 ? 'Speak: Water Leak' : 'Speak: Streetlight');
                        return ActionChip(
                          avatar: const Icon(Icons.mic_rounded, size: 14, color: AppColors.violet),
                          label: Text(label),
                          backgroundColor: AppColors.surface.withValues(alpha: 0.9),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkPrimary),
                          onPressed: () => _triggerSamplePhrase(_sampleVoiceComplaints[i]),
                        );
                      },
                    ),
                  ),
                ),

              // Bottom controls matching Image 3: Keyboard | Big Mic Circle | Close X
              Padding(
                padding: const EdgeInsets.fromLTRB(34, 6, 34, 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CircleIconButton(
                      icon: Icons.keyboard_alt_outlined,
                      size: 52,
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onSwitchToChat();
                      },
                    ),
                    GestureDetector(
                      onTap: _toggleMic,
                      child: Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isActive ? AppColors.magenta.withValues(alpha: 0.16) : AppColors.magentaSoft,
                          border: Border.all(
                            color: isActive ? AppColors.magenta.withValues(alpha: 0.5) : AppColors.magenta.withValues(alpha: 0.25),
                            width: isActive ? 2.5 : 1.5,
                          ),
                          boxShadow: AppColors.softShadow(
                            color: AppColors.magenta,
                            opacity: isActive ? 0.34 : 0.16,
                            blur: 28,
                            y: 10,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: isActive ? AppColors.buttonGradient : null,
                              color: isActive ? null : Colors.white.withValues(alpha: 0.85),
                            ),
                            child: Icon(
                              isActive ? Icons.stop_rounded : Icons.mic_none_rounded,
                              color: isActive ? Colors.white : AppColors.magenta,
                              size: 30,
                            ),
                          ),
                        ),
                      ),
                    ),
                    _CircleIconButton(
                      icon: Icons.close_rounded,
                      size: 52,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.cardShadow,
          ),
          child: Icon(icon, color: AppColors.inkPrimary, size: size * 0.45),
        ),
      ),
    );
  }
}
