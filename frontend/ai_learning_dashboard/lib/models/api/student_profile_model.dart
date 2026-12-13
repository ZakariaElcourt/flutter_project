import 'api_json.dart';

class StudentProfileModel {
  const StudentProfileModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.createdAt,
    required this.updatedAt,
    this.studentCode,
    this.filiere,
    this.academicYear,
    this.avatarUrl,
  });

  final int id;
  final String fullName;
  final String email;
  final String? studentCode;
  final String? filiere;
  final String? academicYear;
  final String? avatarUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory StudentProfileModel.fromJson(JsonMap json) {
    return StudentProfileModel(
      id: readJsonInt(json, 'id'),
      fullName: readJsonString(json, 'full_name'),
      email: readJsonString(json, 'email'),
      studentCode: readNullableJsonString(json, 'student_code'),
      filiere: readNullableJsonString(json, 'filiere'),
      academicYear: readNullableJsonString(json, 'academic_year'),
      avatarUrl: readNullableJsonString(json, 'avatar_url'),
      createdAt: readJsonDateTime(json, 'created_at'),
      updatedAt: readJsonDateTime(json, 'updated_at'),
    );
  }
}

class StudentProfileInput {
  const StudentProfileInput({
    required this.fullName,
    required this.email,
    this.studentCode,
    this.filiere,
    this.academicYear,
    this.avatarUrl,
  });

  final String fullName;
  final String email;
  final String? studentCode;
  final String? filiere;
  final String? academicYear;
  final String? avatarUrl;

  Map<String, Object?> toJson() => {
    'full_name': fullName.trim(),
    'email': email.trim(),
    'student_code': _normalizeOptional(studentCode),
    'filiere': _normalizeOptional(filiere),
    'academic_year': _normalizeOptional(academicYear),
    'avatar_url': _normalizeOptional(avatarUrl),
  };
}

String? _normalizeOptional(String? value) {
  final normalized = value?.trim();
  return normalized == null || normalized.isEmpty ? null : normalized;
}
