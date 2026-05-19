import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/vpn_server.dart';

abstract class ServersRepository {
  Future<Either<Failure, List<VpnServer>>> getFreeServers();
}
