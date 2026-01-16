import 'dart:convert';
import 'dart:io';
import 'package:health/health.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import '../../domain/entities/health_data.dart';
import '../../domain/repositories/health_repository.dart';

class HealthRepositoryImpl implements HealthRepository {
  final Health health = Health();

  // Use your PC's IP address (USB tethering needs 'adb reverse tcp:3000 tcp:3000')
  final String backendUrl = 'http://localhost:3000/api/sync';

  @override
  Future<HealthData> getDailyHealthData() async {
    print("--- 1. CONFIGURING HEALTH CONNECT ---");
    await health.configure();

    // Define types to read - EXPANDED LIST
    var types = [
      HealthDataType.STEPS,
      HealthDataType.ACTIVE_ENERGY_BURNED,
      HealthDataType.WORKOUT,
      HealthDataType.DISTANCE_DELTA,
      HealthDataType.HEART_RATE,
      HealthDataType.SPEED,
    ];

    print("--- 2. FETCHING DATA ---");
    var now = DateTime.now();
    var midnight = DateTime(now.year, now.month, now.day);

    // --- A. FETCH RAW DATA ---
    List<HealthDataPoint> stepPoints = [];
    List<HealthDataPoint> caloriePoints = [];
    List<HealthDataPoint> distancePoints = [];
    List<HealthDataPoint> workoutPoints = [];
    List<HealthDataPoint> speedPoints = [];

    try {
      // Fetch all health data types at once for better deduplication
      var allPoints = await health.getHealthDataFromTypes(
        startTime: midnight,
        endTime: now,
        types: types,
      );

      print("📥 Raw data points fetched: ${allPoints.length}");

      // Deduplicate FIRST (before separating by type)
      allPoints = Health().removeDuplicates(allPoints);
      print("✅ After deduplication: ${allPoints.length}");

      // Now separate by type
      stepPoints = allPoints
          .where((p) => p.type == HealthDataType.STEPS)
          .toList();
      caloriePoints = allPoints
          .where((p) => p.type == HealthDataType.ACTIVE_ENERGY_BURNED)
          .toList();
      distancePoints = allPoints
          .where((p) => p.type == HealthDataType.DISTANCE_DELTA)
          .toList();
      workoutPoints = allPoints
          .where((p) => p.type == HealthDataType.WORKOUT)
          .toList();
      speedPoints = allPoints
          .where((p) => p.type == HealthDataType.SPEED)
          .toList();

      print("   Steps points: ${stepPoints.length}");
      print("   Calorie points: ${caloriePoints.length}");
      print("   Distance points: ${distancePoints.length}");
    } catch (e) {
      print("❌ Error fetching raw data: $e");
    }

    // --- C. CALCULATE DAILY TOTALS ---
    int totalSteps = 0;
    double totalCalories = 0.0;
    double totalDistance = 0.0;
    double avgSpeed = 0.0;
    int activityMinutes = 0;

    // 1. Sum Steps (deduplicated)
    for (var p in stepPoints) {
      if (p.value is NumericHealthValue) {
        totalSteps += (p.value as NumericHealthValue).numericValue.toInt();
      }
    }

    // 2. Sum Real Calories (No more estimating!)
    for (var p in caloriePoints) {
      if (p.value is NumericHealthValue) {
        totalCalories += (p.value as NumericHealthValue).numericValue
            .toDouble();
      }
    }

    // If no calories data, try TOTAL_CALORIES_BURNED as fallback
    if (totalCalories == 0.0) {
      try {
        var totalCaloriePoints = await health.getHealthDataFromTypes(
          startTime: midnight,
          endTime: now,
          types: [HealthDataType.TOTAL_CALORIES_BURNED],
        );
        totalCaloriePoints = Health().removeDuplicates(totalCaloriePoints);
        for (var p in totalCaloriePoints) {
          if (p.value is NumericHealthValue) {
            totalCalories += (p.value as NumericHealthValue).numericValue
                .toDouble();
          }
        }
      } catch (e) {
        print("⚠️ Could not fetch TOTAL_CALORIES_BURNED: $e");
      }
    }

    // If still no data, estimate from steps (0.04 cal per step)
    if (totalCalories == 0.0 && totalSteps > 0) {
      totalCalories = totalSteps * 0.04;
      print("📝 Estimated calories from steps");
    }

    // 3. Sum Distance (in meters) - FETCHING from Health Connect
    for (var p in distancePoints) {
      if (p.value is NumericHealthValue) {
        totalDistance += (p.value as NumericHealthValue).numericValue
            .toDouble();
      }
    }

    // If no distance data from Health Connect, calculate from steps
    // Average stride: 0.762 meters per step
    if (totalDistance == 0.0 && totalSteps > 0) {
      totalDistance = totalSteps * 0.762;
      print("📝 Calculated distance from steps (no GPS data available)");
    }

    // 4. Calculate Average Speed (m/s)
    double totalSpeed = 0.0;
    int speedCount = 0;
    for (var p in speedPoints) {
      if (p.value is NumericHealthValue) {
        totalSpeed += (p.value as NumericHealthValue).numericValue.toDouble();
        speedCount++;
      }
    }
    avgSpeed = speedCount > 0 ? totalSpeed
        / speedCount : 0.0;

    // 5. Calculate Activity Minutes from Workouts
    // Since MOVE_MINUTES doesn't exist, we'll calculate from workout durations
    for (var point in workoutPoints) {
      if (point.value is WorkoutHealthValue) {
        int duration = point.dateTo.difference(point.dateFrom).inMinutes;
        activityMinutes += duration;
      }
    }

    print("\n📊 DAILY SUMMARY:");
    print("   Steps: $totalSteps");
    print("   Calories: ${totalCalories.toStringAsFixed(1)} kcal");
    print("   Distance: ${(totalDistance / 1000).toStringAsFixed(2)} km");
    print("   Avg Speed: ${(avgSpeed * 3.6).toStringAsFixed(2)} km/h");
    print("   Activity Minutes: $activityMinutes mins");

    // --- D. PROCESS WORKOUTS ---
    List<Workout> detailedWorkouts = [];

    // Note: Workouts only appear if you explicitly started a "Run" or "Gym" session
    // in an app like Google Fit. Just walking around does not create a "Workout".
    for (var point in workoutPoints) {
      if (point.value is WorkoutHealthValue) {
        var wValue = point.value as WorkoutHealthValue;

        // Extract the actual workout activity name (e.g., "CYCLING", "RUNNING")
        String workoutType = wValue.workoutActivityType?.name ?? "UNKNOWN";

        detailedWorkouts.add(
          Workout(
            type: workoutType,
            startTime: point.dateFrom,
            endTime: point.dateTo,
            duration:
                "${point.dateTo.difference(point.dateFrom).inMinutes} mins",
            calories: wValue.totalEnergyBurned?.toDouble() ?? 0,
            steps: 0, // Hard to isolate specific steps per workout
            distance: wValue.totalDistance?.toDouble() ?? 0,
            avgHeartRate: 0,
            peakHeartRate: 0,
            avgSpeed: 0,
          ),
        );
      }
    }

    return HealthData(
      steps: totalSteps,
      activeCalories: totalCalories,
      distance: totalDistance,
      speed: avgSpeed,
      activityMinutes: activityMinutes,
      date: now,
      workouts: detailedWorkouts,
    );
  }

  @override
  Future<void> syncDataToBackend(HealthData data) async {
    print("--- SYNCING TO: $backendUrl ---");

    var body = jsonEncode({
      "userId": "real_device_user",
      "date": data.date.toIso8601String().split('T')[0],
      "steps": data.steps,
      "calories": data.activeCalories,
      "distance": data.distance,
      "speed": data.speed,
      "activityMinutes": data.activityMinutes,
      "workouts": data.workouts.map((w) => w.toJson()).toList(),
    });

    try {
      final response = await http
          .post(
            Uri.parse(backendUrl),
            headers: {"Content-Type": "application/json"},
            body: body,
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        print("✅ SYNC SUCCESSFUL!");
      } else {
        print("⚠️ SYNC FAILED: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      print("❌ NETWORK ERROR: $e");
      print("Hint: Make sure your phone and PC are on the same WiFi.");
      print("Hint: Check if Windows Firewall is blocking Node.js.");
    }
  }
}
