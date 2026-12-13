import 'api_json.dart';

class StudySessionModel {
  const StudySessionModel({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.sessionDate,
    required this.durationMinutes,
    required this.createdAt,
    this.description,
    this.assessmentId,
  });

  final int id;
  final int? assessmentId;
  final int moduleId;
  final String title;
  final DateTime sessionDate;
  final int durationMinutes;
  final String? description;
  final DateTime createdAt;

  factory StudySessionModel.fromJson(JsonMap json) {
    return StudySessionModel(
      id: readJsonInt(json, 'id'),
      assessmentId: json['assessment_id'] == null
          ? null
          : readJsonInt(json, 'assessment_id'),
      moduleId: readJsonInt(json, 'module_id'),
      title: readJsonString(json, 'title'),
      sessionDate: readJsonDateTime(json, 'session_date'),
      durationMinutes: readJsonInt(json, 'duration_minutes'),
      description: readNullableJsonString(json, 'description'),
      createdAt: readJsonDateTime(json, 'created_at'),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    if (assessmentId != null) 'assessment_id': assessmentId,
    'module_id': moduleId,
    'title': title,
    'session_date': _formatDate(sessionDate),
    'duration_minutes': durationMinutes,
    'description': description,
    'created_at': createdAt.toIso8601String(),
  };
}

class StudySessionInput {
  const StudySessionInput({
    required this.moduleId,
    required this.title,
    required this.sessionDate,
    required this.durationMinutes,
    this.description,
  });

  final int moduleId;
  final String title;
  final DateTime sessionDate;
  final int durationMinutes;
  final String? description;

  Map<String, Object?> toJson() => {
    'module_id': moduleId,
    'title': title.trim(),
    'session_date': _formatDate(sessionDate),
    'duration_minutes': durationMinutes,
    'description': description?.trim().isEmpty == true
        ? null
        : description?.trim(),
  };
}

String _formatDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
