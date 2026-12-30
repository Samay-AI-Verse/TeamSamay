import 'dart:math';

import 'package:uuid/uuid.dart';

import '../models/demo_models.dart';

class AiTurnResult {
  final String reply;
  final ComplaintDraft? draft;
  final List<String> suggestions;
  final bool shouldPopCard;
  final bool isGuardrail;

  const AiTurnResult({
    required this.reply,
    this.draft,
    this.suggestions = const [],
    this.shouldPopCard = false,
    this.isGuardrail = false,
  });
}

/// Smart offline conversational grievance engine supporting
/// English, Hinglish, Hindi, and Marathi with natural multi-turn intake.
class DemoAiEngine {
  static const _uuid = Uuid();

  static bool isHinglish(String text) {
    final lower = text.toLowerCase();
    return _hasAny(lower, [
      'hai', 'he ', 'nahi', 'nai', 'gali', 'hamare', 'hamree', 'hamari',
      'mere', 'mera', 'meri', 'aap', 'bhai', 'bro', 'yaar', 'bahut', 'bhot',
      'abhi', 'abhii', 'bani', 'banai', 'kam ', 'kaam', 'aane', 'jane',
      'raha', 'rahi', 'rahii', 'kuch', 'karo', 'please bro', 'probelm',
      'paani', 'sadak', 'bijli', 'kachra', 'naali', 'gat', 'band', 'toot',
      'tut', 'ganda', 'dikkat', 'samasya', 'shikayat', 'kardo', 'haan', 'han',
      'wala', 'wali', 'sari', 'bahot', 'kya', 'kaise', 'kidhar', 'kahan',
      'tak ', 'hua', 'hui', 'nahin', 'nayi', 'naya', 'purana',
    ]);
  }

  static bool _hasSpecificIssueKeyword(String text) {
    final lower = text.toLowerCase();
    return _hasAny(lower, [
      // Roads & construction
      'road', 'pothole', 'potholes', 'construction', 'contrucation', 'under construction',
      'under contrucation', 'highway', 'street', 'footpath', 'sadak', 'rasta', 'raste',
      'khadda', 'khadde', 'tuta', 'toota', 'damaged', 'broken road', 'bani nai', 'bani nahi',
      'aane jane', 'traffic', 'bump', 'pit', 'रस्ता', 'खड्डा', 'सड़क', 'गड्ढा',
      // Water
      'water', 'pipe', 'pipeline', 'leak', 'leaking', 'tap', 'supply', 'drain',
      'paani', 'pani', 'nal', 'tank', 'borewell', 'पाणी', 'नळ', 'गळती', 'पानी', 'पाइप',
      // Electricity / Streetlight
      'light', 'lights', 'streetlight', 'lamp', 'bulb', 'dark', 'electric',
      'electricity', 'power', 'pole', 'wire', 'spark', 'bijli', 'andhera', 'light band',
      'वीज', 'दिवे', 'अंधार', 'बिजली', 'लाइट', 'खंभा',
      // Sanitation / Garbage
      'garbage', 'trash', 'waste', 'dustbin', 'dirty', 'clean', 'cleaning',
      'smell', 'kachra', 'gंदगी', 'gandagi', 'safai', 'badbu', 'कचरा', 'स्वच्छता', 'कूड़ा', 'गंदगी',
      // Drainage / Sewage
      'sewer', 'sewage', 'gutter', 'overflow', 'flood', 'waterlog', 'blocked',
      'nala', 'naali', 'nali', 'gatar', 'choke', 'नाली', 'गटार', 'नाला', 'सीवर', 'जलभराव',
      // Safety / Sensitive
      'bribe', 'corrupt', 'corruption', 'harass', 'threat', 'unsafe', 'crime',
      'fraud', 'lishwat', 'rishwat', 'laach', 'dhoka', 'dhamki',
      'लाच', 'भ्रष्टाचार', 'धमकी', 'सुरक्षा', 'रिश्वत',
    ]);
  }

