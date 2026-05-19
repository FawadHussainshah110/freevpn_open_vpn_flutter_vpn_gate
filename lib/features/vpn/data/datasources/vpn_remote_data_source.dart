import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';

import 'package:openvpn_flutter/openvpn_flutter.dart' hide VpnStatus;
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/vpn_report.dart';
import '../../domain/entities/vpn_status.dart';
import '../../../servers/domain/entities/vpn_server.dart';

abstract class VpnRemoteDataSource {
  Stream<VpnStatus> get statusStream;
  Stream<Map<String, String>> get throughputStream;
  Future<void> connect(VpnServer server);
  Future<VpnReport> disconnect();
  Future<bool> requestPermission();
}

class VpnRemoteDataSourceImpl implements VpnRemoteDataSource {
  late OpenVPN _engine;
  final StreamController<VpnStatus> _statusController = StreamController<VpnStatus>.broadcast();
  final StreamController<Map<String, String>> _throughputController = StreamController<Map<String, String>>.broadcast();
  final Completer<void> _initCompleter = Completer<void>();
  DateTime? _connectionStartTime;
  int _reconnectCount = 0;
  bool _isLoopError = false;
  Timer? _connectTimeoutTimer;

  VpnRemoteDataSourceImpl() {
    _initOpenEngine();
  }

  void _initOpenEngine() {
    print('VPN_LOG: Initializing OpenVPN callbacks...');
    // Instantiate OpenVPN providing connection change listeners in constructor
    _engine = OpenVPN(
      onVpnStatusChanged: (status) {
        if (status != null) {
          print('VPN_LOG: Status change -> byteIn: ${status.byteIn}, byteOut: ${status.byteOut}, duration: ${status.duration}');
          _throughputController.add({
            'byteIn': status.byteIn ?? '0.00 KB',
            'byteOut': status.byteOut ?? '0.00 KB',
            'duration': status.duration ?? '00:00:00',
          });
        }
      },
      onVpnStageChanged: (stage, rawStage) {
        print('VPN_LOG: Stage changed to -> ${stage.toString()} (raw: $rawStage)');
        
        if (rawStage == 'reconnect') {
          _reconnectCount++;
          print('VPN_LOG: Reconnection attempt #$_reconnectCount');
          if (_reconnectCount >= 3) {
            print('VPN_LOG_ERROR: Reconnection loop detected! Automatically disconnecting...');
            _isLoopError = true;
            disconnect();
            _statusController.add(VpnStatus.error);
            return;
          }
        }
        
        switch (stage) {
          case VPNStage.connected:
            _connectTimeoutTimer?.cancel();
            _reconnectCount = 0; // Reset count on successful connection
            _isLoopError = false;
            _statusController.add(VpnStatus.connected);
            break;
          case VPNStage.disconnected:
            _connectTimeoutTimer?.cancel();
            if (_isLoopError) {
              print('VPN_LOG: Ignoring native disconnected stage because of active loop error.');
            } else {
              _statusController.add(VpnStatus.disconnected);
            }
            break;
          case VPNStage.connecting:
            _statusController.add(VpnStatus.connecting);
            break;
          case VPNStage.error:
            _connectTimeoutTimer?.cancel();
            print('VPN_LOG_ERROR: Native OpenVPN engine encountered error stage: $rawStage');
            _statusController.add(VpnStatus.error);
            break;
          default:
            _statusController.add(VpnStatus.connecting);
            break;
        }
      },
    );

    _initializeEngine();
  }

  Future<void> _initializeEngine() async {
    try {
      print('VPN_LOG: Starting engine initialize call...');
      await _engine.initialize(
        groupIdentifier: "group.com.example.freeVpn",
        providerBundleIdentifier: "com.example.freeVpn.VPNExtension",
        localizedDescription: "Free VPN",
      );
      print('VPN_LOG: Engine initialize call successfully completed.');
      _statusController.add(VpnStatus.initial);
      _initCompleter.complete();
    } catch (e) {
      print('VPN_LOG_ERROR: Engine initialize failed: $e');
      _statusController.add(VpnStatus.error);
      _initCompleter.completeError(e);
    }
  }

  @override
  Stream<VpnStatus> get statusStream => _statusController.stream;

  @override
  Stream<Map<String, String>> get throughputStream => _throughputController.stream;

  @override
  Future<void> connect(VpnServer server) async {
    print('VPN_LOG: Connect button clicked. Server: ${server.countryName} (IP: ${server.ipAddress})');
    _reconnectCount = 0; // Reset counter on every fresh user connect action
    _isLoopError = false; // Reset loop error flag on fresh user connect action
    
    try {
      // Ensure the engine is fully initialized before attempting connection
      print('VPN_LOG: Checking engine initialization status...');
      await _initCompleter.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          print('VPN_LOG_ERROR: OpenVPN engine initialization future timed out!');
          throw TimeoutException('OpenVPN engine initialization timed out.');
        },
      );
      print('VPN_LOG: Engine is fully initialized.');

      if (server.ovpnConfig == null || server.ovpnConfig!.isEmpty) {
        print('VPN_LOG_ERROR: OpenVPN config profile is null or empty!');
        throw ServerException('OpenVPN profile is missing or corrupt.');
      }

