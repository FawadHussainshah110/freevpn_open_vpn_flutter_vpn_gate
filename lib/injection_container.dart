import 'package:get_it/get_it.dart';

import 'core/localization/localization_cubit.dart';
import 'core/theme/theme_cubit.dart';
import 'features/servers/data/datasources/servers_remote_data_source.dart';
import 'features/servers/data/repositories/servers_repository_impl.dart';
import 'features/servers/domain/repositories/servers_repository.dart';
import 'features/servers/domain/usecases/auto_select_server.dart';
import 'features/servers/domain/usecases/get_servers.dart';
import 'features/servers/presentation/bloc/servers_bloc.dart';
import 'features/vpn/data/datasources/vpn_local_data_source.dart';
import 'features/vpn/data/datasources/vpn_remote_data_source.dart';
import 'features/vpn/data/repositories/vpn_repository_impl.dart';
import 'features/vpn/domain/repositories/vpn_repository.dart';
import 'features/vpn/domain/usecases/connect_vpn.dart';
import 'features/vpn/domain/usecases/disconnect_vpn.dart';
import 'features/vpn/presentation/bloc/vpn_bloc.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Core
  sl.registerFactory(() => ThemeCubit());
  sl.registerFactory(() => LocalizationCubit());

  // Features - VPN
  // Bloc
  sl.registerFactory(
    () => VpnBloc(
      connectVpnUseCase: sl(),
      disconnectVpnUseCase: sl(),
      repository: sl(),
    ),
  );

  // UseCases
  sl.registerLazySingleton(() => ConnectVpnUseCase(sl()));
  sl.registerLazySingleton(() => DisconnectVpnUseCase(sl()));

  // Repository
  sl.registerLazySingleton<VpnRepository>(
    () => VpnRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );

  // Data sources
  sl.registerLazySingleton<VpnRemoteDataSource>(() => VpnRemoteDataSourceImpl());
  sl.registerLazySingleton<VpnLocalDataSource>(() => VpnLocalDataSourceImpl());

  // Features - Servers
  // Bloc
  sl.registerFactory(
    () => ServersBloc(
      getServersUseCase: sl(),
      autoSelectServerUseCase: sl(),
    ),
  );

  // UseCases
  sl.registerLazySingleton(() => GetServersUseCase(sl()));
  sl.registerLazySingleton(() => AutoSelectServerUseCase(sl()));

  // Repository
  sl.registerLazySingleton<ServersRepository>(
    () => ServersRepositoryImpl(remoteDataSource: sl()),
  );

  // Data sources
  sl.registerLazySingleton<ServersRemoteDataSource>(() => ServersRemoteDataSourceImpl());
}
