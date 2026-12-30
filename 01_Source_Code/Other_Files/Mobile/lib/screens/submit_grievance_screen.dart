import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../l10n/ui_strings.dart';
import '../models/demo_models.dart';
import '../models/grievance_models.dart';
import '../services/api_client.dart';
import '../widgets/photo_picker_strip.dart';

class SubmitGrievanceScreen extends StatefulWidget {
  final SamadhanApiClient api;
  final String initialLang;
  final VoidCallback onSubmitted;

  const SubmitGrievanceScreen({
    super.key,
    required this.api,
    required this.initialLang,
    required this.onSubmitted,
  });

  @override
  State<SubmitGrievanceScreen> createState() => _SubmitGrievanceScreenState();
}

class _SubmitGrievanceScreenState extends State<SubmitGrievanceScreen> {
  final _textCtrl = TextEditingController();
  final _localityCtrl = TextEditingController();
  final _descConfirmCtrl = TextEditingController();
  final AudioRecorder _recorder = AudioRecorder();

  late String _lang;
  bool _recording = false;
  String? _audioPath;
  bool _busy = false;
  String? _error;
  List<AttachedPhoto> _pendingPhotos = [];
  int _uploadedPhotoCount = 0;
  final Set<String> _uploadedPhotoIds = {};

  List<CategoryPolicy> _categories = const [];
  IntakeDraftResponse? _draft;
  bool _forceShowGate = false;
  final List<Map<String, dynamic>> _chatLog = [
    {
      'sender': 'assistant',
      'text':
          'नमस्कार! मी JanSparsh जिल्हा तक्रार सहाय्यक आहे. तुमची नागरी तक्रार सांगा किंवा GRV-... ट्रॅकिंग कोड पाठवा.',
      'guardrail': false,
    },
  ];
  String? _selectedCatId;
  String? _selectedTaluka;

