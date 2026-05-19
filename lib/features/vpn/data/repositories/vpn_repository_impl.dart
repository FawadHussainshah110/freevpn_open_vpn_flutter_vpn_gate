import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../servers/domain/entities/vpn_server.dart';
import '../../domain/entities/vpn_report.dart';
import '../../domain/entities/vpn_status.dart';
import '../../domain/repositories/vpn_repository.dart';
import '../datasources/vpn_local_data_source.dart';
import '../datasources/vpn_remote_data_source.dart';

class VpnRepositoryImpl implements VpnRepository {
  final VpnRemoteDataSource remoteDataSource;
  final VpnLocalDataSource localDataSource;

  VpnRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Stream<VpnStatus> get vpnStatusStream => remoteDataSource.statusStream;

  @override
  Stream<Map<String, String>> get throughputStream => remoteDataSource.throughputStream;


  @override
  Future<Either<Failure, void>> connect(VpnServer server) async {
    try {
      await remoteDataSource.connect(server);
      await localDataSource.cacheLastConnectedServer(server);
      return const Right(null);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, VpnReport>> disconnect() async {
    try {
      final report = await remoteDataSource.disconnect();
      return Right(report);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> requestPermission() async {
    try {
      final isGranted = await remoteDataSource.requestPermission();
      return Right(isGranted);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
