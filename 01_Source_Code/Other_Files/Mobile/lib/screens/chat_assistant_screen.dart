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
import '../widgets/location_picker_sheet.dart';
import '../widgets/photo_picker_strip.dart';
import '../widgets/rich_message_text.dart';
import '../widgets/voice_waveform.dart';
import 'complaint_registration_screen.dart';
import 'submit_grievance_screen.dart';
import 'voice_assistant_screen.dart';

class ChatAssistantScreen extends StatefulWidget {
  final DemoStore store;
  final VoidCallback onViewTickets;

  const ChatAssistantScreen({
    super.key,
    required this.store,
    required this.onViewTickets,
  });

  @override
  State<ChatAssistantScreen> createState() => _ChatAssistantScreenState();
}

class _ChatAssistantScreenState extends State<ChatAssistantScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final AudioRecorder _recorder = AudioRecorder();

  List<AttachedPhoto> _pendingPhotos = [];
  ComplaintLocation? _pendingLocation;
  bool _isRecordingVoice = false;
  int _recordSeconds = 0;
  String? _recordingPath;
  Timer? _recordTimer;

  @override
  void dispose() {
    _recordTimer?.cancel();
    if (_isRecordingVoice) {
      _recorder.stop().catchError((_) => null);
    }
    _recorder.dispose();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _startInlineVoiceRecording() async {
    if (_isRecordingVoice || widget.store.isAiTyping) return;
    try {
      final ok = await _recorder.hasPermission();
      if (!ok) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission is required to record voice notes.')),
        );
        return;
      }
      final dir = await getTemporaryDirectory();
      final outPath = '${dir.path}/chat_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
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
      setState(() {
        _isRecordingVoice = true;
        _recordSeconds = 0;
        _recordingPath = outPath;
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || !_isRecordingVoice) {
          t.cancel();
          return;
        }
        setState(() => _recordSeconds++);
        if (_recordSeconds >= 60) {
          t.cancel();
          _stopAndSendInlineVoice();
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not start voice recording: $e')),
      );
    }
  }

  Future<void> _cancelInlineVoiceRecording() async {
    _recordTimer?.cancel();
    String? path = _recordingPath;
    if (_isRecordingVoice) {
      try {
        path = await _recorder.stop() ?? _recordingPath;
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _isRecordingVoice = false;
        _recordSeconds = 0;
        _recordingPath = null;
      });
    }
    if (path != null) {
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  Future<void> _stopAndSendInlineVoice() async {
    _recordTimer?.cancel();
    final elapsed = Duration(seconds: _recordSeconds > 0 ? _recordSeconds : 1);
    String? path = _recordingPath;
    if (_isRecordingVoice) {
      try {
        path = await _recorder.stop() ?? _recordingPath;
      } catch (_) {}
    }
    final photos = List<AttachedPhoto>.from(_pendingPhotos);
    final location = _pendingLocation;
    if (mounted) {
      setState(() {
        _isRecordingVoice = false;
        _recordSeconds = 0;
        _recordingPath = null;
        _pendingPhotos = [];
        _pendingLocation = null;
      });
    }
    if (path == null || path.isEmpty) return;
    final file = File(path);
    if (!await file.exists() || await file.length() < 512) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Voice note was too short. Hold and speak clearly.')),
        );
      }
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
      return;
    }

    _scrollToBottom();
    try {
      await widget.store.sendUserMessage(
        text: '',
        photos: photos,
        location: location,
        isVoice: true,
        voiceDuration: elapsed,
        audioFilePath: path,
      );
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _pendingPhotos = photos;
        _pendingLocation = location;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send voice note: $error')),
      );
    } finally {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 360,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final suffix = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $suffix';
  }

  Future<void> _sendMessage([String? overrideText]) async {
    final text = (overrideText ?? _inputCtrl.text).trim();
    if (text.isEmpty && _pendingPhotos.isEmpty && _pendingLocation == null) {
      return;
    }

    final photos = List<AttachedPhoto>.from(_pendingPhotos);
    final location = _pendingLocation;

    setState(() {
      if (overrideText == null) _inputCtrl.clear();
      _pendingPhotos = [];
      _pendingLocation = null;
    });

    _scrollToBottom();
    ComplaintDraft? poppedDraft;
    try {
      poppedDraft = await widget.store.sendUserMessage(
        text: text,
        photos: photos,
        location: location,
      );
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (overrideText == null) _inputCtrl.text = text;
        _pendingPhotos = photos;
        _pendingLocation = location;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send your message: $error')),
      );
      return;
    }

    // Auto-pop the Complaint Cart Card sheet when the complaint becomes ready
    // (location + issue captured, or user typed "summary" / "yes")
    if (mounted &&
        poppedDraft != null &&
        !poppedDraft.isRegistered &&
        (text.toLowerCase() == 'summary' ||
            text.toLowerCase() == 'yes' ||
            text.toLowerCase() == 'review' ||
            text.toLowerCase() == 'confirm')) {
      _openComplaintSheet(poppedDraft);
    }
  }

  Future<void> _pickComposerPhotos() async {
    final added = await showMultiPhotoOptionsSheet(context);
    if (added.isEmpty) return;
    setState(() => _pendingPhotos = [..._pendingPhotos, ...added]);
  }

  Future<void> _pickComposerLocation() async {
    final loc = await showLocationPickerSheet(
      context,
      initialLocation: _pendingLocation,
    );
    if (loc == null) return;
    setState(() => _pendingLocation = loc);
  }

  Future<void> _addPhotosToDraft(ComplaintDraft draft) async {
    final added = await showMultiPhotoOptionsSheet(context);
    if (added.isEmpty) return;
    try {
      await widget.store.addPhotosToDraft(draft, added);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not upload evidence photos: $error')),
      );
    }
  }

  Future<void> _addLocationToDraft(ComplaintDraft draft) async {
    final loc = await showLocationPickerSheet(
      context,
      initialLocation: draft.location,
    );
    if (loc == null) return;
    widget.store.updateActiveDraft(draft.copyWith(location: loc));
  }

  void _openComplaintSheet(ComplaintDraft draft) {
    showComplaintCartSheet(
      context: context,
      initialDraft: draft,
      onDraftUpdated: (updated) => widget.store.updateActiveDraft(updated),
      onProceedRegistration: _openRegistrationFlow,
    );
  }

  void _openVoiceAssistantScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VoiceAssistantScreen(
          store: widget.store,
          onSwitchToChat: () {},
          onGoTickets: widget.onViewTickets,
        ),
      ),
    );
  }

  void _openVoiceIntake() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubmitGrievanceScreen(
          api: widget.store.apiClient,
          initialLang: widget.store.language,
          onSubmitted: () {
            Navigator.of(context).pop();
            widget.onViewTickets();
          },
        ),
      ),
    );
  }

  void _openRegistrationFlow(ComplaintDraft draft) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ComplaintRegistrationScreen(
          store: widget.store,
          draft: draft,
          onDoneGoTickets: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
            widget.onViewTickets();
          },
        ),
      ),
    );
  }

  void _handleSuggestionTap(String suggestion) {
    final lower = suggestion.toLowerCase();
    final draft = widget.store.activeDraft;
    if (lower.contains('add location')) {
      if (draft != null) {
        _addLocationToDraft(draft);
      } else {
        _pickComposerLocation();
      }
      return;
    }
    if (lower.contains('upload photo')) {
      if (draft != null) {
        _addPhotosToDraft(draft);
      } else {
        _pickComposerPhotos();
      }
      return;
    }
    if (lower.contains('registration card') && draft != null) {
      _openComplaintSheet(draft);
      return;
    }
    if (lower.contains('view my complaints')) {
      widget.onViewTickets();
      return;
    }
    if (lower.contains('start new complaint')) {
      widget.store.startNewChat();
      return;
    }
    if (lower.contains('mark as urgent') && draft != null) {
      widget.store.updateActiveDraft(draft.copyWith(urgency: 'URGENT'));
      _sendMessage('Please mark this complaint as URGENT priority.');
      return;
    }
    _sendMessage(suggestion);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final messages = widget.store.messages;
        final draft = widget.store.activeDraft;

        return Scaffold(
          backgroundColor: AppColors.bgCanvas,
          body: SafeArea(
            child: Column(
              children: [
                // Clean ChatGPT-style top header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const AiOrbWidget(
                        size: 34,
                        style: AiOrbStyle.mini,
                        showShadow: false,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Samadhan AI',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                const Flexible(
                                  child: Text(
                                    'AI intake · Photo evidence',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.inkSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Show Card pill only after AI finishes gathering details & marks the card ready
                      if (draft != null &&
                          !draft.isRegistered &&
                          messages.any((m) => m.complaintCard?.draftId == draft.draftId))
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: InkWell(
                            onTap: () => _openComplaintSheet(draft),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: AppColors.buttonGradient,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.shopping_bag_outlined,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Card',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      IconButton(
                        tooltip: 'Fill complaint manually',
                        onPressed: _openVoiceIntake,
                        icon: const Icon(
                          Icons.edit_note_rounded,
                          color: AppColors.inkPrimary,
                          size: 24,
                        ),
                      ),
                      IconButton(
                        tooltip: 'New Chat',
                        onPressed: widget.store.startNewChat,
                        icon: const Icon(
                          Icons.maps_ugc_outlined,
                          color: AppColors.inkPrimary,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),

                // Message Stream or Centered Welcome
                Expanded(
                  child: messages.isEmpty
                      ? _buildEmptyWelcome()
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                          itemCount:
                              messages.length +
                              (widget.store.isAiTyping ? 1 : 0),
                          itemBuilder: (ctx, i) {
                            if (i >= messages.length) {
                              return const _TypingIndicatorBubble();
                            }
                            final msg = messages[i];
                            return _buildMessageItem(msg);
                          },
                        ),
                ),

                // Floating bottom composer bar with Multi-Photo tray + Location pill
                _buildComposerBar(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyWelcome() {
    final starters = [
      (
        'Big pothole near Shivaji Nagar Chowk',
        Icons.edit_road_rounded,
        const Color(0xFFEA580C),
      ),
      (
        'Water pipe leaking near Vazirabad school',
        Icons.water_drop_rounded,
        const Color(0xFF0284C7),
      ),
      (
        'Streetlights not working in CIDCO Sector 3',
        Icons.lightbulb_rounded,
        const Color(0xFFCA8A04),
      ),
      (
        'Garbage overflowing on Station Road',
        Icons.delete_sweep_rounded,
        const Color(0xFF059669),
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
      child: Column(
        children: [
          const SizedBox(height: 8),
          const AiOrbWidget(size: 112, style: AiOrbStyle.mascot),
          const SizedBox(height: 6),
          const Text(
            'How can I help file\nyour complaint?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.inkPrimary,
              letterSpacing: -0.5,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Type, speak with Voice AI, upload multiple photos,\nand pin the exact spot to build a ready complaint card.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.inkSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: _openVoiceIntake,
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('Fill complaint details manually'),
          ),
          const SizedBox(height: 12),
          // Quick Voice Card
          InkWell(
            onTap: _openVoiceAssistantScreen,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF5F1FF), Color(0xFFFFEFF6)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.violet.withValues(alpha: 0.25),
                ),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: AppColors.violet,
                    child: Icon(
                      Icons.mic_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Speak with Voice Assistant',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                        Text(
                          'Describe your issue hands-free in EN / MR / HI',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: AppColors.violet,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...starters.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: InkWell(
                onTap: () => _sendMessage(s.$1),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(s.$2, color: s.$3, size: 19),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.$1,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.north_east_rounded,
                        size: 16,
                        color: AppColors.inkMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageItem(ChatMessage msg) {
    final isUser = msg.sender == ChatSender.user;
    if (isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16, left: 42),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(6),
                ),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (msg.isVoiceMessage) ...[
                    VoiceMessageWaveform(
                      duration: msg.voiceDuration ?? const Duration(seconds: 6),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    msg.text,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.inkPrimary,
                      height: 1.4,
                    ),
                  ),
                  if (msg.location != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.violetSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 14,
                            color: AppColors.violet,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              msg.location!.shortLabel,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.violet,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (msg.photos.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: msg.photos
                          .map(
                            (p) => ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                p.bytes,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(msg.timestamp),
              style: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
            ),
          ],
        ),
      );
    }

    // Assistant message (matching Image 1 & 2 right phone!)
    return Padding(
      padding: const EdgeInsets.only(bottom: 18, right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AiOrbWidget(
                size: 26,
                style: AiOrbStyle.mini,
                showShadow: false,
              ),
              const SizedBox(width: 8),
              const Text(
                'AI-Assistant',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _formatTime(msg.timestamp),
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: msg.isGuardrail
                  ? AppColors.warningSoft
                  : AppColors.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
              border: Border.all(
                color: msg.isGuardrail
                    ? AppColors.warning.withValues(alpha: 0.35)
                    : AppColors.border,
              ),
              boxShadow: AppColors.cardShadow,
            ),
            child: RichMessageText(
              text: msg.text,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.inkPrimary,
                height: 1.45,
              ),
              boldStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.violetDeep,
              ),
            ),
          ),

          // Pop-up Complaint Cart Card right inside chat!
          if (msg.complaintCard != null)
            ComplaintCartCard(
              draft: msg.complaintCard!,
              onOpenSheet: () => _openComplaintSheet(msg.complaintCard!),
              onProceedRegister: () =>
                  _openRegistrationFlow(msg.complaintCard!),
              onAddPhotos: () => _addPhotosToDraft(msg.complaintCard!),
              onAddLocation: () => _addLocationToDraft(msg.complaintCard!),
            ),

          if (msg.quickSuggestions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: msg.quickSuggestions.map((s) {
                return InkWell(
                  onTap: () => _handleSuggestionTap(s),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.violet.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Text(
                      s,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.violet,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildComposerBar() {
    final hasAttachments =
        _pendingPhotos.isNotEmpty || _pendingLocation != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Attached multi-images & location tray
          if (hasAttachments) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_pendingLocation != null)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: _pendingPhotos.isNotEmpty ? 8 : 0,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.violetSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 15,
                              color: AppColors.violet,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                _pendingLocation!.shortLabel,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.violet,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _pendingLocation = null),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: AppColors.violet,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_pendingPhotos.isNotEmpty)
                    MultiPhotoStrip(
                      itemSize: 56,
                      photos: _pendingPhotos,
                      onAddTap: _pickComposerPhotos,
                      onRemove: (id) => setState(
                        () => _pendingPhotos = _pendingPhotos
                            .where((p) => p.id != id)
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),
          ],

          // Rounded floating composer pill (switches smoothly to inline voice recording UI)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: _isRecordingVoice ? const Color(0xFFFFF1F5) : AppColors.surface,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: _isRecordingVoice
                    ? AppColors.magenta.withValues(alpha: 0.45)
                    : AppColors.border,
              ),
              boxShadow: AppColors.softShadow(
                color: _isRecordingVoice ? AppColors.magenta : AppColors.violet,
                opacity: _isRecordingVoice ? 0.18 : 0.10,
                blur: 20,
                y: 6,
              ),
            ),
            child: _isRecordingVoice
                ? Row(
                    children: [
                      IconButton(
                        tooltip: 'Cancel recording',
                        onPressed: _cancelInlineVoiceRecording,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.inkSecondary,
                          size: 22,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.magenta,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatDuration(_recordSeconds),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.magenta,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Recording voice note...',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _stopAndSendInlineVoice,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.buttonGradient,
                            boxShadow: AppColors.softShadow(
                              color: AppColors.magenta,
                              opacity: 0.34,
                              blur: 14,
                              y: 4,
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_upward_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      IconButton(
                        tooltip: 'Upload multiple images',
                        onPressed: _pickComposerPhotos,
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          color: AppColors.inkSecondary,
                          size: 22,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        tooltip: 'Add location',
                        onPressed: _pickComposerLocation,
                        icon: Icon(
                          Icons.location_on_outlined,
                          color: _pendingLocation != null
                              ? AppColors.success
                              : AppColors.violet,
                          size: 22,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      Expanded(
                        child: TextField(
                          controller: _inputCtrl,
                          minLines: 1,
                          maxLines: 3,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _sendMessage(),
                          decoration: const InputDecoration(
                            hintText: 'Message Samadhan AI...',
                            filled: false,
                            isDense: true,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _inputCtrl,
                        builder: (_, val, _) {
                          final canSend =
                              val.text.trim().isNotEmpty || hasAttachments;
                          return GestureDetector(
                            onTap: canSend
                                ? () => _sendMessage()
                                : _startInlineVoiceRecording,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: canSend ? AppColors.buttonGradient : null,
                                color: canSend ? null : AppColors.violet,
                                boxShadow: AppColors.softShadow(
                                  color: canSend
                                      ? AppColors.magenta
                                      : AppColors.violet,
                                  opacity: 0.30,
                                  blur: 14,
                                  y: 4,
                                ),
                              ),
                              child: Icon(
                                canSend
                                    ? Icons.arrow_upward_rounded
                                    : Icons.mic_rounded,
                                color: Colors.white,
                                size: 21,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatefulWidget {
  const _TypingIndicatorBubble();

  @override
  State<_TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<_TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          const AiOrbWidget(
            size: 26,
            style: AiOrbStyle.mini,
            showShadow: false,
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final active = ((_ctrl.value * 3).floor() % 3) == i;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active
                            ? AppColors.violet
                            : AppColors.borderStrong,
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
