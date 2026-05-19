import 'package:equatable/equatable.dart';
import '../../../servers/domain/entities/vpn_server.dart';

abstract class VpnEvent extends Equatable {
  const VpnEvent();

  @override
  List<Object?> get props => [];
}

class ConnectVpnRequested extends VpnEvent {
  final VpnServer server;

  const ConnectVpnRequested(this.server);

  @override
  List<Object?> get props => [server];
}

class DisconnectVpnRequested extends VpnEvent {}

class VpnStatusChanged extends VpnEvent {
  final String status;

  const VpnStatusChanged(this.status);

  @override
  List<Object?> get props => [status];
}

class SelectServerRequested extends VpnEvent {
  final VpnServer server;

  const SelectServerRequested(this.server);

  @override
  List<Object?> get props => [server];
}

class VpnStatsUpdated extends VpnEvent {
  final String byteIn;
  final String byteOut;
  final String duration;

  const VpnStatsUpdated({
    required this.byteIn,
    required this.byteOut,
    required this.duration,
  });

  @override
  List<Object?> get props => [byteIn, byteOut, duration];
}