  @override
  void initState() {
    super.initState();
    _lang = const {'en', 'hi', 'mr'}.contains(widget.initialLang)
        ? widget.initialLang
        : 'mr';
    _loadCategories();
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _localityCtrl.dispose();
    _descConfirmCtrl.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await widget.api.listCategories();
      if (mounted) setState(() => _categories = cats);
    } catch (_) {
      // Categories still populate after login / draft
    }
  }

  Future<void> _toggleRecording() async {
    setState(() => _error = null);
    if (_recording) {
      final path = await _recorder.stop();
      setState(() {
        _recording = false;
        _audioPath = path;
      });
      return;
    }

    final allowed = await _recorder.hasPermission();
    if (!allowed) {
      setState(() => _error = 'Microphone permission denied.');
      return;
    }
    final dir = await getTemporaryDirectory();
    final outPath =
        '${dir.path}/complaint_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: outPath,
    );
    setState(() => _recording = true);
  }

  Future<void> _analyzeDraft() async {
    final msgText = _textCtrl.text.trim();
    if (msgText.isEmpty && _audioPath == null) {
      setState(() => _error = 'Enter complaint text or record voice first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _chatLog.add({
        'sender': 'citizen',
        'text': msgText.isNotEmpty ? msgText : 'Voice recording attached',
        'guardrail': false,
      });
    });
    try {
      final res = await widget.api.createIntakeDraft(
        text: msgText,
        languageHint: _lang,
        draftId: _draft?.draftId,
        audioFilePath: _audioPath,
      );
      final isOutOfScope = res.extraction.intentScope == 'OUT_OF_SCOPE';
      final isTrack = res.extraction.intentScope == 'TRACK_GRIEVANCE';
      final reply = res.extraction.assistantReplyLocalized.isNotEmpty
          ? res.extraction.assistantReplyLocalized
          : res.extraction.confirmationPromptLocalized;
      setState(() {
        _chatLog.add({
          'sender': 'assistant',
          'text': reply,
          'guardrail': isOutOfScope,
        });
        if (!isOutOfScope && !isTrack && res.draftId != null) {
          _draft = res;
          _selectedCatId = res.extraction.suggestedCategoryId;
          _selectedTaluka =
              AppStrings.talukas.contains(res.extraction.broadLocationTaluka)
              ? res.extraction.broadLocationTaluka
              : null;
          _localityCtrl.text = res.extraction.broadLocationLocality ?? '';
          _descConfirmCtrl.text = res.extraction.originalText;
        }
        _textCtrl.clear();
        _audioPath = null;
      });
      if (!isOutOfScope && res.draftId != null) {
        await _uploadPendingPhotos(res.draftId!);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickEvidencePhotos() async {
    final photos = await showMultiPhotoOptionsSheet(context);
    if (photos.isEmpty || !mounted) return;
    final draftId = _draft?.draftId;
    if (draftId == null) {
      setState(() => _pendingPhotos = [..._pendingPhotos, ...photos]);
      return;
    }
    setState(() => _busy = true);
    try {
      for (final photo in photos) {
        await widget.api.uploadPhotoAttachment(draftId: draftId, photo: photo);
        _uploadedPhotoIds.add(photo.id);
      }
      if (mounted) {
        setState(() => _uploadedPhotoCount = _uploadedPhotoIds.length);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadPendingPhotos(String draftId) async {
    for (final photo in List<AttachedPhoto>.from(_pendingPhotos)) {
      if (_uploadedPhotoIds.contains(photo.id)) continue;
      await widget.api.uploadPhotoAttachment(draftId: draftId, photo: photo);
      _uploadedPhotoIds.add(photo.id);
      if (mounted) {
        setState(() {
          _uploadedPhotoCount = _uploadedPhotoIds.length;
          _pendingPhotos = _pendingPhotos
              .where((pending) => pending.id != photo.id)
              .toList();
        });
      }
    }
  }

  Future<void> _confirmSubmit() async {
    if (_draft?.draftId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final grv = await widget.api.submitGrievance(
        draftId: _draft!.draftId!,
        idempotencyKey: 'flutter-${const Uuid().v4()}',
        confirmedCategoryId: _selectedCatId,
        confirmedTaluka: _selectedTaluka,
        confirmedLocality: _localityCtrl.text.trim(),
        confirmedDescription: _descConfirmCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Submitted ${grv.trackingCode} (${grv.status})'),
        ),
      );
      _textCtrl.clear();
      _localityCtrl.clear();
      _descConfirmCtrl.clear();
      setState(() {
        _draft = null;
        _forceShowGate = false;
        _audioPath = null;
        _pendingPhotos = [];
        _uploadedPhotoIds.clear();
        _uploadedPhotoCount = 0;
        _chatLog.removeRange(1, _chatLog.length);
      });
      widget.onSubmitted();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppStrings.labels(_lang);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6FC),
      appBar: AppBar(title: const Text('Submit a complaint')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'mr', label: Text('मराठी')),
                ButtonSegment(value: 'hi', label: Text('हिन्दी')),
                ButtonSegment(value: 'en', label: Text('English')),
              ],
              selected: {_lang},
              onSelectionChanged: (s) => setState(() => _lang = s.first),
            ),
            const SizedBox(height: 14),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(color: Colors.red.shade900, fontSize: 13),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _textCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: labels['describeHint'],
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            MultiPhotoStrip(
              itemSize: 72,
              photos: _pendingPhotos,
              onAddTap: _pickEvidencePhotos,
              onRemove: (id) => setState(() {
                _pendingPhotos = _pendingPhotos
                    .where((photo) => photo.id != id)
                    .toList();
              }),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickEvidencePhotos,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                _uploadedPhotoCount > 0
                    ? 'Add evidence photos ($_uploadedPhotoCount attached)'
                    : 'Add evidence photos',
              ),
            ),
            if (_pendingPhotos.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${_pendingPhotos.length} photo(s) will be uploaded with your complaint.',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final msg in _chatLog)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: msg['sender'] == 'citizen'
                            ? const Color(0xFF0F172A)
                            : (msg['guardrail'] == true
                                  ? Colors.amber.shade50
                                  : Colors.white),
                        borderRadius: BorderRadius.circular(10),
                        border: msg['sender'] == 'citizen'
                            ? null
                            : Border.all(
                                color: msg['guardrail'] == true
                                    ? Colors.amber.shade300
                                    : Colors.grey.shade300,
                              ),
                      ),
                      child: Text(
                        msg['text'] as String,
                        style: TextStyle(
                          fontSize: 13,
                          color: msg['sender'] == 'citizen'
                              ? Colors.white
                              : Colors.black87,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _toggleRecording,
                    icon: Icon(_recording ? Icons.stop : Icons.mic),
                    label: Text(
                      _recording
                          ? labels['recordStop']!
                          : labels['recordStart']!,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _busy ? null : _analyzeDraft,
                    child: Text(
                      _busy ? 'Processing...' : labels['analyzeBtn']!,
                    ),
                  ),
                ),
              ],
            ),
            if (_audioPath != null) ...[
              const SizedBox(height: 8),
              Text(
                'Voice audio attached.',
                style: TextStyle(color: Colors.green.shade800, fontSize: 12),
              ),
            ],
            if (_draft?.draftId != null &&
                (!_draft!.extraction.readyToSubmit && !_forceShowGate)) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() => _forceShowGate = true),
                  child: const Text('Fill confirmation form manually'),
                ),
              ),
            ],
            if (_draft?.draftId != null &&
                (_draft!.extraction.readyToSubmit || _forceShowGate)) ...[
              const SizedBox(height: 18),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.blue.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        labels['confirmTitle']!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _draft!.extraction.confirmationPromptLocalized,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                      if (_draft!.extraction.missingFields.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(8),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Missing fields: ${_draft!.extraction.missingFields.join(', ')}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      if (_categories.isNotEmpty)
                        DropdownButtonFormField<String>(
                          initialValue:
                              _categories.any(
                                (c) => c.categoryId == _selectedCatId,
                              )
                              ? _selectedCatId
                              : _categories.first.categoryId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(),
                          ),
                          items: _categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.categoryId,
                                  child: Text(
                                    '${c.categoryId} · ${c.subcategory}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _selectedCatId = v),
                        ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedTaluka,
                        decoration: const InputDecoration(
                          labelText: 'Taluka',
                          border: OutlineInputBorder(),
                        ),
                        items: AppStrings.talukas
                            .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _selectedTaluka = v),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _localityCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Locality / Ward',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _descConfirmCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Confirmed Description',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _busy ? null : _confirmSubmit,
                        child: Text(labels['submitFinal']!),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
