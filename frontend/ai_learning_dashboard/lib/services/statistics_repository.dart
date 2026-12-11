import '../models/statistics_models.dart';

/// Loads statistics from the FastAPI statistics endpoints.
abstract interface class StatisticsRepository {
  Future<StatisticsSnapshot> fetchStatistics({
    required StatisticsPeriod period,
    String? moduleId,
    DateTime? startDate,
    DateTime? endDate,
  });
}
