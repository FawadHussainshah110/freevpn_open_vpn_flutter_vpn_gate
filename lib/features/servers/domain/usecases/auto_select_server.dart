import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/vpn_server.dart';
import '../repositories/servers_repository.dart';

class AutoSelectServerUseCase implements UseCase<VpnServer, NoParams> {
  final ServersRepository repository;

  AutoSelectServerUseCase(this.repository);

  @override
  Future<Either<Failure, VpnServer>> call(NoParams params) async {
    final result = await repository.getFreeServers();
    return result.fold(
      (failure) => Left(failure),
      (servers) {
        if (servers.isEmpty) {
          return const Left(ServerFailure('No servers available'));
        }
        // Auto-select based on lowest ping by creating a mutable copy of the list
        final List<VpnServer> mutableServers = List<VpnServer>.from(servers);
        mutableServers.sort((a, b) => a.pingMs.compareTo(b.pingMs));
        return Right(mutableServers.first);
      },
    );
  }
}
