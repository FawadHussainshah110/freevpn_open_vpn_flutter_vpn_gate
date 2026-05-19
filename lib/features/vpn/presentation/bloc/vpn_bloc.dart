import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/repositories/vpn_repository.dart';
import '../../domain/usecases/connect_vpn.dart';
import '../../domain/usecases/disconnect_vpn.dart';
import '../../../servers/domain/entities/vpn_server.dart';
import 'vpn_event.dart';
import 'vpn_state.dart';

class VpnBloc extends Bloc<VpnEvent, VpnState> {
  final ConnectVpnUseCase connectVpnUseCase;
  final DisconnectVpnUseCase disconnectVpnUseCase;
  final VpnRepository repository;
  StreamSubscription? _statusSubscription;
  StreamSubscription? _throughputSubscription;

  VpnBloc({
    required this.connectVpnUseCase,
    required this.disconnectVpnUseCase,
    required this.repository,
  }) : super(const VpnInitial(selectedServer: null)) {
    on<ConnectVpnRequested>(_onConnectVpnRequested);
    on<DisconnectVpnRequested>(_onDisconnectVpnRequested);
    on<VpnStatusChanged>(_onVpnStatusChanged);
    on<SelectServerRequested>(_onSelectServerRequested);
    on<VpnStatsUpdated>(_onVpnStatsUpdated);

    _monitorVpnStatus();
  }

  void _monitorVpnStatus() {
    _statusSubscription = repository.vpnStatusStream.listen((status) {
      add(VpnStatusChanged(status.name));
    });

    _throughputSubscription = repository.throughputStream.listen((stats) {
      add(VpnStatsUpdated(
        byteIn: stats['byteIn'] ?? '0.00 KB',
        byteOut: stats['byteOut'] ?? '0.00 KB',
        duration: stats['duration'] ?? '00:00:00',
      ));
    });
  }

  VpnServer? get _currentSelectedServer => state.selectedServer;

  Future<void> _onConnectVpnRequested(ConnectVpnRequested event, Emitter<VpnState> emit) async {
    // 1. Pre-verify native Android VPN permissions before emitting any connecting state
    final permissionResult = await repository.requestPermission();
    
    bool isGranted = false;
    permissionResult.fold(
      (failure) => isGranted = false,
      (granted) => isGranted = granted,
    );
    
    if (!isGranted) {
      // Halt immediately and emit permission denial error!
      emit(VpnError('VPN permission was denied by the user.', selectedServer: event.server));
      return;
    }

    // 2. Permission is guaranteed! Now we transition the UI to connecting
    emit(VpnConnecting(selectedServer: event.server));
    
    // 3. Establish the connection to the verified non-overloaded server
    final result = await connectVpnUseCase(event.server);
    result.fold(
      (failure) => emit(VpnError(failure.message, selectedServer: event.server)),
      (_) {}, // Status stream will handle transitioning to connected
    );
  }

  Future<void> _onDisconnectVpnRequested(DisconnectVpnRequested event, Emitter<VpnState> emit) async {
    final server = _currentSelectedServer;
    final result = await disconnectVpnUseCase(NoParams());
    result.fold(
      (failure) => emit(VpnError(failure.message, selectedServer: server)),
      (report) => emit(VpnDisconnectedReport(report, selectedServer: server)), // Show modal
    );
  }

  void _onVpnStatusChanged(VpnStatusChanged event, Emitter<VpnState> emit) {
    final server = _currentSelectedServer;
    switch (event.status) {
      case 'initial':
      case 'disconnected':
        if (state is! VpnDisconnectedReport) {
           emit(VpnUnconnected(selectedServer: server));
        }
        break;
      case 'connecting':
        emit(VpnConnecting(selectedServer: server));
        break;
      case 'connected':
        emit(VpnConnected(selectedServer: server));
        break;
      case 'error':
        emit(VpnError('VPN Status Error', selectedServer: server));
        break;
    }
  }

  void _onVpnStatsUpdated(VpnStatsUpdated event, Emitter<VpnState> emit) {
    if (state is VpnConnected || state is VpnConnecting) {
      emit(VpnConnected(
        selectedServer: _currentSelectedServer,
        byteIn: event.byteIn,
        byteOut: event.byteOut,
        duration: event.duration,
      ));
    }
  }

  void _onSelectServerRequested(SelectServerRequested event, Emitter<VpnState> emit) {
    emit(VpnUnconnected(selectedServer: event.server));
  }

  @override
  Future<void> close() {
    _statusSubscription?.cancel();
    _throughputSubscription?.cancel();
    return super.close();
  }
}

