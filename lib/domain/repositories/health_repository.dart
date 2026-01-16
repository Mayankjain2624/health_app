import '../entities/health_data.dart';

abstract class HealthRepository {
  Future<HealthData> getDailyHealthData();
  Future<void> syncDataToBackend(HealthData data);
}