  static ComplaintCategoryMeta detectCategory(String text) {
    final lower = text.toLowerCase();
    if (_hasAny(lower, ['water', 'pipe', 'leak', 'tap', 'supply', 'paani', 'pani', 'nal', 'पाणी', 'नळ', 'गळती', 'पानी', 'पाइप'])) {
      return CivicCatalog.byId('C004');
    }
    if (_hasAny(lower, ['light', 'lamp', 'bulb', 'dark', 'electric', 'power', 'pole', 'bijli', 'andhera', 'वीज', 'दिवे', 'अंधार', 'बिजली', 'लाइट', 'खंभा'])) {
      return CivicCatalog.byId('C009');
    }
    if (_hasAny(lower, ['garbage', 'trash', 'waste', 'dustbin', 'dirty', 'clean', 'smell', 'kachra', 'safai', 'gandagi', 'कचरा', 'स्वच्छता', 'कूड़ा', 'गंदगी'])) {
      return CivicCatalog.byId('C014');
    }
    if (_hasAny(lower, ['drain', 'sewer', 'sewage', 'gutter', 'overflow', 'flood', 'nali', 'naali', 'gatar', 'nala', 'नाली', 'गटार', 'नाला', 'सीवर', 'जलभराव'])) {
      return CivicCatalog.byId('C018');
    }
    if (_hasAny(lower, ['bribe', 'corrupt', 'harass', 'threat', 'unsafe', 'crime', 'fraud', 'rishwat', 'laach', 'लाच', 'भ्रष्टाचार', 'धमकी', 'सुरक्षा', 'रिश्वत'])) {
      return CivicCatalog.byId('C025');
    }
    return CivicCatalog.byId('C001'); // Roads & Potholes / Infrastructure
  }

  static String detectUrgency(String text, ComplaintCategoryMeta cat) {
    final lower = text.toLowerCase();
    if (cat.sensitive ||
        _hasAny(lower, [
          'urgent', 'emergency', 'accident', 'dangerous', 'sparking',
          'hospital', 'school', 'immediate', 'danger', 'risk',
          'तातडीचे', 'अपघात', 'तुरंत', 'खतरा',
        ])) {
      return 'URGENT';
    }
    if (_hasAny(lower, [
      'days', 'week', 'burst', 'blocked', 'overflow', 'broken', 'big', 'huge',
      'bhot', 'bahut', 'sari', 'under construction', 'under contrucation',
      'aane jane', 'problem', 'probelm', 'dikkat', 'मोठा', 'धोका', 'भारी', 'बड़ा',
    ])) {
      return 'HIGH';
    }
    if (_hasAny(lower, ['minor', 'small', 'slow', 'thoda'])) {
      return 'LOW';
    }
    return 'MEDIUM';
  }

