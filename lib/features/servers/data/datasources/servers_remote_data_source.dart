import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../domain/entities/vpn_server.dart';
import '../../../../core/error/exceptions.dart';

abstract class ServersRemoteDataSource {
  Future<List<VpnServer>> getFreeServers();
}

class ServersRemoteDataSourceImpl implements ServersRemoteDataSource {
  static const List<String> _apiUrls = [
    'https://www.vpngate.net/api/iphone/',
    'http://mirror1.vpngate.net:80/api/iphone/',
    'http://mirror2.vpngate.net:80/api/iphone/',
  ];

  @override
  Future<List<VpnServer>> getFreeServers() async {
    print('VPN_LOG: Starting free servers retrieval process...');
    try {
      http.Response? response;
      for (final url in _apiUrls) {
        try {
          print('VPN_LOG: Attempting to fetch server list from mirror: $url');
          response = await http.get(Uri.parse(url)).timeout(
            const Duration(seconds: 8),
          );
          if (response.statusCode == 200) {
            print('VPN_LOG: Successfully fetched server list from mirror: $url');
            break;
          } else {
            print('VPN_LOG_ERROR: Mirror $url returned status code: ${response.statusCode}');
          }
        } catch (e) {
          print('VPN_LOG_ERROR: Failed to connect to mirror $url: $e');
          continue;
        }
      }

      if (response == null || response.statusCode != 200) {
        print('VPN_LOG_ERROR: All mirror endpoints failed to return a valid directory.');
        throw ServerException('Failed to load server directory from all mirrors');
      }

      final lines = response.body.split('\n');
      final List<VpnServer> candidateList = [];
      final List<VpnServer> overloadedFallbackList = [];

      print('VPN_LOG: Parsing CSV data from API response...');
      for (var line in lines) {
        line = line.trim();
        if (line.isEmpty || line.startsWith('*') || line.startsWith('#')) {
          continue;
        }

        final parts = line.split(',');
        if (parts.length >= 15) {
          final hostName = parts[0].trim();
          final ipAddress = parts[1].trim();
          final pingStr = parts[3].trim();
          final countryName = parts[5].trim();
          final countryShort = parts[6].trim().toUpperCase();
          final numSessionsStr = parts[7].trim();
          final configBase64 = parts[14].trim();

          final int apiReportedPing = int.tryParse(pingStr) ?? 999;
          final int numSessions = int.tryParse(numSessionsStr) ?? 0;

          if (ipAddress.isEmpty || configBase64.isEmpty) {
            continue;
          }

          String? decodedConfig;
          try {
            decodedConfig = utf8.decode(base64.decode(configBase64));
          } catch (_) {
            continue;
          }

          final String flagEmoji = _countryCodeToEmoji(countryShort);

          final server = VpnServer(
            id: hostName,
            countryName: countryName,
            flagUrl: flagEmoji,
            ipAddress: ipAddress,
            pingMs: apiReportedPing,
            ovpnConfig: decodedConfig,
          );

          if (numSessions > 80) {
            overloadedFallbackList.add(server);
          } else {
            candidateList.add(server);
          }
        }
      }

      print('VPN_LOG: Parsed ${candidateList.length} stable servers (<=80 sessions) and ${overloadedFallbackList.length} overloaded servers.');

      if (candidateList.length < 8) {
        print('VPN_LOG: Stable candidates count (${candidateList.length}) is low. Mixing back overloaded servers...');
        candidateList.addAll(overloadedFallbackList);
      }

      // Sort initially by reported ping and take top 15 candidates to verify locally
      candidateList.sort((a, b) => a.pingMs.compareTo(b.pingMs));
      final topCandidates = candidateList.take(15).toList();
      print('VPN_LOG: Verification phase -> Testing local connection speed for top ${topCandidates.length} servers in parallel...');

      // Perform local TCP connection latency checks in parallel
      final List<VpnServer> pingedServers = await Future.wait(
        topCandidates.map((server) async {
          final int? configPort = _extractPortFromConfig(server.ovpnConfig ?? '');
          final int verifiedPing = await _measureLocalPing(server.ipAddress, configPort);
          return VpnServer(
            id: server.id,
            countryName: server.countryName,
            flagUrl: server.flagUrl,
            ipAddress: server.ipAddress,
            pingMs: verifiedPing,
            ovpnConfig: server.ovpnConfig,
          );
        }),
      );

      // Sort by the newly verified local latency (fastest first)
      pingedServers.sort((a, b) => a.pingMs.compareTo(b.pingMs));

      print('VPN_LOG: Top 5 fastest verified servers:');
      for (int i = 0; i < (pingedServers.length > 5 ? 5 : pingedServers.length); i++) {
        final s = pingedServers[i];
        print('VPN_LOG:   [$i] Country: ${s.countryName} | IP: ${s.ipAddress} | Verified Latency: ${s.pingMs}ms');
      }

      // Fallback if list is empty
      if (pingedServers.isEmpty) {
        print('VPN_LOG_ERROR: No responsive servers could be verified.');
        throw ServerException('No active VPN servers available at this time. Please try again later.');
      }

      return pingedServers;
    } catch (e) {
      print('VPN_LOG_ERROR: Server retrieval failed: $e');
      throw ServerException('Failed to load server directory: $e');
    }
  }

  int? _extractPortFromConfig(String config) {
    final regExp = RegExp(r'^\s*remote\s+\S+\s+(\d+)', multiLine: true);
    final match = regExp.firstMatch(config);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '');
    }
    return null;
  }

  Future<int> _measureLocalPing(String ipAddress, int? port) async {
    final targetPort = port ?? 443;
    final stopwatch = Stopwatch()..start();
    try {
      print('VPN_LOG: Connecting to $ipAddress:$targetPort...');
      final socket = await Socket.connect(
        ipAddress,
        targetPort,
        timeout: const Duration(milliseconds: 2000), // Increased to 2.0s for international latency
      );
      socket.destroy();
      stopwatch.stop();
      print('VPN_LOG: Connection to $ipAddress:$targetPort successful | Time: ${stopwatch.elapsedMilliseconds}ms');
      return stopwatch.elapsedMilliseconds;
    } catch (e) {
      if (targetPort != 1194) {
        try {
          print('VPN_LOG: Connection to $ipAddress:$targetPort failed ($e). Trying fallback port 1194...');
          final socket = await Socket.connect(
            ipAddress,
            1194,
            timeout: const Duration(milliseconds: 1500),
          );
          socket.destroy();
          stopwatch.stop();
          print('VPN_LOG: Connection to $ipAddress:1194 successful | Time: ${stopwatch.elapsedMilliseconds}ms');
          return stopwatch.elapsedMilliseconds;
        } catch (err) {
          print('VPN_LOG_ERROR: All connection tests failed for IP $ipAddress ($err). Rating ping as 999ms.');
          return 999;
        }
      } else {
        print('VPN_LOG_ERROR: Connection test failed for IP $ipAddress:$targetPort ($e). Rating ping as 999ms.');
        return 999;
      }
    }
  }

  String _countryCodeToEmoji(String countryCode) {
    if (countryCode.length != 2) return '🌐';
    try {
      int firstChar = countryCode.codeUnitAt(0) - 65 + 0x1F1E6;
      int secondChar = countryCode.codeUnitAt(1) - 65 + 0x1F1E6;
      return String.fromCharCode(firstChar) + String.fromCharCode(secondChar);
    } catch (_) {
      return '🌐';
    }
  }
}
