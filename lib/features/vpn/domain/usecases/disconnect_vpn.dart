import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/vpn_report.dart';
import '../repositories/vpn_repository.dart';

class DisconnectVpnUseCase implements UseCase<VpnReport, NoParams> {
  final VpnRepository repository;

  DisconnectVpnUseCase(this.repository);

  @override
  Future<Either<Failure, VpnReport>> call(NoParams params) async {
    return await repository.disconnect();
  }
}
