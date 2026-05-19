import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../servers/domain/entities/vpn_server.dart';
import '../repositories/vpn_repository.dart';

class ConnectVpnUseCase implements UseCase<void, VpnServer> {
  final VpnRepository repository;

  ConnectVpnUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(VpnServer server) async {
    return await repository.connect(server);
  }
}
