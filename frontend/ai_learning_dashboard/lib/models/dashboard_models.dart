/// Niveau de priorité d'un module à surveiller.
enum PriorityLevel {
  high('high', 'Priorité élevée'),
  medium('medium', 'Priorité moyenne'),
  low('low', 'À suivre');

  const PriorityLevel(this.apiValue, this.labelFr);

  final String apiValue;
  final String labelFr;

  static PriorityLevel fromApi(String? value) {
    return PriorityLevel.values.firstWhere(
      (level) => level.apiValue == value?.toLowerCase(),
      orElse: () => PriorityLevel.medium,
    );
  }
}

/// Type d'évaluation académique.
enum AssessmentType {
  exam('exam', 'Examen'),
  continuous('continuous', 'Contrôle'),
  lab('lab', 'TP'),
  project('project', 'Projet'),
  quiz('quiz', 'Quiz');

  const AssessmentType(this.apiValue, this.labelFr);

  final String apiValue;
  final String labelFr;

  static AssessmentType fromApi(String? value) {
    return AssessmentType.values.firstWhere(
      (type) => type.apiValue == value?.toLowerCase(),
      orElse: () => AssessmentType.continuous,
    );
  }
}

/// Profil de l'étudiant affiché dans l'en-tête du tableau de bord.
class StudentProfile {
  const StudentProfile({
    required this.id,
    required this.firstName,
    required this.fullName,
    required this.programLabel,
    this.avatarUrl,
  });

  final String id;
  final String firstName;
  final String fullName;
  final String programLabel;
  final String? avatarUrl;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'ET';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      id: json['id'] as String? ?? '',
      firstName: json['first_name'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      programLabel: json['program_label'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'first_name': firstName,
    'full_name': fullName,
    'program_label': programLabel,
    'avatar_url': avatarUrl,
  };
}

/// Indicateurs synthétiques du tableau de bord.
class DashboardSummary {
  const DashboardSummary({
    required this.overallAverage,
    required this.targetAverage,
    required this.averageDelta,
    required this.modulesCount,
    required this.assessmentsCount,
    required this.totalStudyMinutes,
    required this.weeklyStudyMinutes,
    required this.semesterLabel,
    required this.aiInsight,
  });

  final double overallAverage;
  final double targetAverage;
  final double averageDelta;
  final int modulesCount;
  final int assessmentsCount;
  final int totalStudyMinutes;
  final int weeklyStudyMinutes;
  final String semesterLabel;
  final String aiInsight;

  DashboardSummary copyWith({
    double? overallAverage,
    double? targetAverage,
    double? averageDelta,
    int? modulesCount,
    int? assessmentsCount,
    int? totalStudyMinutes,
    int? weeklyStudyMinutes,
    String? semesterLabel,
    String? aiInsight,
  }) {
    return DashboardSummary(
      overallAverage: overallAverage ?? this.overallAverage,
      targetAverage: targetAverage ?? this.targetAverage,
      averageDelta: averageDelta ?? this.averageDelta,
      modulesCount: modulesCount ?? this.modulesCount,
      assessmentsCount: assessmentsCount ?? this.assessmentsCount,
      totalStudyMinutes: totalStudyMinutes ?? this.totalStudyMinutes,
      weeklyStudyMinutes: weeklyStudyMinutes ?? this.weeklyStudyMinutes,
      semesterLabel: semesterLabel ?? this.semesterLabel,
      aiInsight: aiInsight ?? this.aiInsight,
    );
  }

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      overallAverage: (json['overall_average'] as num?)?.toDouble() ?? 0.0,
      targetAverage: (json['target_average'] as num?)?.toDouble() ?? 15.0,
      averageDelta: (json['average_delta'] as num?)?.toDouble() ?? 0.0,
      modulesCount: (json['modules_count'] as num?)?.toInt() ?? 0,
      assessmentsCount: (json['assessments_count'] as num?)?.toInt() ?? 0,
      totalStudyMinutes: (json['total_study_minutes'] as num?)?.toInt() ?? 0,
      weeklyStudyMinutes: (json['weekly_study_minutes'] as num?)?.toInt() ?? 0,
      semesterLabel: json['semester_label'] as String? ?? '',
      aiInsight: json['ai_insight'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'overall_average': overallAverage,
    'target_average': targetAverage,
    'average_delta': averageDelta,
    'modules_count': modulesCount,
    'assessments_count': assessmentsCount,
    'total_study_minutes': totalStudyMinutes,
    'weekly_study_minutes': weeklyStudyMinutes,
    'semester_label': semesterLabel,
    'ai_insight': aiInsight,
  };
}

/// Point de données pour la courbe d'évolution des notes sur 20.
class GradePoint {
  const GradePoint({
    required this.label,
    required this.score,
    required this.date,
    this.moduleName,
  });

