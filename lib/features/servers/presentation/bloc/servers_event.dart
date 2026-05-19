import 'package:equatable/equatable.dart';

abstract class ServersEvent extends Equatable {
  const ServersEvent();

  @override
  List<Object?> get props => [];
}

class LoadServersRequested extends ServersEvent {}

class AutoSelectServerRequested extends ServersEvent {}
