import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:health/health.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../domain/entities/health_data.dart';
import '../bloc/health_bloc.dart';
import '../bloc/health_event.dart';
import '../bloc/health_state.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  bool _permissionsRequested = false;

  @override
  void initState() {
    super.initState();
    _requestPermissionsOnStartup();
  }

  Future<void> _requestPermissionsOnStartup() async {
    if (_permissionsRequested) return;

    try {
      print("🔒 Requesting health permissions on startup...");

      // Step 1: Request Android system permission
      final activityStatus = await Permission.activityRecognition.request();
      print("Activity Recognition: $activityStatus");

      // Step 2: Request Health Connect permissions (the important part!)
      final health = Health();

      var typesToRead = [
        HealthDataType.STEPS,
        HealthDataType.ACTIVE_ENERGY_BURNED,
        HealthDataType.WORKOUT,
        HealthDataType.DISTANCE_DELTA,
        HealthDataType.HEART_RATE,
        HealthDataType.SPEED,
      ];

      // This will show Health Connect's permission dialog
      bool authorized = await health.requestAuthorization(typesToRead);
      print("✅ Health Connect Authorization: $authorized");

      _permissionsRequested = true;

      // Trigger data load after permissions
      if (mounted) {
        context.read<HealthBloc>().add(LoadHealthData());
      }
    } catch (e) {
      print("❌ Permission request error: $e");
      _permissionsRequested = true;

      // Still try to load data even if permission request fails
      if (mounted) {
        context.read<HealthBloc>().add(LoadHealthData());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Health Dashboard',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: "Refresh Data",
            onPressed: () {
              context.read<HealthBloc>().add(LoadHealthData());
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Refreshing health data...'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<HealthBloc, HealthState>(
        builder: (context, state) {
          if (state is HealthInitial || state is HealthLoading) {
            return _buildLoadingState();
          } else if (state is HealthLoaded) {
            return _buildDashboard(context, state.data);
          } else if (state is HealthError) {
            return _buildErrorState(state.message);
          }
          return Container();
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: const Color(0xFF6C63FF),
            strokeWidth: 3,
          ),
          const SizedBox(height: 16),
          Text(
            'Loading health data...',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              'Oops! Something went wrong',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, HealthData data) {
    return CustomScrollView(
      slivers: [
        // Header with date
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: const BoxDecoration(
              color: Color(0xFF6C63FF),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE, MMMM d').format(data.date),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Daily Activity',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Summary Cards - Row 1
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Row(
              children: [
                Expanded(
                  child: _buildModernSummaryCard(
                    "Steps",
                    "${data.steps}",
                    Icons.directions_walk_rounded,
                    const Color(0xFFFF6B6B),
                    const Color(0xFFFFE5E5),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildModernSummaryCard(
                    "Calories",
                    "${data.activeCalories.toStringAsFixed(0)}",
                    Icons.local_fire_department_rounded,
                    const Color(0xFFFF9F43),
                    const Color(0xFFFFEFE0),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Summary Cards - Row 2 (New)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: _buildModernSummaryCard(
                    "Distance",
                    "${(data.distance / 1000).toStringAsFixed(2)} km",
                    Icons.straighten_rounded,
                    const Color(0xFF4ECDC4),
                    const Color(0xFFE0F7F6),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildModernSummaryCard(
                    "Speed",
                    "${(data.speed * 3.6).toStringAsFixed(1)} km/h",
                    Icons.speed_rounded,
                    const Color(0xFF95E1D3),
                    const Color(0xFFE8F8F5),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Summary Cards - Row 3 (Activity Intensity)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: _buildModernSummaryCard(
              "Activity Intensity",
              "${data.activityMinutes} mins",
              Icons.trending_up_rounded,
              const Color(0xFFA8E6CF),
              const Color(0xFFEDF7F3),
            ),
          ),
        ),

        // Workouts Section Header
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Workout Sessions",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3436),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6C63FF).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "${data.workouts.length} total",
                    style: const TextStyle(
                      color: Color(0xFF6C63FF),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Workout List
        if (data.workouts.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.fitness_center_rounded,
                    size: 64,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "No workouts recorded today",
                    style: TextStyle(color: Colors.grey[500], fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Start exercising to see your activities here",
                    style: TextStyle(color: Colors.grey[400], fontSize: 12),
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) =>
                    _buildModernWorkoutCard(data.workouts[index]),
                childCount: data.workouts.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildModernSummaryCard(
    String title,
    String value,
    IconData icon,
    Color primaryColor,
    Color backgroundColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primaryColor, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D3436),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernWorkoutCard(Workout w) {
    final color = _getColorForWorkout(w.type);
    final displayName = _formatWorkoutType(w.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_getIconForWorkout(w.type), color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D3436),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: Colors.grey[500],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          w.duration,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF9F43).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${w.calories.toStringAsFixed(0)} kcal",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFF9F43),
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Metrics
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildModernMetricItem(
                  Icons.favorite_rounded,
                  "${w.avgHeartRate.toStringAsFixed(0)}",
                  "Avg HR",
                  const Color(0xFFFF6B6B),
                ),
                Container(width: 1, height: 40, color: Colors.grey[300]),
                _buildModernMetricItem(
                  Icons.timeline_rounded,
                  "${w.peakHeartRate.toStringAsFixed(0)}",
                  "Peak HR",
                  const Color(0xFFFF6B6B),
                ),
                Container(width: 1, height: 40, color: Colors.grey[300]),
                _buildModernMetricItem(
                  Icons.route_rounded,
                  "${(w.distance / 1000).toStringAsFixed(2)}",
                  "Distance (km)",
                  const Color(0xFF6C63FF),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernMetricItem(
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Color(0xFF2D3436),
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
      ],
    );
  }

  Color _getColorForWorkout(String type) {
    if (type.contains("Running")) return const Color(0xFFFF6B6B);
    if (type.contains("Walking")) return const Color(0xFF4ECDC4);
    if (type.contains("Cycling")) return const Color(0xFF45B7D1);
    if (type.contains("Yoga")) return const Color(0xFF96CEB4);
    return const Color(0xFF6C63FF);
  }

  IconData _getIconForWorkout(String type) {
    if (type.contains("Running")) return Icons.directions_run_rounded;
    if (type.contains("Walking")) return Icons.directions_walk_rounded;
    if (type.contains("Cycling")) return Icons.directions_bike_rounded;
    if (type.contains("Yoga")) return Icons.self_improvement_rounded;
    return Icons.fitness_center_rounded;
  }

  // Format workout type to readable name (e.g., "CYCLING" -> "Cycling")
  String _formatWorkoutType(String type) {
    return type
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
        .join(' ');
  }
}
