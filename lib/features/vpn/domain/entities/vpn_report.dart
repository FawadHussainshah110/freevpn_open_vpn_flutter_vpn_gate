import 'package:equatable/equatable.dart';

class VpnReport extends Equatable {
  final Duration connectedDuration;
  final double dataDownloadedMB;
  final double dataUploadedMB;
  final int averagePingMs;

  const VpnReport({
    required this.connectedDuration,
    required this.dataDownloadedMB,
    required this.dataUploadedMB,
    required this.averagePingMs,
  });

  @override
  List<Object> get props => [
        connectedDuration,
        dataDownloadedMB,
        dataUploadedMB,
        averagePingMs,
      ];
}
