// lib/domain/entities/health_data.dart

class Workout {
  final String type;
  final DateTime startTime;
  final DateTime endTime;
  final String duration; // calculated string
  final double calories;
  final int steps;
  final double distance; // meters
  final double avgHeartRate;
  final double peakHeartRate;
  final double avgSpeed;

  Workout({
    required this.type,
    required this.startTime,
    required this.endTime,
    required this.duration,
    required this.calories,
    required this.steps,
    required this.distance,
    required this.avgHeartRate,
    required this.peakHeartRate,
    required this.avgSpeed,
  });

  // Helper to convert to JSON for the API
  Map<String, dynamic> toJson() {
    return {
      "type": type,
      "startTime": startTime.toIso8601String(),
      "endTime": endTime.toIso8601String(),
      "totalDuration": duration,
      "calories": calories,
      "steps": steps,
      "distance": distance,
      "avgHeartRate": avgHeartRate,
      "peakHeartRate": peakHeartRate,
      "avgSpeed": avgSpeed,
    };
  }
}

// Ensure your main HealthData class includes the list of these Workouts
class HealthData {
  final int steps;
  final double activeCalories;
  final double distance; // in meters
  final double speed; // in m/s
  final int activityMinutes; // Activity intensity
  final DateTime date;
  final List<Workout> workouts;

  HealthData({
    required this.steps,
    required this.activeCalories,
    required this.distance,
    required this.speed,
    required this.activityMinutes,
    required this.date,
    required this.workouts,
  });
}
