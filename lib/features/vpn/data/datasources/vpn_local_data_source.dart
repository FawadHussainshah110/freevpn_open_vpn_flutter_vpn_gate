import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/error/exceptions.dart';
import '../../../servers/domain/entities/vpn_server.dart';

abstract class VpnLocalDataSource {
  Future<void> cacheLastConnectedServer(VpnServer server);
  Future<VpnServer> getLastConnectedServer();
}

class VpnLocalDataSourceImpl implements VpnLocalDataSource {
  static const String _cacheKey = 'CACHED_LAST_CONNECTED_SERVER';

  @override
  Future<void> cacheLastConnectedServer(VpnServer server) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String serverJson = json.encode({
        'id': server.id,
        'countryName': server.countryName,
        'flagUrl': server.flagUrl,
        'ipAddress': server.ipAddress,
        'pingMs': server.pingMs,
        'ovpnConfig': server.ovpnConfig,
      });
      await prefs.setString(_cacheKey, serverJson);
    } catch (_) {
      throw CacheException('Failed to write server preference cache');
    }
  }

  @override
  Future<VpnServer> getLastConnectedServer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? serverJsonString = prefs.getString(_cacheKey);
      
      if (serverJsonString != null) {
        final Map<String, dynamic> data = json.decode(serverJsonString) as Map<String, dynamic>;
        return VpnServer(
          id: data['id'] as String? ?? '',
          countryName: data['countryName'] as String? ?? '',
          flagUrl: data['flagUrl'] as String? ?? '',
          ipAddress: data['ipAddress'] as String? ?? '',
          pingMs: data['pingMs'] as int? ?? 0,
          ovpnConfig: data['ovpnConfig'] as String?,
        );
      } else {
        throw CacheException('No cached server found');
      }
    } catch (_) {
      throw CacheException('Failed to read server preference cache');
    }
  }
}
