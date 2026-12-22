import 'api_json.dart';

class ModuleModel {
  const ModuleModel({
    required this.id,
    required this.name,
    required this.code,
    required this.coefficient,
    this.description,
    this.createdAt,
    this.average,
    this.revisionCounts,
    this.assessmentCount,
    this.studySessionCount,
  });

  final int id;
  final String name;
  final String code;
  final double coefficient;
  final String? description;
  final DateTime? createdAt;
  final double? average;
  final Map<String, int>? revisionCounts;
  final int? assessmentCount;
  final int? studySessionCount;

  factory ModuleModel.fromJson(JsonMap json) {
    return ModuleModel(
      id: readJsonInt(json, 'id'),
      name: readJsonString(json, 'name'),
      code: readJsonString(json, 'code'),
      coefficient: readJsonDouble(json, 'coefficient'),
      description: readNullableJsonString(json, 'description'),
      createdAt: readNullableJsonDateTime(json, 'created_at'),
      average: readNullableJsonDouble(json, 'average'),
      revisionCounts: (json['revision_counts'] as Map?)?.cast<String, int>(),
      assessmentCount: json['assessment_count'] == null
          ? null
          : readJsonInt(json, 'assessment_count'),
      studySessionCount: json['study_session_count'] == null
          ? null
          : readJsonInt(json, 'study_session_count'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'coefficient': coefficient,
    'description': description,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
  };
}
