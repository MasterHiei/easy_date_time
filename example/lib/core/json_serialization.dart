// ignore_for_file: avoid_print, public_member_api_docs

/// JSON Serialization Example
///
/// Demonstrates: toJson, fromJson, and integration patterns.
/// Run: dart run example/lib/core/json_serialization.dart
library;

import 'dart:convert';

import 'package:easy_date_time/easy_date_time.dart';

const _jsonParseOptions = EasyParseOptions();

EasyDateTime _parseStoredDateTime(String value) {
  try {
    return EasyDateTime.fromZonedIso8601String(value);
  } on InvalidDateFormatException {
    return EasyDateTime.fromIso8601String(value, options: _jsonParseOptions);
  }
}

void main() {
  EasyDateTime.initializeTimeZone();

  print('=== JSON Serialization ===\n');

  // --------------------------------------------------------
  // Basic serialization
  // --------------------------------------------------------
  print('Basic toJson/fromJson:');
  final dt = EasyDateTime(2025, 12, 25, 10, 30, 0, 0, 0, TimeZones.tokyo);
  final json = dt.toZonedIso8601String();
  final restored = EasyDateTime.fromZonedIso8601String(json);

  print('  Original:  $dt');
  print('  JSON:      $json');
  print('  Restored:  $restored');
  print('  Same:      ${dt.isAtSameMomentAs(restored)}');
  print('  Same zone: ${dt.locationName == restored.locationName}');

  final legacyRestored = _parseStoredDateTime('2025-12-25T10:30:00.000+0900');
  print('  Legacy payload readable: ${legacyRestored.hour == 10}');
  print('');

  // --------------------------------------------------------
  // In a model class
  // --------------------------------------------------------
  print('Model class serialization:');
  final event = Event(
    id: 'evt_001',
    title: 'Team Meeting',
    startTime: EasyDateTime(2025, 12, 7, 14, 0, 0, 0, 0, TimeZones.tokyo),
    endTime: EasyDateTime(2025, 12, 7, 15, 0, 0, 0, 0, TimeZones.tokyo),
  );

  final eventJson = event.toJson();
  print('  Event JSON: ${jsonEncode(eventJson)}');

  final restoredEvent = Event.fromJson(eventJson);
  print('  Restored: ${restoredEvent.title} at ${restoredEvent.startTime}');
  print('');

  // --------------------------------------------------------
  // Nullable fields
  // --------------------------------------------------------
  print('Nullable fields:');
  final user = User(
    id: 'usr_001',
    name: 'Alice',
    createdAt: EasyDateTime.now(),
    deletedAt: null,
  );

  final userJson = user.toJson();
  print('  User JSON: ${jsonEncode(userJson)}');
  print('  deletedAt: ${userJson['deletedAt']}');
  print('');

  // --------------------------------------------------------
  // Parsing API response
  // --------------------------------------------------------
  print('Parsing API response:');
  final apiJson = '''
  {
    "id": "evt_002",
    "title": "Product Launch",
    "startTime": "2025-12-15T10:00:00+09:00",
    "endTime": "2025-12-15T12:00:00+09:00"
  }
  ''';

  final apiData = jsonDecode(apiJson) as Map<String, dynamic>;
  final apiEvent = Event.fromJson(apiData);

  print('  Title: ${apiEvent.title}');
  print('  Start: ${apiEvent.startTime}');
  print('  Hour preserved: ${apiEvent.startTime.hour}');
}

// ============================================================
// Example model classes
// ============================================================

class Event {
  final String id;
  final String title;
  final EasyDateTime startTime;
  final EasyDateTime? endTime;

  Event({
    required this.id,
    required this.title,
    required this.startTime,
    this.endTime,
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['id'] as String,
      title: json['title'] as String,
      startTime: _parseStoredDateTime(json['startTime'] as String),
      endTime: json['endTime'] != null
          ? _parseStoredDateTime(json['endTime'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'startTime': startTime.toZonedIso8601String(),
    'endTime': endTime?.toZonedIso8601String(),
  };
}

class User {
  final String id;
  final String name;
  final EasyDateTime createdAt;
  final EasyDateTime? deletedAt;

  User({
    required this.id,
    required this.name,
    required this.createdAt,
    this.deletedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toZonedIso8601String(),
    'deletedAt': deletedAt?.toZonedIso8601String(),
  };
}
