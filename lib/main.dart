import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  runApp(const LocationApp());
}

class LocationApp extends StatelessWidget {
  const LocationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Onde Estou Agora',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const LocationHomePage(),
    );
  }
}

class LocationHomePage extends StatefulWidget {
  const LocationHomePage({super.key});

  @override
  State<LocationHomePage> createState() => _LocationHomePageState();
}

class _LocationHomePageState extends State<LocationHomePage>
    with WidgetsBindingObserver {
  StreamSubscription<Position>? _subscription;

  Position? _current;
  Position? _last;
  double _distance = 0;

  bool _tracking = false;
  bool _loading = false;

  String _status = "Clique para obter sua localização";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  Future<Position> _getPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception("⚠️ GPS desligado. Ligue nas configurações.");
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception("❌ Permissão negada.");
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception("🚫 Permissão bloqueada. Ative nas configurações.");
    }

    return await Geolocator.getCurrentPosition();
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _loading = true;
      _status = "Buscando localização...";
    });

    try {
      final pos = await _getPosition();

      setState(() {
        _current = pos;
        _status = "✅ Localização obtida!";
      });
    } catch (e) {
      setState(() {
        _status = e.toString();
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _startTracking() async {
    final first = await _getPosition();

    _subscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((pos) {
      if (_last != null) {
        final d = Geolocator.distanceBetween(
          _last!.latitude,
          _last!.longitude,
          pos.latitude,
          pos.longitude,
        );

        _distance += d;
      }

      setState(() {
        _current = pos;
        _last = pos;
      });
    });

    setState(() {
      _tracking = true;
      _distance = 0;
      _last = first;
      _status = "📍 Tracking ativo";
    });
  }

  void _stopTracking() {
    _subscription?.cancel();
    setState(() {
      _tracking = false;
      _status = "⏸ Tracking parado";
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _tracking) {
      _stopTracking();
    }
  }

  Widget _card({required Widget child}) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mapsUrl = _current != null
        ? "https://www.google.com/maps/search/?api=1&query=${_current!.latitude},${_current!.longitude}"
        : "";

    return Scaffold(
      appBar: AppBar(
        title: const Text("Onde Estou Agora 📍"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            _card(
              child: Row(
                children: [
                  Icon(
                    _tracking
                        ? Icons.location_on
                        : Icons.location_off,
                    color: _tracking ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_status)),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "📌 Posição atual",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  if (_current == null)
                    const Text("Nenhuma posição ainda.")
                  else ...[
                    Text("Latitude: ${_current!.latitude.toStringAsFixed(6)}"),
                    Text("Longitude: ${_current!.longitude.toStringAsFixed(6)}"),
                    Text("Precisão: ${_current!.accuracy.toStringAsFixed(1)} m"),
                    const SizedBox(height: 10),
                    SelectableText(mapsUrl),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "📏 Distância percorrida",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "${_distance.toStringAsFixed(2)} metros",
                    style: const TextStyle(fontSize: 20),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            FilledButton.icon(
              onPressed: _loading ? null : _getCurrentLocation,
              icon: const Icon(Icons.my_location),
              label: const Text("Obter localização"),
            ),

            const SizedBox(height: 10),

            FilledButton.tonalIcon(
              onPressed: _tracking ? _stopTracking : _startTracking,
              icon: Icon(_tracking ? Icons.stop : Icons.play_arrow),
              label: Text(_tracking ? "Parar tracking" : "Iniciar tracking"),
            ),
          ],
        ),
      ),
    );
  }
}
