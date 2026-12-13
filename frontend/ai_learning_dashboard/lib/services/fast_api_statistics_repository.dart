import '../core/network/api_client.dart';
import '../data/services/statistics_api_service.dart';
import '../models/statistics_models.dart';
import 'statistics_repository.dart';

class FastApiStatisticsRepository implements StatisticsRepository {
  FastApiStatisticsRepository({ApiClient? client, DateTime Function()? clock})
    : _api = StatisticsApiService(client ?? ApiClient()),
      _clock = clock ?? DateTime.now;

  final StatisticsApiService _api;
  final DateTime Function() _clock;

  @override
  Future<StatisticsSnapshot> fetchStatistics({
    required StatisticsPeriod period,
    String? moduleId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final id = _parseModuleId(moduleId);
    final range = startDate == null && endDate == null
        ? _dateRange(period, _clock())
        : _StatisticsDateRange(start: startDate, end: endDate);
    try {
      final statistics = await _api.getStatistics(
        moduleId: id,
        startDate: range.start,
        endDate: range.end,
      );
      final availableModules = await _api.getModulesStatistics(
        startDate: range.start,
        endDate: range.end,
      );
      final moduleStatistics = id == null
          ? availableModules
          : [
              await _api.getModuleStatistics(
                id,
                startDate: range.start,
                endDate: range.end,
              ),
            ];

      return StatisticsSnapshot.fromApi(
        statistics: statistics,
        availableModules: availableModules,
        moduleStatistics: moduleStatistics,
      );
    } on ApiException catch (error) {
      if (id != null && error.isNotFound) throw StatisticsModuleMissing();
      throw StatisticsRepositoryException(error.message);
    }
  }

  int? _parseModuleId(String? moduleId) {
    if (moduleId == null) return null;
    final id = int.tryParse(moduleId);
    if (id == null || id <= 0) {
      throw StatisticsRepositoryException(
        'Identifiant de module invalide : "$moduleId".',
      );
    }
    return id;
  }

  _StatisticsDateRange _dateRange(
    StatisticsPeriod period,
    DateTime currentTime,
  ) {
    final today = DateTime(
      currentTime.year,
      currentTime.month,
      currentTime.day,
    );
    final start = switch (period) {
      StatisticsPeriod.last7Days => today.subtract(const Duration(days: 6)),
      StatisticsPeriod.last30Days => today.subtract(const Duration(days: 29)),
      StatisticsPeriod.last3Months => _subtractCalendarMonths(today, 3),
      StatisticsPeriod.all => null,
    };
    return _StatisticsDateRange(
      start: start,
      end: start == null ? null : today,
    );
  }

  DateTime _subtractCalendarMonths(DateTime date, int months) {
    final monthIndex = date.year * 12 + date.month - 1 - months;
    final year = monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    final lastDayOfMonth = DateTime(year, month + 1, 0).day;
    final day = date.day < lastDayOfMonth ? date.day : lastDayOfMonth;
    return DateTime(year, month, day);
  }
}

class _StatisticsDateRange {
  const _StatisticsDateRange({required this.start, required this.end});

  final DateTime? start;
  final DateTime? end;
}

final StatisticsRepository defaultStatisticsRepository =
    FastApiStatisticsRepository(client: sharedApiClient);

class StatisticsRepositoryException implements Exception {
  const StatisticsRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
