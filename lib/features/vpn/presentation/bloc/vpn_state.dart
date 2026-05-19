import 'package:equatable/equatable.dart';
import '../../domain/entities/vpn_report.dart';
import '../../../servers/domain/entities/vpn_server.dart';

abstract class VpnState extends Equatable {
  final VpnServer? selectedServer;

  const VpnState({this.selectedServer});
  
  @override
  List<Object?> get props => [selectedServer];
}

class VpnInitial extends VpnState {
  const VpnInitial({super.selectedServer});
}

class VpnUnconnected extends VpnState {
  const VpnUnconnected({super.selectedServer});
}

class VpnConnecting extends VpnState {
  const VpnConnecting({super.selectedServer});
}

class VpnConnected extends VpnState {
  final String byteIn;
  final String byteOut;
  final String duration;

  const VpnConnected({
    super.selectedServer,
    this.byteIn = '0.00 KB',
    this.byteOut = '0.00 KB',
    this.duration = '00:00:00',
  });

  @override
  List<Object?> get props => [selectedServer, byteIn, byteOut, duration];
}

class VpnDisconnectedReport extends VpnState {
  final VpnReport report;

  const VpnDisconnectedReport(this.report, {super.selectedServer});

  @override
  List<Object?> get props => [report, selectedServer];
}

class VpnError extends VpnState {
  final String message;

  const VpnError(this.message, {super.selectedServer});

  @override
  List<Object?> get props => [message, selectedServer];
}
