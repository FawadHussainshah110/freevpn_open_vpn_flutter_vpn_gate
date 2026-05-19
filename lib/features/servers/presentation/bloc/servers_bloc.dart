import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/vpn_server.dart';
import '../../domain/usecases/auto_select_server.dart';
import '../../domain/usecases/get_servers.dart';
import 'servers_event.dart';
import 'servers_state.dart';

class ServersBloc extends Bloc<ServersEvent, ServersState> {
  final GetServersUseCase getServersUseCase;
  final AutoSelectServerUseCase autoSelectServerUseCase;
  List<VpnServer> _cachedServers = [];

  List<VpnServer> get cachedServers => _cachedServers;

  ServersBloc({
    required this.getServersUseCase,
    required this.autoSelectServerUseCase,
  }) : super(ServersInitial()) {
    on<LoadServersRequested>(_onLoadServersRequested);
    on<AutoSelectServerRequested>(_onAutoSelectServerRequested);
  }

  Future<void> _onLoadServersRequested(LoadServersRequested event, Emitter<ServersState> emit) async {
    emit(ServersLoading());
    final result = await getServersUseCase(NoParams());
    result.fold(
      (failure) => emit(ServersError(failure.message)),
      (servers) {
        _cachedServers = List<VpnServer>.from(servers);
        emit(ServersLoaded(servers));
      },
    );
  }

  Future<void> _onAutoSelectServerRequested(AutoSelectServerRequested event, Emitter<ServersState> emit) async {
    emit(ServersLoading());
    
    // Fetch and populate the cache on startup if it's empty
    if (_cachedServers.isEmpty) {
      final result = await getServersUseCase(NoParams());
      result.fold(
        (failure) {
          // Do not fail immediately, let it attempt normal auto-selection
        },
        (servers) {
          _cachedServers = List<VpnServer>.from(servers);
        },
      );
    }

    if (_cachedServers.isNotEmpty) {
      // Auto-select fastest responsive server from the cache
      final List<VpnServer> sorted = List<VpnServer>.from(_cachedServers);
      sorted.sort((a, b) => a.pingMs.compareTo(b.pingMs));
      emit(AutoSelectedServerLoaded(sorted.first));
    } else {
      // Direct fallback if no cache or connection offline
      final result = await autoSelectServerUseCase(NoParams());
      result.fold(
        (failure) => emit(ServersError(failure.message)),
        (server) => emit(AutoSelectedServerLoaded(server)),
      );
    }
  }
}
