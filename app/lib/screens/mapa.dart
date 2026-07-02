import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  final MapController _mapController = MapController();
  DateTime _fechaSeleccionada = DateTime.now();
  LatLng? _posicionActual;
  List<LatLng> _trayectoria = [];
  bool _cargando = false;
  bool _tieneGps = false;
  String? _error;
  Timer? _timer;

  // Centro por defecto (Elche, donde está el proyecto)
  static const _centroDefault = LatLng(38.2655, -0.6985);

  @override
  void initState() {
    super.initState();
    _cargar();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_esHoy()) _cargarUbicacionActual();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool _esHoy() {
    final hoy = DateTime.now();
    return _fechaSeleccionada.year == hoy.year &&
        _fechaSeleccionada.month == hoy.month &&
        _fechaSeleccionada.day == hoy.day;
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    await Future.wait([
      _cargarUbicacionActual(),
      _cargarTrayectoria(),
    ]);
    setState(() => _cargando = false);
  }

  Future<void> _cargarUbicacionActual() async {
    try {
      final data = await ApiService.getUbicacionActual();
      if (!mounted) return;
      if (data['fix'] == true) {
        final pos = LatLng(
            (data['lat'] as num).toDouble(),
            (data['lon'] as num).toDouble());
        setState(() {
          _posicionActual = pos;
          _tieneGps = true;
        });
      } else {
        setState(() => _tieneGps = false);
      }
    } catch (_) {}
  }

  Future<void> _cargarTrayectoria() async {
    try {
      final fecha = DateFormat('yyyy-MM-dd').format(_fechaSeleccionada);
      final puntos = await ApiService.getTrayectoria(fecha: fecha);
      if (!mounted) return;
      setState(() {
        _trayectoria = puntos
            .map((p) => LatLng(
                (p['lat'] as num).toDouble(),
                (p['lon'] as num).toDouble()))
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  void _centrarEnPerro() {
    final target = _posicionActual ?? _centroDefault;
    _mapController.move(target, 16);
  }

  Future<void> _seleccionarFecha() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      locale: const Locale('es'),
    );
    if (fecha != null) {
      setState(() {
        _fechaSeleccionada = fecha;
        _trayectoria = [];
      });
      _cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final centro = _posicionActual ?? _centroDefault;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: centro,
            initialZoom: 15,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.tfg.arnes_app',
            ),
            if (_trayectoria.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _trayectoria,
                    strokeWidth: 4,
                    color: const Color(0xFF4CAF50),
                  ),
                ],
              ),
            if (_posicionActual != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _posicionActual!,
                    width: 48,
                    height: 48,
                    child: const _MarkerPerro(),
                  ),
                ],
              ),
          ],
        ),

        // Selector de fecha arriba
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Material(
            elevation: 2,
            child: InkWell(
              onTap: _seleccionarFecha,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calendar_today, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('EEEE, d MMMM', 'es')
                          .format(_fechaSeleccionada),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_drop_down, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Estado GPS abajo
        Positioned(
          bottom: 16,
          left: 16,
          right: 72,
          child: _GpsEstadoBadge(tieneGps: _tieneGps, cargando: _cargando),
        ),

        // Botón centrar
        Positioned(
          bottom: 16,
          right: 16,
          child: FloatingActionButton.small(
            onPressed: _centrarEnPerro,
            tooltip: 'Centrar en el perro',
            child: const Icon(Icons.my_location),
          ),
        ),

        if (_error != null)
          Positioned(
            top: 60,
            left: 16,
            right: 16,
            child: Material(
              color: Colors.red.shade100,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(_error!,
                    style: const TextStyle(color: Colors.red, fontSize: 12)),
              ),
            ),
          ),
      ],
    );
  }
}

class _MarkerPerro extends StatelessWidget {
  const _MarkerPerro();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
      ),
      child: const Icon(Icons.pets, color: Colors.white, size: 24),
    );
  }
}

class _GpsEstadoBadge extends StatelessWidget {
  final bool tieneGps;
  final bool cargando;
  const _GpsEstadoBadge({required this.tieneGps, required this.cargando});

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return const SizedBox.shrink();
    }
    return Material(
      borderRadius: BorderRadius.circular(20),
      color:
          tieneGps ? Colors.green.shade700 : Colors.grey.shade700,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tieneGps ? Icons.gps_fixed : Icons.gps_off,
                color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(
              tieneGps ? 'GPS activo' : 'Sin señal GPS',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
