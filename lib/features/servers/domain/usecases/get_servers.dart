import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/vpn_server.dart';
import '../repositories/servers_repository.dart';

class GetServersUseCase implements UseCase<List<VpnServer>, NoParams> {
  final ServersRepository repository;

  GetServersUseCase(this.repository);

  @override
  Future<Either<Failure, List<VpnServer>>> call(NoParams params) async {
    return await repository.getFreeServers();
  }
}
