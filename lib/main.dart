import 'dart:io' show Platform;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_signal_strength/flutter_signal_strength.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

void main() {
  runApp(const MyApp());
}

/// --------------------
/// OOP - Abstraction
/// --------------------
abstract class NetworkService {
  Future<NetworkSnapshot> getSnapshot();
  String get serviceName;
}

/// --------------------
/// OOP - Encapsulation
/// --------------------
class SignalInfo {
  final int _level;
  final int _dbm;

  SignalInfo(this._level, this._dbm);

  int get level => _level;
  int get dbm => _dbm;

  String get qualityText {
    switch (_level) {
      case 4:
        return 'Çok iyi';
      case 3:
        return 'İyi';
      case 2:
        return 'Orta';
      case 1:
        return 'Zayıf';
      case 0:
        return 'Yok / çok zayıf';
      default:
        return 'Bilinmiyor';
    }
  }
}

class PositionInfo {
  final double latitude;
  final double longitude;

  const PositionInfo({required this.latitude, required this.longitude});
}

class NetworkSnapshot {
  final String operatorName;
  final String networkGeneration;
  final String connectionType;
  final SignalInfo signalInfo;
  final PositionInfo positionInfo;
  final DateTime timestamp;

  const NetworkSnapshot({
    required this.operatorName,
    required this.networkGeneration,
    required this.connectionType,
    required this.signalInfo,
    required this.positionInfo,
    required this.timestamp,
  });
}

/// --------------------
/// Permission Service
/// --------------------
class AppPermissionService {
  Future<void> requestPermissions() async {
    await Permission.location.request();
    await Permission.phone.request();
  }
}

/// --------------------
/// Repositories
/// --------------------
class LocationRepository {
  Future<PositionInfo> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Konum servisi kapalı.');
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Konum izni verilmedi.');
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    return PositionInfo(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }
}

class ConnectivityRepository {
  final Connectivity _connectivity = Connectivity();

  Future<String> getConnectionType() async {
    final List<ConnectivityResult> results = await _connectivity
        .checkConnectivity();

    if (results.contains(ConnectivityResult.wifi)) {
      return 'Wi-Fi';
    }
    if (results.contains(ConnectivityResult.mobile)) {
      return 'Mobil Veri';
    }
    if (results.contains(ConnectivityResult.ethernet)) {
      return 'Ethernet';
    }
    if (results.contains(ConnectivityResult.vpn)) {
      return 'VPN';
    }
    if (results.contains(ConnectivityResult.bluetooth)) {
      return 'Bluetooth';
    }
    if (results.contains(ConnectivityResult.satellite)) {
      return 'Uydu';
    }
    if (results.contains(ConnectivityResult.other)) {
      return 'Diğer';
    }
    return 'Bağlantı yok';
  }
}

class CarrierRepository {
  Future<Map<String, String>> getCarrierDetails() async {
    return {
      'operatorName': kIsWeb ? 'Web’de desteklenmiyor' : 'Android’de okunamadı',
      'networkGeneration': kIsWeb
          ? 'Web’de desteklenmiyor'
          : 'Android’de okunamadı',
    };
  }
}

class SignalRepository {
  final FlutterSignalStrength _signalStrength = FlutterSignalStrength();

  Future<SignalInfo> getSignalInfo() async {
    if (!Platform.isAndroid) {
      return SignalInfo(-1, -999);
    }

    try {
      final int level = await _signalStrength.getCellularSignalStrength();
      final int dbm = await _signalStrength.getCellularSignalStrengthDbm();
      return SignalInfo(level, dbm);
    } on PlatformException {
      return SignalInfo(-1, -999);
    } catch (_) {
      return SignalInfo(-1, -999);
    }
  }
}

/// --------------------
/// OOP - Inheritance
/// --------------------
class MobileNetworkService extends NetworkService {
  final AppPermissionService permissionService;
  final LocationRepository locationRepository;
  final ConnectivityRepository connectivityRepository;
  final CarrierRepository carrierRepository;
  final SignalRepository signalRepository;

  MobileNetworkService({
    required this.permissionService,
    required this.locationRepository,
    required this.connectivityRepository,
    required this.carrierRepository,
    required this.signalRepository,
  });

  @override
  String get serviceName => 'Mobil Ağ İzleme Servisi';

  @override
  Future<NetworkSnapshot> getSnapshot() async {
    await permissionService.requestPermissions();

    final position = await locationRepository.getCurrentLocation();
    final connectionType = await connectivityRepository.getConnectionType();
    final carrier = await carrierRepository.getCarrierDetails();
    final signal = await signalRepository.getSignalInfo();

    return NetworkSnapshot(
      operatorName: carrier['operatorName'] ?? 'Bilinmiyor',
      networkGeneration: carrier['networkGeneration'] ?? 'Bilinmiyor',
      connectionType: connectionType,
      signalInfo: signal,
      positionInfo: position,
      timestamp: DateTime.now(),
    );
  }
}

/// --------------------
/// OOP - Polymorphism
/// --------------------
class NetworkController {
  final NetworkService service;

  NetworkController(this.service);

  Future<NetworkSnapshot> loadData() async {
    return service.getSnapshot();
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '5G Mobil Programlama Ödevi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final NetworkController _controller;

  NetworkSnapshot? _snapshot;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    final service = MobileNetworkService(
      permissionService: AppPermissionService(),
      locationRepository: LocationRepository(),
      connectivityRepository: ConnectivityRepository(),
      carrierRepository: CarrierRepository(),
      signalRepository: SignalRepository(),
    );

    _controller = NetworkController(service);
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _controller.loadData();
      if (!mounted) return;
      setState(() {
        _snapshot = data;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  String _formatSignal(SignalInfo info) {
    if (info.level < 0) {
      return 'Bu cihaz/platform için okunamadı';
    }
    return '${info.qualityText} (Seviye: ${info.level}, ${info.dbm} dBm)';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('5G Haberleşme Takip Uygulaması'),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Hata: $_error',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ),
            if (!_loading && _snapshot != null) ...[
              InfoCard(
                icon: Icons.sim_card,
                title: 'Operatör',
                value: _snapshot!.operatorName,
              ),
              InfoCard(
                icon: Icons.network_check,
                title: 'Bağlantı Türü',
                value: _snapshot!.connectionType,
              ),
              InfoCard(
                icon: Icons.cell_tower,
                title: 'Ağ Nesli / Bağlantı Noktası',
                value: _snapshot!.networkGeneration,
              ),
              InfoCard(
                icon: Icons.signal_cellular_alt,
                title: 'Sinyal Kalitesi',
                value: _formatSignal(_snapshot!.signalInfo),
              ),
              InfoCard(
                icon: Icons.location_on,
                title: 'Lokasyon',
                value:
                    'Enlem: ${_snapshot!.positionInfo.latitude}\n'
                    'Boylam: ${_snapshot!.positionInfo.longitude}',
              ),
              InfoCard(
                icon: Icons.access_time,
                title: 'Son Güncelleme',
                value: _snapshot!.timestamp.toString(),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _fetchData,
                icon: const Icon(Icons.refresh),
                label: const Text('Verileri Yenile'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const InfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, size: 30),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}
