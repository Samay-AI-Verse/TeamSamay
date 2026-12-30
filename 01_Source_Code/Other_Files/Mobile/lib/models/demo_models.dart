import 'dart:typed_data';

import 'package:flutter/material.dart';

class AttachedPhoto {
  final String id;
  final String name;
  final Uint8List bytes;
  final String mimeType;
  final bool isSample;

  const AttachedPhoto({
    required this.id,
    required this.name,
    required this.bytes,
    this.mimeType = 'image/jpeg',
    this.isSample = false,
  });
}

class ComplaintLocation {
  final String address;
  final String locality;
  final String taluka;
  final double latitude;
  final double longitude;
  final bool isGps;

  const ComplaintLocation({
    required this.address,
    required this.locality,
    required this.taluka,
    required this.latitude,
    required this.longitude,
    this.isGps = false,
  });

  String get shortLabel => locality.isNotEmpty ? '$locality, $taluka' : taluka;

  bool get hasGpsCoords => latitude.abs() > 0.0001 || longitude.abs() > 0.0001;

  String get coordsLabel => hasGpsCoords
      ? '${latitude.toStringAsFixed(4)}° N, ${longitude.toStringAsFixed(4)}° E'
      : 'Tap to pin exact GPS location';
}

class ComplaintCategoryMeta {
  final String id;
  final String name;
  final String subcategory;
  final String departmentId;
  final String departmentName;
  final int slaDays;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final bool sensitive;

  const ComplaintCategoryMeta({
    required this.id,
    required this.name,
    required this.subcategory,
    required this.departmentId,
    required this.departmentName,
    required this.slaDays,
    required this.icon,
    required this.color,
    required this.bgColor,
    this.sensitive = false,
  });
}

class ComplaintDraft {
  final String draftId;
  final String title;
  final String description;
  final String aiSummary;
  final String categoryId;
  final String categoryName;
  final String departmentId;
  final String departmentName;
  final String urgency; // LOW | MEDIUM | HIGH | URGENT
  final int slaDays;
  final double confidence;
  final bool sensitive;
  final bool anonymousProtection;
  final ComplaintLocation? location;
  final List<AttachedPhoto> photos;
  final String citizenName;
  final String citizenPhone;
  final String citizenEmail;
  final List<String> missingHints;
  final bool isRegistered;
  final String? registeredTicketCode;
  final List<String> additionalIssues;
  final DateTime createdAt;

  const ComplaintDraft({
    required this.draftId,
    required this.title,
    required this.description,
    required this.aiSummary,
    required this.categoryId,
    required this.categoryName,
    required this.departmentId,
    required this.departmentName,
    required this.urgency,
    required this.slaDays,
    required this.confidence,
    this.sensitive = false,
    this.anonymousProtection = false,
    this.location,
    this.photos = const [],
    this.citizenName = '',
    this.citizenPhone = '',
    this.citizenEmail = '',
    this.missingHints = const [],
    this.isRegistered = false,
    this.registeredTicketCode,
    this.additionalIssues = const [],
    required this.createdAt,
  });

  ComplaintDraft copyWith({
    String? title,
    String? description,
    String? aiSummary,
    String? categoryId,
    String? categoryName,
    String? departmentId,
    String? departmentName,
    String? urgency,
    int? slaDays,
    double? confidence,
    bool? sensitive,
    bool? anonymousProtection,
    ComplaintLocation? location,
    bool clearLocation = false,
    List<AttachedPhoto>? photos,
    String? citizenName,
    String? citizenPhone,
    String? citizenEmail,
    List<String>? missingHints,
    bool? isRegistered,
    String? registeredTicketCode,
    List<String>? additionalIssues,
  }) {
    return ComplaintDraft(
      draftId: draftId,
      title: title ?? this.title,
      description: description ?? this.description,
      aiSummary: aiSummary ?? this.aiSummary,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      departmentId: departmentId ?? this.departmentId,
      departmentName: departmentName ?? this.departmentName,
      urgency: urgency ?? this.urgency,
      slaDays: slaDays ?? this.slaDays,
      confidence: confidence ?? this.confidence,
      sensitive: sensitive ?? this.sensitive,
      anonymousProtection: anonymousProtection ?? this.anonymousProtection,
      location: clearLocation ? null : (location ?? this.location),
      photos: photos ?? this.photos,
      citizenName: citizenName ?? this.citizenName,
      citizenPhone: citizenPhone ?? this.citizenPhone,
      citizenEmail: citizenEmail ?? this.citizenEmail,
      missingHints: missingHints ?? this.missingHints,
      isRegistered: isRegistered ?? this.isRegistered,
      registeredTicketCode: registeredTicketCode ?? this.registeredTicketCode,
      additionalIssues: additionalIssues ?? this.additionalIssues,
      createdAt: createdAt,
    );
  }
}

enum ChatSender { user, assistant }

class ChatMessage {
  final String id;
  final ChatSender sender;
  final String text;
  final DateTime timestamp;
  final List<AttachedPhoto> photos;
  final ComplaintLocation? location;
  final bool isVoiceMessage;
  final Duration? voiceDuration;
  final ComplaintDraft? complaintCard;
  final List<String> quickSuggestions;
  final bool isGuardrail;

  const ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.photos = const [],
    this.location,
    this.isVoiceMessage = false,
    this.voiceDuration,
    this.complaintCard,
    this.quickSuggestions = const [],
    this.isGuardrail = false,
  });

  ChatMessage copyWith({
    ComplaintDraft? complaintCard,
    String? text,
  }) {
    return ChatMessage(
      id: id,
      sender: sender,
      text: text ?? this.text,
      timestamp: timestamp,
      photos: photos,
      location: location,
      isVoiceMessage: isVoiceMessage,
      voiceDuration: voiceDuration,
      complaintCard: complaintCard ?? this.complaintCard,
      quickSuggestions: quickSuggestions,
      isGuardrail: isGuardrail,
    );
  }
}