  final String label;
  final double score;
  final DateTime date;
  final String? moduleName;

  factory GradePoint.fromJson(Map<String, dynamic> json) {
    return GradePoint(
      label: json['label'] as String? ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      moduleName: json['module_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'score': score,
    'date': date.toIso8601String(),
    'module_name': moduleName,
  };
}

/// Module identifié comme nécessitant une attention particulière.
class ModuleAlert {
  const ModuleAlert({
    required this.id,
    required this.code,
    required this.name,
    required this.average,
    required this.targetAverage,
    required this.priority,
    required this.reason,
    this.nextDeadlineLabel,
  });

  final String id;
  final String code;
  final String name;
  final double average;
  final double targetAverage;
  final PriorityLevel priority;
  final String reason;
  final String? nextDeadlineLabel;

  factory ModuleAlert.fromJson(Map<String, dynamic> json) {
    return ModuleAlert(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      average: (json['average'] as num?)?.toDouble() ?? 0.0,
      targetAverage: (json['target_average'] as num?)?.toDouble() ?? 12.0,
      priority: PriorityLevel.fromApi(json['priority'] as String?),
      reason: json['reason'] as String? ?? '',
      nextDeadlineLabel: json['next_deadline_label'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'average': average,
    'target_average': targetAverage,
    'priority': priority.apiValue,
    'reason': reason,
    'next_deadline_label': nextDeadlineLabel,
  };
}

/// Évaluation récente enregistrée par l'étudiant.
class AssessmentRecord {
  const AssessmentRecord({
    required this.id,
    required this.title,
    required this.moduleId,
    required this.moduleName,
    required this.score,
    required this.coefficient,
    required this.type,
    required this.date,
  });

  final String id;
  final String title;
  final String moduleId;
  final String moduleName;
  final double score;
  final double coefficient;
  final AssessmentType type;
  final DateTime date;

  factory AssessmentRecord.fromJson(Map<String, dynamic> json) {
    return AssessmentRecord(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      moduleId: json['module_id'] as String? ?? '',
      moduleName: json['module_name'] as String? ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      coefficient: (json['coefficient'] as num?)?.toDouble() ?? 1.0,
      type: AssessmentType.fromApi(json['type'] as String?),
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'module_id': moduleId,
    'module_name': moduleName,
    'score': score,
    'coefficient': coefficient,
    'type': type.apiValue,
    'date': date.toIso8601String(),
  };
}

/// Option de module utilisée lors de l'ajout d'une évaluation.
class ModuleOption {
  const ModuleOption({
    required this.id,
    required this.code,
    required this.name,
  });

  final String id;
  final String code;
  final String name;

  factory ModuleOption.fromJson(Map<String, dynamic> json) {
    return ModuleOption(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'code': code, 'name': name};
}

/// Payload envoyé à l'API FastAPI lors de la création d'une évaluation.
class CreateAssessmentRequest {
  const CreateAssessmentRequest({
    required this.title,
    required this.moduleId,
    required this.moduleName,
    required this.score,
    required this.coefficient,
    required this.type,
    required this.date,
  });

  final String title;
  final String moduleId;
  final String moduleName;
  final double score;
  final double coefficient;
  final AssessmentType type;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'title': title,
    'module_id': moduleId,
    'score': score,
    'coefficient': coefficient,
    'type': type.apiValue,
    'date': date.toIso8601String(),
  };
}

/// Agrégat complet renvoyé par l'endpoint `GET /api/v1/dashboard`.
class DashboardData {
  const DashboardData({
    required this.student,
    required this.summary,
    required this.gradeHistory,
    required this.watchedModules,
    required this.recentAssessments,
    required this.availableModules,
    this.isDemoData = false,
  });

  final StudentProfile student;
  final DashboardSummary summary;
  final List<GradePoint> gradeHistory;
  final List<ModuleAlert> watchedModules;
  final List<AssessmentRecord> recentAssessments;
  final List<ModuleOption> availableModules;

  /// Indique explicitement si les données proviennent d'un jeu de démonstration.
  final bool isDemoData;

  bool get isEmpty =>
      summary.modulesCount == 0 &&
      summary.assessmentsCount == 0 &&
      gradeHistory.isEmpty &&
      watchedModules.isEmpty &&
      recentAssessments.isEmpty;

  DashboardData copyWith({
    StudentProfile? student,
    DashboardSummary? summary,
    List<GradePoint>? gradeHistory,
    List<ModuleAlert>? watchedModules,
    List<AssessmentRecord>? recentAssessments,
    List<ModuleOption>? availableModules,
    bool? isDemoData,
  }) {
    return DashboardData(
      student: student ?? this.student,
      summary: summary ?? this.summary,
      gradeHistory: gradeHistory ?? this.gradeHistory,
      watchedModules: watchedModules ?? this.watchedModules,
      recentAssessments: recentAssessments ?? this.recentAssessments,
      availableModules: availableModules ?? this.availableModules,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      student: StudentProfile.fromJson(
        json['student'] as Map<String, dynamic>? ?? const {},
      ),
      summary: DashboardSummary.fromJson(
        json['summary'] as Map<String, dynamic>? ?? const {},
      ),
      gradeHistory: (json['grade_history'] as List<dynamic>? ?? const [])
          .map((item) => GradePoint.fromJson(item as Map<String, dynamic>))
          .toList(),
      watchedModules: (json['watched_modules'] as List<dynamic>? ?? const [])
          .map((item) => ModuleAlert.fromJson(item as Map<String, dynamic>))
          .toList(),
      recentAssessments:
          (json['recent_assessments'] as List<dynamic>? ?? const [])
              .map(
                (item) =>
                    AssessmentRecord.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
      availableModules:
          (json['available_modules'] as List<dynamic>? ?? const [])
              .map(
                (item) => ModuleOption.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
      isDemoData: json['is_demo_data'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'student': student.toJson(),
    'summary': summary.toJson(),
    'grade_history': gradeHistory.map((e) => e.toJson()).toList(),
    'watched_modules': watchedModules.map((e) => e.toJson()).toList(),
    'recent_assessments': recentAssessments.map((e) => e.toJson()).toList(),
    'available_modules': availableModules.map((e) => e.toJson()).toList(),
    'is_demo_data': isDemoData,
  };
}

/// Utilitaires de formatage académique en français.
abstract final class AcademicFormatters {
  static const List<String> _monthsFr = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  static String formatScore(double score, {int? decimals}) {
    // Keep meaningful hundredths so 11.99 is never displayed as 12.0.
    final text = score.toStringAsFixed(decimals ?? 2);
    final compact = decimals == null && text.endsWith('0')
        ? text.substring(0, text.length - 1)
        : text;
    return compact.replaceAll('.', ',');
  }

  static String formatDelta(double delta) {
    final prefix = delta >= 0 ? '+' : '';
    return '$prefix${formatScore(delta)} pts';
  }

  static String formatDuration(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours == 0) return '${minutes}m';
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }

  static String formatShortDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthsFr[date.month - 1];
    return '$day $month ${date.year}';
  }
}
