import '../core/network/api_client.dart';
import '../data/services/study_session_api_service.dart';
import '../models/api/study_session_model.dart';

abstract interface class StudySessionsRepository {
  Future<List<StudySessionModel>> fetchStudySessions({int? moduleId});

  Future<StudySessionModel> fetchStudySession(int id);

  Future<StudySessionModel> createStudySession(StudySessionInput input);

  Future<StudySessionModel> updateStudySession(int id, StudySessionInput input);

  Future<void> deleteStudySession(int id);
}

class FastApiStudySessionsRepository implements StudySessionsRepository {
  FastApiStudySessionsRepository({ApiClient? client})
    : _api = StudySessionApiService(client ?? ApiClient());

  final StudySessionApiService _api;

  @override
  Future<List<StudySessionModel>> fetchStudySessions({int? moduleId}) async {
    return _withApiErrors(() => _api.getStudySessions(moduleId: moduleId));
  }

  @override
  Future<StudySessionModel> fetchStudySession(int id) {
    return _withApiErrors(() => _api.getStudySession(_requirePositiveId(id)));
  }

  @override
  Future<StudySessionModel> createStudySession(StudySessionInput input) async {
    final session = await _withApiErrors(() => _api.createStudySession(input));
    if (session.moduleId != input.moduleId) {
      throw const StudySessionsRepositoryException(
        'L’API a associé la séance à un autre module.',
      );
    }
    return session;
  }

  @override
  Future<StudySessionModel> updateStudySession(
    int id,
    StudySessionInput input,
  ) async {
    final session = await _withApiErrors(
      () => _api.updateStudySession(_requirePositiveId(id), input),
    );
    if (session.moduleId != input.moduleId) {
      throw const StudySessionsRepositoryException(
        'L’API a associé la séance à un autre module.',
      );
    }
    return session;
  }

  @override
  Future<void> deleteStudySession(int id) {
    return _withApiErrors(
      () => _api.deleteStudySession(_requirePositiveId(id)),
    );
  }

  Future<T> _withApiErrors<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException catch (error) {
      throw StudySessionsRepositoryException(error.message);
    }
  }

  int _requirePositiveId(int id) {
    if (id <= 0) {
      throw StudySessionsRepositoryException(
        'Identifiant de séance invalide : "$id".',
      );
    }
    return id;
  }
}

final StudySessionsRepository defaultStudySessionsRepository =
    FastApiStudySessionsRepository(client: sharedApiClient);

class StudySessionsRepositoryException implements Exception {
  const StudySessionsRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
