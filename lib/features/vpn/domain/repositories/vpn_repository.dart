import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../servers/domain/entities/vpn_server.dart';
import '../entities/vpn_report.dart';
import '../entities/vpn_status.dart';

abstract class VpnRepository {
  Stream<VpnStatus> get vpnStatusStream;
  Stream<Map<String, String>> get throughputStream;
  
  Future<Either<Failure, void>> connect(VpnServer server);
  Future<Either<Failure, VpnReport>> disconnect();
  Future<Either<Failure, bool>> requestPermission();
}
