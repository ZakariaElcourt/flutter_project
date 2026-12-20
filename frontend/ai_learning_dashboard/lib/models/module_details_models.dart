class LearningModule {
  LearningModule({
    required this.id,
    required this.name,
    required this.code,
    required this.coefficient,
    List<ModuleAssessment> assessments = const [],
  }) : assessments = List.unmodifiable(assessments),
       statistics = ModuleStatistics.fromAssessments(assessments);

  final String id;
  final String name;
  final String code;
  final double coefficient;
  final List<ModuleAssessment> assessments;
  final ModuleStatistics statistics;

  List<ModuleAssessment> get chronologicalAssessments {
    final sorted = List<ModuleAssessment>.of(assessments)
      ..sort((a, b) => a.date.compareTo(b.date));
    return sorted;
  }

  LearningModule copyWith({
    String? id,
    String? name,
    String? code,
    double? coefficient,
    List<ModuleAssessment>? assessments,
  }) {
    return LearningModule(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      coefficient: coefficient ?? this.coefficient,
      assessments: assessments ?? this.assessments,
    );
  }
}

class ModuleAssessment {
  const ModuleAssessment({
    required this.id,
    required this.title,
    required this.score,
    required this.date,
    this.studyDuration = 0,
    this.notes,
  });

  final String id;
  final String title;
  final double score;
  final DateTime date;
  final int studyDuration;
  final String? notes;
}

class ModuleStatistics {
  const ModuleStatistics({
    required this.average,
    required this.bestScore,
    required this.lastScore,
    required this.assessmentsCount,
  });

  final double? average;
  final double? bestScore;
  final double? lastScore;
  final int assessmentsCount;

  factory ModuleStatistics.fromAssessments(List<ModuleAssessment> assessments) {
    if (assessments.isEmpty) {
      return const ModuleStatistics(
        average: null,
        bestScore: null,
        lastScore: null,
        assessmentsCount: 0,
      );
    }

    final chronological = List<ModuleAssessment>.of(assessments)
      ..sort((a, b) => a.date.compareTo(b.date));
    final scores = assessments.map((assessment) => assessment.score);
    return ModuleStatistics(
      average: scores.reduce((sum, score) => sum + score) / assessments.length,
      bestScore: scores.reduce((best, score) => score > best ? score : best),
      lastScore: chronological.last.score,
      assessmentsCount: assessments.length,
    );
  }
}

class ModuleAssessmentInput {
  const ModuleAssessmentInput({
    required this.title,
    required this.score,
    required this.date,
    this.studyDuration,
    this.notes,
  });

  final String title;
  final double score;
  final DateTime date;
  // Omit an unchanged duration on partial updates.
  final int? studyDuration;
  final String? notes;

  Map<String, Object?> toJson() => {
    'title': title,
    'score': score,
    'assessment_date': date.toIso8601String().split('T').first,
    if (studyDuration != null) 'study_duration': studyDuration,
    if (notes != null) 'notes': notes,
  };
}
