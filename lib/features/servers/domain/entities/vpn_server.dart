import 'package:equatable/equatable.dart';

class VpnServer extends Equatable {
  final String id;
  final String countryName;
  final String flagUrl; // Or emoji/asset path
  final String ipAddress;
  final int pingMs; // Latency
  final String? ovpnConfig; // Base64 or plain OpenVPN configuration content

  const VpnServer({
    required this.id,
    required this.countryName,
    required this.flagUrl,
    required this.ipAddress,
    required this.pingMs,
    this.ovpnConfig,
  });

  @override
  List<Object?> get props => [id, countryName, flagUrl, ipAddress, pingMs, ovpnConfig];
}
