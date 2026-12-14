import '../models/statistics_models.dart';

/// The active filter points to a module that no longer exists.
class StatisticsModuleMissing implements Exception {}

/// Loads statistics from the FastAPI statistics endpoints.
abstract interface class StatisticsRepository {
  Future<StatisticsSnapshot> fetchStatistics({
    required StatisticsPeriod period,
    String? moduleId,
    DateTime? startDate,
    DateTime? endDate,
  });
}
