import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/vpn_server.dart';
import '../../domain/repositories/servers_repository.dart';
import '../datasources/servers_remote_data_source.dart';

class ServersRepositoryImpl implements ServersRepository {
  final ServersRemoteDataSource remoteDataSource;

  ServersRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<VpnServer>>> getFreeServers() async {
    try {
      final servers = await remoteDataSource.getFreeServers();
      return Right(servers);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