class ComplaintTimelineEntry {
  final String status;
  final String note;
  final String actor;
  final DateTime timestamp;

  const ComplaintTimelineEntry({
    required this.status,
    required this.note,
    required this.actor,
    required this.timestamp,
  });
}

class StoredComplaint {
  final String id;
  final String trackingCode;
  final String title;
  final String description;
  final String aiSummary;
  final String categoryId;
  final String categoryName;
  final String departmentId;
  final String departmentName;
  final String status; // Submitted | In Progress | Pending Review | Resolved | Reopened
  final String priority; // LOW | MEDIUM | HIGH | URGENT
  final int slaDays;
  final DateTime createdAt;
  final DateTime dueAt;
  final bool sensitive;
  final bool identityHiding;
  final ComplaintLocation location;
  final List<AttachedPhoto> photos;
  final String citizenName;
  final String citizenPhone;
  final String? resolutionText;
  final List<ComplaintTimelineEntry> timeline;

  const StoredComplaint({
    required this.id,
    required this.trackingCode,
    required this.title,
    required this.description,
    required this.aiSummary,
    required this.categoryId,
    required this.categoryName,
    required this.departmentId,
    required this.departmentName,
    required this.status,
    required this.priority,
    required this.slaDays,
    required this.createdAt,
    required this.dueAt,
    this.sensitive = false,
    this.identityHiding = false,
    required this.location,
    this.photos = const [],
    this.citizenName = '',
    this.citizenPhone = '',
    this.resolutionText,
    required this.timeline,
  });

  StoredComplaint copyWith({
    String? status,
    String? resolutionText,
    List<ComplaintTimelineEntry>? timeline,
  }) {
    return StoredComplaint(
      id: id,
      trackingCode: trackingCode,
      title: title,
      description: description,
      aiSummary: aiSummary,
      categoryId: categoryId,
      categoryName: categoryName,
      departmentId: departmentId,
      departmentName: departmentName,
      status: status ?? this.status,
      priority: priority,
      slaDays: slaDays,
      createdAt: createdAt,
      dueAt: dueAt,
      sensitive: sensitive,
      identityHiding: identityHiding,
      location: location,
      photos: photos,
      citizenName: citizenName,
      citizenPhone: citizenPhone,
      resolutionText: resolutionText ?? this.resolutionText,
      timeline: timeline ?? this.timeline,
    );
  }
}

class ChatSessionSummary {
  final String id;
  final String title;
  final String preview;
  final String category;
  final DateTime timestamp;
  final bool hasDraft;

  const ChatSessionSummary({
    required this.id,
    required this.title,
    required this.preview,
    required this.category,
    required this.timestamp,
    this.hasDraft = false,
  });
}

class CivicCatalog {
  CivicCatalog._();

  static const List<ComplaintCategoryMeta> categories = [
    ComplaintCategoryMeta(
      id: 'C001',
      name: 'Roads & Potholes',
      subcategory: 'Damaged Road / Pothole',
      departmentId: 'PWD-01',
      departmentName: 'Public Works Dept',
      slaDays: 3,
      icon: Icons.edit_road_rounded,
      color: Color(0xFFEA580C),
      bgColor: Color(0xFFFFF7ED),
    ),
    ComplaintCategoryMeta(
      id: 'C004',
      name: 'Water Supply',
      subcategory: 'Pipeline Leak / Low Pressure',
      departmentId: 'WSD-02',
      departmentName: 'Water Supply Board',
      slaDays: 2,
      icon: Icons.water_drop_rounded,
      color: Color(0xFF0284C7),
      bgColor: Color(0xFFF0F9FF),
    ),
    ComplaintCategoryMeta(
      id: 'C009',
      name: 'Streetlights',
      subcategory: 'Dark Stretch / Power Outage',
      departmentId: 'ELC-03',
      departmentName: 'Electrical Dept',
      slaDays: 2,
      icon: Icons.lightbulb_rounded,
      color: Color(0xFFCA8A04),
      bgColor: Color(0xFFFEFCE8),
    ),
    ComplaintCategoryMeta(
      id: 'C014',
      name: 'Sanitation',
      subcategory: 'Garbage Overflow / Waste',
      departmentId: 'SWM-04',
      departmentName: 'Solid Waste Mgmt',
      slaDays: 1,
      icon: Icons.delete_sweep_rounded,
      color: Color(0xFF059669),
      bgColor: Color(0xFFECFDF5),
    ),
    ComplaintCategoryMeta(
      id: 'C018',
      name: 'Drainage',
      subcategory: 'Blocked Drain / Sewage',
      departmentId: 'DRN-05',
      departmentName: 'Drainage & Sewage',
      slaDays: 2,
      icon: Icons.waves_rounded,
      color: Color(0xFF6366F1),
      bgColor: Color(0xFFEEF2FF),
    ),
    ComplaintCategoryMeta(
      id: 'C025',
      name: 'Safety & Civic',
      subcategory: 'Sensitive / Vigilance Report',
      departmentId: 'VIG-09',
      departmentName: 'District Vigilance',
      slaDays: 5,
      icon: Icons.shield_rounded,
      color: Color(0xFFDC2626),
      bgColor: Color(0xFFFEF2F2),
      sensitive: true,
    ),
  ];

  static ComplaintCategoryMeta byId(String id) {
    return categories.firstWhere(
      (c) => c.id == id,
      orElse: () => categories.first,
    );
  }
}
