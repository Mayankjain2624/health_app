import 'package:flutter_bloc/flutter_bloc.dart';
import 'health_event.dart';
import 'health_state.dart';
import '../../domain/repositories/health_repository.dart';

class HealthBloc extends Bloc<HealthEvent, HealthState> {
  final HealthRepository repository;

  HealthBloc(this.repository) : super(HealthInitial()) {
    // 1. Handle Loading Data (Start)
    on<LoadHealthData>((event, emit) async {
      emit(HealthLoading());
      try {
        final data = await repository.getDailyHealthData();
        emit(HealthLoaded(data));
        // Auto-sync to backend after loading data
        await repository.syncDataToBackend(data);
      } catch (e) {
        emit(HealthError("Failed to fetch: $e"));
      }
    });

    // 2. Handle Syncing Data (Button Press)
    on<SyncHealthData>((event, emit) async {
      // We only sync if we already have loaded data
      if (state is HealthLoaded) {
        try {
          final currentData = (state as HealthLoaded).data;
          await repository.syncDataToBackend(currentData);
          // Optional: You could emit a "SyncSuccess" state here if you wanted specific UI feedback
        } catch (e) {
          // Just log it, don't break the UI state
          print("Sync failed in Bloc: $e");
        }
      }
    });
  }
}
