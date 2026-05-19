import 'package:equatable/equatable.dart';
import '../../domain/entities/vpn_server.dart';

abstract class ServersState extends Equatable {
  const ServersState();
  
  @override
  List<Object?> get props => [];
}

class ServersInitial extends ServersState {}

class ServersLoading extends ServersState {}

class ServersLoaded extends ServersState {
  final List<VpnServer> servers;

  const ServersLoaded(this.servers);

  @override
  List<Object?> get props => [servers];
}

class AutoSelectedServerLoaded extends ServersState {
  final VpnServer server;

  const AutoSelectedServerLoaded(this.server);

  @override
  List<Object?> get props => [server];
}

class ServersError extends ServersState {
  final String message;

  const ServersError(this.message);

  @override
  List<Object?> get props => [message];
}
