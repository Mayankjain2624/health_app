import 'package:equatable/equatable.dart';

abstract class HealthEvent extends Equatable {
  const HealthEvent();

  @override
  List<Object> get props => [];
}

// Action to load data when screen opens
class LoadHealthData extends HealthEvent {}

// Action to push data to backend when button is pressed
class SyncHealthData extends HealthEvent {}