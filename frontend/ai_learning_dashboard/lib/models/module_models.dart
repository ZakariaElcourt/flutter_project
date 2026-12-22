/// Modèle représentant un module académique complet pour l'écran « Mes modules ».
class AcademicModule {
  const AcademicModule({
    required this.id,
    required this.name,
    required this.coefficient,
    this.average,
    this.revisionCounts,
    this.assessmentsCount,
    this.studySessionsCount,
    this.code,
    this.description,
  });

  final String id;
  final String name;
  final double coefficient;
  final double? average;
  final Map<String, int>? revisionCounts;
  final int? assessmentsCount;
  final int? studySessionsCount;
  final String? code;
  final String? description;

  AcademicModule copyWith({
    String? id,
    String? name,
    double? coefficient,
    double? average,
    Map<String, int>? revisionCounts,
    int? assessmentsCount,
    int? studySessionsCount,
    String? code,
    String? description,
  }) {
    return AcademicModule(
      id: id ?? this.id,
      name: name ?? this.name,
      coefficient: coefficient ?? this.coefficient,
      average: average ?? this.average,
      revisionCounts: revisionCounts ?? this.revisionCounts,
      assessmentsCount: assessmentsCount ?? this.assessmentsCount,
      studySessionsCount: studySessionsCount ?? this.studySessionsCount,
      code: code ?? this.code,
      description: description ?? this.description,
    );
  }

  factory AcademicModule.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    return AcademicModule(
      id: rawId?.toString() ?? '',
      name: json['name'] as String? ?? '',
      coefficient: (json['coefficient'] as num?)?.toDouble() ?? 1.0,
      average: (json['average'] as num?)?.toDouble(),
      assessmentsCount: (json['assessments_count'] as num?)?.toInt(),
      code: json['code'] as String?,
      description: json['description'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'coefficient': coefficient,
    'average': average,
    'assessments_count': assessmentsCount,
    'code': code,
    'description': description,
  };
}

/// Payload envoyé à FastAPI pour créer un module (`POST /api/v1/modules`).
class CreateModuleRequest {
  const CreateModuleRequest({
    required this.name,
    required this.code,
    required this.coefficient,
  });

  final String name;
  final String code;
  final double coefficient;

  Map<String, dynamic> toJson() => {
    'name': name,
    'code': code,
    'coefficient': coefficient,
  };
}

/// Payload envoyé à FastAPI pour modifier un module (`PATCH /api/v1/modules/{id}`).
class UpdateModuleRequest {
  const UpdateModuleRequest({
    required this.name,
    required this.code,
    required this.coefficient,
  });

  final String name;
  final String code;
  final double coefficient;

  Map<String, dynamic> toJson() => {
    'name': name,
    'code': code,
    'coefficient': coefficient,
  };
}

/// Réponse du repository pour la liste de modules.
class ModulesCatalogResponse {
  const ModulesCatalogResponse({required this.modules});

  final List<AcademicModule> modules;
}
