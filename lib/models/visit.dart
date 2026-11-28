class Visit {
  Visit({
    this.id,
    this.clientId,
    required this.date,
    required this.type,
    required this.notes,
  });

  String? id;
  Object? clientId;
  final DateTime date;
  final String type;
  String notes;
  final Map<String, Map<String, String>> sectionData = {};

  factory Visit.fromJson(Object? value) {
    final json = value is Map ? value : const <String, dynamic>{};
    final visit = Visit(
      id: _readId(json['id']),
      clientId: json['clientId'],
      date: DateTime.tryParse('${json['date'] ?? ''}') ?? DateTime.now(),
      type: '${json['type'] ?? 'Examination'}',
      notes: '${json['notes'] ?? ''}',
    );
    visit.sectionData.addAll(_parseSectionData(json['sectionData']));
    return visit;
  }

  factory Visit.fromMap(Map<String, dynamic> map) {
    final visit = Visit(
      id: _readId(map['id']),
      clientId: map['client_id'],
      date: DateTime.tryParse('${map['visit_date'] ?? ''}') ?? DateTime.now(),
      type: '${map['visit_type'] ?? 'Examination'}',
      notes: '${map['notes'] ?? ''}',
    );
    visit.sectionData.addAll(_parseSectionData(map['section_data']));
    return visit;
  }

  static String? _readId(Object? value) {
    if (value == null) return null;
    final id = value.toString().trim();
    return id.isEmpty ? null : id;
  }

  static Map<String, Map<String, String>> _parseSectionData(Object? rawData) {
    final result = <String, Map<String, String>>{};
    if (rawData is! Map) return result;
    for (final entry in rawData.entries) {
      if (entry.value is Map) {
        result['${entry.key}'] = {
          for (final field in (entry.value as Map).entries)
            '${field.key}': '${field.value ?? ''}',
        };
      }
    }
    return result;
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    if (clientId != null) 'clientId': clientId.toString(),
    'date': date.toIso8601String(),
    'type': type,
    'notes': notes,
    'sectionData': sectionData,
  };

  Map<String, dynamic> toMap() => {
    'client_id': clientId.toString(),
    'visit_date': date.toIso8601String(),
    'visit_type': type,
    'notes': notes,
    'section_data': sectionData,
  };
}
