import 'api_json.dart';

class AssessmentModel {
  const AssessmentModel({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.score,
    required this.assessmentDate,
    required this.studyDuration,
    this.notes,
    this.createdAt,
    this.moduleName,
  });

  final int id;
  final int moduleId;
  final String title;
  final double score;
  final DateTime assessmentDate;
  final int studyDuration;
  final String? notes;
  final DateTime? createdAt;
  final String? moduleName;

  factory AssessmentModel.fromJson(JsonMap json) {
    return AssessmentModel(
      id: readJsonInt(json, 'id'),
      moduleId: readJsonInt(json, 'module_id'),
      title: readJsonString(json, 'title'),
      score: readJsonDouble(json, 'score'),
      assessmentDate: readJsonDateTime(json, 'assessment_date'),
      studyDuration: json['study_duration'] == null
          ? 0
          : readJsonInt(json, 'study_duration'),
      notes: readNullableJsonString(json, 'notes'),
      createdAt: readNullableJsonDateTime(json, 'created_at'),
      moduleName: readNullableJsonString(json, 'module_name'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'module_id': moduleId,
    'title': title,
    'score': score,
    'assessment_date': assessmentDate.toIso8601String().split('T').first,
    'study_duration': studyDuration,
    'notes': notes,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    if (moduleName != null) 'module_name': moduleName,
  };
}