  static ComplaintLocation? extractLocationFromText(String text) {
    final lower = text.toLowerCase().trim();

    // Rich Nanded & district landmarks
    const known = <String, ComplaintLocation>{
      'airport road': ComplaintLocation(
        address: 'Nanded Airport Road, Sangvi, Nanded',
        locality: 'Airport Road, Sangvi',
        taluka: 'Nanded',
        latitude: 19.1811,
        longitude: 77.3192,
      ),
      'sangvi': ComplaintLocation(
        address: 'Sangvi Area, Near Airport Road, Nanded',
        locality: 'Sangvi',
        taluka: 'Nanded',
        latitude: 19.1806,
        longitude: 77.3186,
      ),
      'shivaji nagar': ComplaintLocation(
        address: 'Near Shivaji Nagar Chowk, Nanded',
        locality: 'Shivaji Nagar',
        taluka: 'Nanded',
        latitude: 19.1538,
        longitude: 77.3198,
      ),
      'vazirabad': ComplaintLocation(
        address: 'Vazirabad Main Road, Opp. Municipal School',
        locality: 'Vazirabad',
        taluka: 'Nanded',
        latitude: 19.1626,
        longitude: 77.3125,
      ),
      'cidco': ComplaintLocation(
        address: 'CIDCO Sector 3, Main Ring Road, Nanded',
        locality: 'CIDCO Colony',
        taluka: 'Nanded',
        latitude: 19.1382,
        longitude: 77.3314,
      ),
      'taroda': ComplaintLocation(
        address: 'Taroda Naka Main Road, Nanded',
        locality: 'Taroda Naka',
        taluka: 'Nanded',
        latitude: 19.1748,
        longitude: 77.2981,
      ),
      'iti corner': ComplaintLocation(
        address: 'ITI Corner Junction, Nanded',
        locality: 'ITI Corner',
        taluka: 'Nanded',
        latitude: 19.1672,
        longitude: 77.3044,
      ),
      'hingoli gate': ComplaintLocation(
        address: 'Hingoli Gate Road, Nanded',
        locality: 'Hingoli Gate',
        taluka: 'Nanded',
        latitude: 19.1651,
        longitude: 77.3168,
      ),
      'station road': ComplaintLocation(
        address: 'Station Road, Near Bus Stand, Mudkhed',
        locality: 'Station Road',
        taluka: 'Mudkhed',
        latitude: 19.1684,
        longitude: 77.5082,
      ),
      'bhokar': ComplaintLocation(
        address: 'Main Market Square, Bhokar',
        locality: 'Market Yard',
        taluka: 'Bhokar',
        latitude: 19.2165,
        longitude: 77.6741,
      ),
      'ardhapur': ComplaintLocation(
        address: 'Hospital Road, Ward 4, Ardhapur',
        locality: 'Ward 4',
        taluka: 'Ardhapur',
        latitude: 19.2869,
        longitude: 77.3679,
      ),
      'degloor': ComplaintLocation(
        address: 'Bus Depot Road, Degloor',
        locality: 'Depot Road',
        taluka: 'Degloor',
        latitude: 18.5469,
        longitude: 77.5754,
      ),
      'mukhed': ComplaintLocation(
        address: 'Main Road, Mukhed',
        locality: 'Main Road',
        taluka: 'Mukhed',
        latitude: 18.7024,
        longitude: 77.3728,
      ),
      'kinwat': ComplaintLocation(
        address: 'Hospital Chowk, Kinwat',
        locality: 'Hospital Chowk',
        taluka: 'Kinwat',
        latitude: 19.6368,
        longitude: 78.2039,
      ),
      'hadgaon': ComplaintLocation(
        address: 'Bus Stand Road, Hadgaon',
        locality: 'Bus Stand Road',
        taluka: 'Hadgaon',
        latitude: 19.4959,
        longitude: 77.6731,
      ),
    };

    for (final entry in known.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }

    // Smart fallback if user typed a locality/road phrase containing "road", "nagar", "colony", "chowk", "gate", "ward"
    if (_hasAny(lower, ['road', 'nagar', 'colony', 'chowk', 'gate', 'ward', 'gali', 'mohalla', 'bazar', 'naka']) &&
        lower.split(RegExp(r'\s+')).length <= 8 &&
        !_hasSpecificIssueKeyword(lower.replaceAll('road', ''))) {
      final cleanLabel = _titleCase(text.trim());
      return ComplaintLocation(
        address: '$cleanLabel, Nanded District',
        locality: cleanLabel,
        taluka: 'Nanded',
        latitude: 19.1604,
        longitude: 77.3150,
      );
    }

    return null;
  }