      // Ensure auth-user-pass is uncommented and active in the configuration profile
      String ovpnConfig = server.ovpnConfig!;
      if (ovpnConfig.contains('#auth-user-pass')) {
        ovpnConfig = ovpnConfig.replaceAll('#auth-user-pass', 'auth-user-pass');
      } else if (ovpnConfig.contains(';auth-user-pass')) {
        ovpnConfig = ovpnConfig.replaceAll(';auth-user-pass', 'auth-user-pass');
      } else if (!ovpnConfig.contains('auth-user-pass')) {
        ovpnConfig = '$ovpnConfig\nauth-user-pass\n';
      }

      // Remove any existing data-ciphers lines to prevent duplication/conflict
      ovpnConfig = ovpnConfig.split('\n').where((line) {
        final trimmed = line.trim();
        return !trimmed.startsWith('data-ciphers');
      }).join('\n');

      // Append standard compatibility ciphers for OpenVPN 2.5+ / 2.6+
      ovpnConfig = '$ovpnConfig\ndata-ciphers AES-128-CBC:AES-256-CBC:AES-128-GCM:AES-256-GCM\ndata-ciphers-fallback AES-128-CBC\n';

      if (!ovpnConfig.contains('redirect-gateway def1')) {
        ovpnConfig = '$ovpnConfig\nredirect-gateway def1\n';
      }
      
      if (!ovpnConfig.contains('dhcp-option DNS 1.1.1.1')) {
        ovpnConfig = '$ovpnConfig\ndhcp-option DNS 1.1.1.1\ndhcp-option DNS 8.8.8.8\n';
      }

      print('VPN_LOG: --------------------------------------------------');
      print('VPN_LOG: Final OpenVPN Profile Config (First 200 chars):');
      print('VPN_LOG: ${ovpnConfig.substring(0, ovpnConfig.length > 200 ? 200 : ovpnConfig.length)}...');
      print('VPN_LOG: Contains redirect-gateway: ${ovpnConfig.contains('redirect-gateway')}');
      print('VPN_LOG: Contains dhcp-option DNS: ${ovpnConfig.contains('dhcp-option DNS')}');
      print('VPN_LOG: --------------------------------------------------');

      print('VPN_LOG: Transitioning state to Connecting...');
      _statusController.add(VpnStatus.connecting);

      // On Android, explicitly request VPN permissions first before establishing the connection
      if (Platform.isAndroid) {
        print('VPN_LOG: Requesting Android system VPN permission...');
        final bool isGranted = await _engine.requestPermissionAndroid();
        print('VPN_LOG: Android system VPN permission result: $isGranted');
        if (!isGranted) {
          print('VPN_LOG_ERROR: Android system VPN permission denied by user!');
          _statusController.add(VpnStatus.disconnected);
          throw ServerException('VPN permission was denied by the user.');
        }
      }

      print('VPN_LOG: Triggering engine.connect()...');
      _connectTimeoutTimer?.cancel();
      _connectTimeoutTimer = Timer(const Duration(seconds: 25), () async {
        print('VPN_LOG_ERROR: Connection handshake timed out after 25 seconds!');
        await disconnect();
        _statusController.add(VpnStatus.error);
      });

      await _engine.connect(
        ovpnConfig,
        server.countryName,
        username: 'vpn',
        password: 'vpn',
        bypassPackages: [],
        certIsRequired: false,
      );
      _connectionStartTime = DateTime.now();
      print('VPN_LOG: engine.connect() invoked successfully.');
    } on ServerException catch (e) {
      print('VPN_LOG_ERROR: ServerException caught: ${e.message}');
      _statusController.add(VpnStatus.error);
      rethrow;
    } on PlatformException catch (e) {
      print('VPN_LOG_ERROR: PlatformException caught: ${e.message} (code: ${e.code}, details: ${e.details})');
      _statusController.add(VpnStatus.error);
      throw ServerException(e.message ?? 'Failed to connect via platform channel');
    } catch (e) {
      print('VPN_LOG_ERROR: Unexpected exception caught: $e');
      _statusController.add(VpnStatus.error);
      throw ServerException('An unexpected error occurred during connection: $e');
    }
  }

  @override
  Future<VpnReport> disconnect() async {
    _connectTimeoutTimer?.cancel();
    try {
      final Duration duration = _connectionStartTime != null
          ? DateTime.now().difference(_connectionStartTime!)
          : const Duration(seconds: 0);

      _isLoopError = false; // Reset loop error flag on explicit disconnect
      _engine.disconnect();
      _connectionStartTime = null;

      _statusController.add(VpnStatus.disconnected);

      return VpnReport(
        connectedDuration: duration,
        dataDownloadedMB: 0.0,
        dataUploadedMB: 0.0,
        averagePingMs: 0,
      );
    } on PlatformException catch (e) {
      throw ServerException(e.message ?? 'Failed to disconnect via platform channel');
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      print('VPN_LOG: Pre-requesting Android system VPN permission...');
      final bool isGranted = await _engine.requestPermissionAndroid();
      print('VPN_LOG: Android system VPN permission pre-request result: $isGranted');
      return isGranted;
    }
    return true;
  }
}
