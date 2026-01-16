import 'package:equatable/equatable.dart';
import '../../domain/entities/health_data.dart';

abstract class HealthState extends Equatable {
  const HealthState();

  @override
  List<Object> get props => [];
}

class HealthInitial extends HealthState {}

class HealthLoading extends HealthState {}

class HealthLoaded extends HealthState {
  final HealthData data;

  const HealthLoaded(this.data);

  @override
  List<Object> get props => [data];
}

class HealthError extends HealthState {
  final String message;

  const HealthError(this.message);

  @override
  List<Object> get props => [message];
}