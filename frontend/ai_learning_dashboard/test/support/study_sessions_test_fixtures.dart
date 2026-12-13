import 'package:ai_learning_dashboard/models/api/study_session_model.dart';
import 'package:ai_learning_dashboard/services/study_sessions_repository.dart';

class MemoryStudySessionsRepository implements StudySessionsRepository {
  MemoryStudySessionsRepository({
    List<StudySessionModel> sessions = const [],
    this.errorMessage,
  }) : _sessions = List.of(sessions);

  final List<StudySessionModel> _sessions;
  final String? errorMessage;
  int fetchCount = 0;
  int? lastModuleId;
  int _nextId = 100;

  @override
  Future<List<StudySessionModel>> fetchStudySessions({int? moduleId}) async {
    fetchCount++;
    lastModuleId = moduleId;
    _throwIfConfigured();
    return List.unmodifiable(
      _sessions.where(
        (session) => moduleId == null || session.moduleId == moduleId,
      ),
    );
  }

  @override
  Future<StudySessionModel> fetchStudySession(int id) async {
    _throwIfConfigured();
    return _sessions.firstWhere((session) => session.id == id);
  }

  @override
  Future<StudySessionModel> createStudySession(StudySessionInput input) async {
    _throwIfConfigured();
    final session = StudySessionModel(
      id: _nextId++,
      moduleId: input.moduleId,
      title: input.title,
      sessionDate: input.sessionDate,
      durationMinutes: input.durationMinutes,
      description: input.description,
      createdAt: DateTime(2026, 12, 8),
    );
    _sessions.add(session);
    return session;
  }

  @override
  Future<StudySessionModel> updateStudySession(
    int id,
    StudySessionInput input,
  ) async {
    _throwIfConfigured();
    final index = _sessions.indexWhere((session) => session.id == id);
    if (index < 0) {
      throw const StudySessionsRepositoryException('Séance introuvable.');
    }
    final updated = StudySessionModel(
      id: id,
      moduleId: input.moduleId,
      title: input.title,
      sessionDate: input.sessionDate,
      durationMinutes: input.durationMinutes,
      description: input.description,
      createdAt: _sessions[index].createdAt,
    );
    _sessions[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteStudySession(int id) async {
    _throwIfConfigured();
    _sessions.removeWhere((session) => session.id == id);
  }

  void _throwIfConfigured() {
    if (errorMessage != null) {
      throw StudySessionsRepositoryException(errorMessage!);
    }
  }
}

StudySessionModel testStudySession({
  int id = 1,
  int moduleId = 1,
  String title = 'Révision des réseaux',
  DateTime? sessionDate,
  int durationMinutes = 45,
  String? description,
}) {
  return StudySessionModel(
    id: id,
    moduleId: moduleId,
    title: title,
    sessionDate: sessionDate ?? DateTime(2026, 12, 1),
    durationMinutes: durationMinutes,
    description: description,
    createdAt: DateTime(2026, 12, 1, 10),
  );
}