  static String _titleCase(String input) {
    return input
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  static bool _isGreetingOnly(String text) {
    final t = text.trim().toLowerCase();
    return const {'hi', 'hello', 'hey', 'namaste', 'नमस्कार', 'नमस्ते', 'hii', 'yo', 'good morning', 'good evening', 'helo'}
        .contains(t);
  }

  static bool _isSummaryOrConfirmIntent(String text) {
    final t = text.trim().toLowerCase();
    return const {'summary', 'review', 'yes', 'confirm', 'ok', 'haan', 'han', 'ha', 'submit', 'register', 'card', 'show card'}
        .contains(t);
  }

  static bool _isOutOfScope(String text) {
    final lower = text.toLowerCase();
    return _hasAny(lower, ['recipe', 'movie', 'cricket score', 'poem', 'joke', 'coding', 'python', 'homework']);
  }

  static bool _hasAny(String text, List<String> keywords) {
    return keywords.any(text.contains);
  }

  static bool _isVagueProblemStatement(String text) {
    final lower = text.toLowerCase();
    return _hasAny(lower, ['problem', 'probelm', 'issue', 'dikkat', 'samasya', 'help', 'complaint', 'shikayat', 'takrar', 'तक्रार', 'शिकायत', 'समस्या']) &&
        !_hasSpecificIssueKeyword(lower);
  }

  static String _buildTitle(ComplaintCategoryMeta cat, String rawText, ComplaintLocation? loc) {
    final lower = rawText.toLowerCase();
    final place = loc != null ? ' — ${loc.locality}' : '';
    switch (cat.id) {
      case 'C001':
        if (_hasAny(lower, ['construction', 'contrucation', 'bani nai', 'bani nahi', 'incomplete', 'adhura'])) {
          return 'Incomplete Road / Construction$place';
        }
        return 'Road Pothole & Damage$place';
      case 'C004':
        return 'Water Pipeline Issue$place';
      case 'C009':
        return 'Non-Working Streetlight$place';
      case 'C014':
        return 'Garbage Overflow$place';
      case 'C018':
        return 'Blocked Drainage Line$place';
      case 'C025':
        return 'Confidential Safety / Civic Report';
      default:
        final trimmed = rawText.trim();
        return trimmed.length > 42 ? '${trimmed.substring(0, 42)}...' : trimmed;
    }
  }

  static AiTurnResult processTurn({
    required String userText,
    required List<AttachedPhoto> attachedPhotos,
    required ComplaintLocation? attachedLocation,
    required ComplaintDraft? existingDraft,
    required String language,
    required String citizenName,
    required String citizenEmail,
    required String citizenPhone,
    bool isVoice = false,
  }) {
    final clean = userText.trim();
    final hinglish = isHinglish(clean) || (existingDraft != null && isHinglish(existingDraft.description));

    // Guardrail for unrelated prompts
    if (_isOutOfScope(clean)) {
      return AiTurnResult(
        reply: hinglish
            ? 'Bhai, main sirf civic complaints (road, paani, streetlight, kachra, naali, safety) file karne mein help karta hoon. Aapki area ki problem batao!'
            : (language == 'mr'
                ? 'मी फक्त नागरी तक्रारी (रस्ते, पाणी, वीज, कचरा, गटार, सुरक्षा) नोंदवण्यासाठी मदत करतो. कृपया तुमची समस्या सांगा.'
                : (language == 'hi'
                    ? 'मैं केवल नागरिक शिकायतें (सड़क, पानी, बिजली, कचरा, नाली, सुरक्षा) दर्ज करने में सहायता करता हूँ। कृपया अपनी समस्या बताएं।'
                    : 'I specialize in filing civic & municipal complaints — roads, water, streetlights, sanitation, drainage, and safety. Tell me the issue you want to report!')),
        isGuardrail: true,
        suggestions: const [
          'Road under construction',
          'Water pipe leaking',
          'Streetlights off at night',
        ],
      );
    }

    // Handle "summary" / "yes" / "confirm" when a draft already exists
    if (existingDraft != null && _isSummaryOrConfirmIntent(clean)) {
      return AiTurnResult(
        reply: hinglish
            ? 'Ye raha aapka complete **Complaint Card**! Niche details check karo, chaho to **multiple photos** add karo, aur **Register Complaint** par tap karo.'
            : 'Here’s your complete **Complaint Card**! Review all details below, add multiple photos or update location if needed, and tap **Register Complaint**.',
        draft: existingDraft,
        shouldPopCard: true,
        suggestions: [
          if (existingDraft.photos.isEmpty) 'Upload photos',
          if (existingDraft.location == null) 'Add location',
          'Open registration card',
        ],
      );
    }

    // Greeting only
    if (_isGreetingOnly(clean) && existingDraft == null && attachedPhotos.isEmpty && attachedLocation == null) {
      return AiTurnResult(
        reply: language == 'mr'
            ? 'नमस्कार $citizenName! आज मी तुम्हाला कोणती नागरी तक्रार नोंदवायला मदत करू? तुम्ही थेट बोलू शकता, फोटो जोडू शकता किंवा लोकेशन शेअर करू शकता.'
            : language == 'hi'
                ? 'नमस्ते $citizenName! आज मैं आपकी कौन-सी शिकायत दर्ज करने में मदद करूँ? आप बोल सकते हैं, एक से ज़्यादा फ़ोटो जोड़ सकते हैं या लोकेशन शेयर कर सकते हैं।'
                : 'Hey $citizenName! I’m Samadhan AI. Describe any civic issue in English, Hinglish, Hindi, or Marathi — or tap the mic to speak, attach multiple photos, and pin your exact location.',
        suggestions: const [
          'Road under construction at Airport Road',
          'Pothole near Shivaji Nagar',
          'No water supply since morning',
          'Garbage not collected in CIDCO',
        ],
      );
    }

    // Turn 1 vague issue like "hamree gali me ek probelm he" — DO NOT jump to a blank card!
    if (existingDraft == null &&
        attachedPhotos.isEmpty &&
        attachedLocation == null &&
        _isVagueProblemStatement(clean)) {
      final locHint = extractLocationFromText(clean);
      if (locHint != null) {
        return AiTurnResult(
          reply: hinglish
              ? 'Samajh gaya! **${locHint.shortLabel}** mein problem hai — par exactly kya dikkat hai? Jaise **road/khadda**, **paani**, **streetlight**, **kachra**, ya **naali**?'
              : 'Got it — an issue near **${locHint.shortLabel}**. Could you tell me what exactly the problem is (road damage, water leak, streetlight, garbage, or drainage)?',
          suggestions: const [
            'Road bani nahi hai / under construction',
            'Paani pipe leak ho raha hai',
            'Streetlight band hai',
            'Kachra saaf nahi hua',
          ],
        );
      }
      return AiTurnResult(
        reply: hinglish
            ? 'Zaroor, main aapki complaint abhi ready kar deta hoon! Pehle batao **exactly kya problem hai** (jaise road tooti hai, paani nahi aa raha, streetlight band hai)? Saath mein **gali / area** aur **photo** bhi bhej sakte ho.'
            : (language == 'mr'
                ? 'नक्की मदत करतो! नेमकी कोणती समस्या आहे ते सांगा (उदा. रस्ता/खड्डा, पाणी, दिवा, कचरा) आणि तुमचा परिसर/तालुका सांगा.'
                : 'I’d be happy to help file your complaint! What exactly is the issue (e.g., damaged road, water leak, broken streetlight, garbage overflow)? You can also share your area or pin your location below.'),
        suggestions: const [
          'Road bani nahi hai / under construction',
          'Paani pipe leak ho raha hai',
          'Streetlight band hai',
          'Add location',
        ],
      );
    }

    // Check if the message provides an issue description or updates an existing draft
    final detectedTextLoc = extractLocationFromText(clean);
    final mergedLocation = attachedLocation ?? detectedTextLoc ?? existingDraft?.location;
    final mergedPhotos = [
      ...?existingDraft?.photos,
      ...attachedPhotos,
    ];

    final isLocationOnlyReply = existingDraft != null &&
        (attachedLocation != null || detectedTextLoc != null) &&
        !_hasSpecificIssueKeyword(clean);

    final combinedDescription = existingDraft == null
        ? (clean.isEmpty ? 'Visual evidence submitted for municipal inspection.' : clean)
        : (clean.isEmpty || isLocationOnlyReply
            ? existingDraft.description
            : '${existingDraft.description}\n$clean');

    final cat = (existingDraft != null && (clean.length < 15 && attachedPhotos.isNotEmpty || isLocationOnlyReply))
        ? CivicCatalog.byId(existingDraft.categoryId)
        : detectCategory(combinedDescription);
    final urgency = detectUrgency(combinedDescription, cat);
    final title = _buildTitle(cat, combinedDescription, mergedLocation);

    final missing = <String>[];
    if (mergedLocation == null) missing.add('location');
    if (mergedPhotos.isEmpty) missing.add('photos');

    final confidence = min(
      0.98,
      0.74 +
          (combinedDescription.length > 22 ? 0.11 : 0.05) +
          (mergedLocation != null ? 0.08 : 0.0) +
          (mergedPhotos.isNotEmpty ? 0.05 : 0.0),
    );

    final summary =
        '${cat.subcategory} reported${mergedLocation != null ? ' at ${mergedLocation.shortLabel}' : ''}. '
        '${urgency == 'URGENT' ? 'Marked urgent for priority dispatch. ' : ''}'
        'Routed to ${cat.departmentName} (SLA: ${cat.slaDays} day${cat.slaDays > 1 ? 's' : ''}).';

    final draft = (existingDraft ??
            ComplaintDraft(
              draftId: 'DRF-${_uuid.v4().substring(0, 6).toUpperCase()}',
              title: title,
              description: combinedDescription,
              aiSummary: summary,
              categoryId: cat.id,
              categoryName: cat.name,
              departmentId: cat.departmentId,
              departmentName: cat.departmentName,
              urgency: urgency,
              slaDays: cat.slaDays,
              confidence: confidence,
              sensitive: cat.sensitive,
              anonymousProtection: cat.sensitive,
              citizenName: citizenName,
              citizenEmail: citizenEmail,
              citizenPhone: citizenPhone,
              createdAt: DateTime.now(),
            ))
        .copyWith(
      title: title,
      description: combinedDescription,
      aiSummary: summary,
      categoryId: cat.id,
      categoryName: cat.name,
      departmentId: cat.departmentId,
      departmentName: cat.departmentName,
      urgency: urgency,
      slaDays: cat.slaDays,
      confidence: confidence,
      sensitive: cat.sensitive,
      anonymousProtection: existingDraft?.anonymousProtection ?? cat.sensitive,
      location: mergedLocation,
      photos: mergedPhotos,
      missingHints: missing,
    );

    // If we just got the issue description WITHOUT a location yet, ask naturally first
    // while still showing the draft card inline so the user can either type the location OR tap "Add Location"!
    final shouldAutoPop = mergedLocation != null;

    String reply;
    if (hinglish) {
      if (mergedLocation == null) {
        reply = 'Samajh gaya bro! Maine **${cat.name}** (${cat.departmentName}) ka draft bana diya hai — '
            'ab bas **area / gali ka naam** likho ya neeche **Add Location** button dabao.\n\n'
            'Aap **multiple photos** bhi upload kar sakte ho taki action jaldi ho!';
      } else {
        final photoNote = mergedPhotos.isNotEmpty
            ? '**${mergedPhotos.length} photo${mergedPhotos.length > 1 ? 's' : ''}** attached hain.'
            : 'Chaho to **multiple photos** bhi add kar sakte ho.';
        reply = 'Perfect! Maine aapki **${cat.name}** complaint ready kar di hai at **${mergedLocation.shortLabel}** '
            '(${cat.departmentName} · **${cat.slaDays}-day SLA**).\n\n$photoNote\n\n'
            'Neeche **Complaint Card** review karo aur **Register Complaint** tap karke submit kar do!';
      }
    } else if (language == 'mr') {
      reply = 'मी तुमची **${cat.name}** तक्रार तयार केली आहे (${cat.departmentName}). '
          '${mergedLocation == null ? 'कृपया अचूक लोकेशन जोडा. ' : 'लोकेशन: ${mergedLocation.shortLabel}. '}'
          '${mergedPhotos.isEmpty ? 'तुम्ही अनेक फोटो पुरावा म्हणून जोडू शकता. ' : '${mergedPhotos.length} फोटो जोडले आहेत. '}'
          'खालील तक्रार कार्ड तपासा आणि नोंदणी पूर्ण करा!';
    } else if (language == 'hi') {
      reply = 'मैंने आपकी **${cat.name}** शिकायत तैयार कर दी है (${cat.departmentName})। '
          '${mergedLocation == null ? 'कृपया सही लोकेशन जोड़ें। ' : 'लोकेशन: ${mergedLocation.shortLabel}. '}'
          '${mergedPhotos.isEmpty ? 'आप कई फ़ोटो प्रमाण के रूप में जोड़ सकते हैं। ' : '${mergedPhotos.length} फ़ोटो जुड़े हैं। '}'
          'नीचे शिकायत कार्ड देखें और रजिस्ट्रेशन पूरा करें!';
    } else {
      final voiceLead = isVoice ? 'Got your voice report! ' : '';
      final locNote = mergedLocation != null
          ? 'Location pinned at **${mergedLocation.shortLabel}**.'
          : 'Just share your **area/street** or tap **Add Location** so officers can find it fast.';
      final photoNote = mergedPhotos.isNotEmpty
          ? 'Attached **${mergedPhotos.length} photo${mergedPhotos.length > 1 ? 's' : ''}** as evidence.'
          : 'You can also upload **multiple photos** right inside the card.';
      reply =
          '${voiceLead}I’ve drafted your **${cat.name}** complaint card and assigned it to **${cat.departmentName}** '
          'with a **${cat.slaDays}-day SLA**.\n\n$locNote $photoNote\n\nReview the complaint card below and tap **Register Complaint** when ready!';
    }

    final suggestions = <String>[
      if (mergedLocation == null) 'Add location',
      if (mergedPhotos.isEmpty) 'Upload photos',
      'Mark as urgent',
      'Open registration card',
    ];

    return AiTurnResult(
      reply: reply,
      draft: draft,
      suggestions: suggestions,
      shouldPopCard: shouldAutoPop,
    );
  }
}
