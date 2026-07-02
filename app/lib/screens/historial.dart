import 'dart:async';
import 'package:flutter/material.dart';

import 'package:intl/intl.dart';
import '../services/api_service.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  DateTime _fechaSeleccionada = DateTime.now();
  List<dynamic> _historial = [];
  Map<String, dynamic>? _resumen;
  bool _cargando = false;
  String? _error;
  Timer? _timer;

  bool get _esHoy {
    final hoy = DateTime.now();
    return _fechaSeleccionada.year == hoy.year &&
        _fechaSeleccionada.month == hoy.month &&
        _fechaSeleccionada.day == hoy.day;
  }

  @override
  void initState() {
    super.initState();
    _cargar();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_esHoy) _cargar();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    final fecha = DateFormat('yyyy-MM-dd').format(_fechaSeleccionada);
    final inicio = '${fecha}T00:00:00Z';
    final fin = '${fecha}T23:59:59Z';
    try {
      final results = await Future.wait([
        ApiService.getHistorial(desde: inicio, hasta: fin),
        ApiService.getResumenDia(fecha: fecha),
      ]);
      if (!mounted) return;
      setState(() {
        _historial = results[0] as List<dynamic>;
        _resumen = results[1] as Map<String, dynamic>;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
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
      setState(() => _fechaSeleccionada = fecha);
      _cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SelectorFecha(
          fecha: _fechaSeleccionada,
          onTap: _seleccionarFecha,
        ),
        Expanded(
          child: _cargando
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                  : _historial.isEmpty
                      ? const Center(child: Text('Sin datos para este día.'))
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _ResumenBarras(resumen: _resumen),
                            const SizedBox(height: 16),
                            _TimelineActividad(historial: _historial),
                          ],
                        ),
        ),
      ],
    );
  }
}

// Widgets del historial

class _SelectorFecha extends StatelessWidget {
  final DateTime fecha;
  final VoidCallback onTap;
  const _SelectorFecha({required this.fecha, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.calendar_today, size: 18),
            const SizedBox(width: 8),
            Text(
              DateFormat('EEEE, d MMMM yyyy', 'es').format(fecha),
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}

class _ResumenBarras extends StatelessWidget {
  final Map<String, dynamic>? resumen;
  const _ResumenBarras({this.resumen});

  static const _estados = [
    ('descansando', 'Descansando', Color(0xFF5C6BC0), Icons.bedtime),
    ('caminando', 'Caminando', Color(0xFF66BB6A), Icons.directions_walk),
    ('corriendo', 'Corriendo', Color(0xFFEF5350), Icons.directions_run),
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tiempo por actividad',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ..._estados.map((e) {
              final mins = (resumen?[e.$1] as num?)?.toDouble() ?? 0.0;
              final h = mins ~/ 60;
              final m = (mins % 60).toInt();
              final texto = h > 0 ? '${h}h ${m}min' : '${m}min';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(e.$4, color: e.$3, size: 18),
                    const SizedBox(width: 8),
                    SizedBox(
                        width: 80,
                        child: Text(e.$2,
                            style: const TextStyle(fontSize: 13))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: mins > 0
                              ? (mins / 480).clamp(0.02, 1.0)
                              : 0,
                          color: e.$3,
                          backgroundColor: e.$3.withValues(alpha: 0.15),
                          minHeight: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 60,
                      child: Text(texto,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey),
                          textAlign: TextAlign.right),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _TimelineActividad extends StatelessWidget {
  final List<dynamic> historial;
  const _TimelineActividad({required this.historial});

  static const _colores = {
    'descansando': Color(0xFF5C6BC0),
    'caminando': Color(0xFF66BB6A),
    'corriendo': Color(0xFFEF5350),
    'desconocido': Color(0xFFBDBDBD),
  };

  static const _iconos = {
    'descansando': Icons.bedtime,
    'caminando': Icons.directions_walk,
    'corriendo': Icons.directions_run,
    'desconocido': Icons.help_outline,
  };

  // Agrupa las muestras consecutivas del mismo estado en bloques
  List<Map<String, dynamic>> _agrupar() {
    if (historial.isEmpty) return [];
    final bloques = <Map<String, dynamic>>[];
    String estadoActual = historial[0]['estado'] ?? 'desconocido';
    String inicio = historial[0]['timestamp'] ?? '';
    String fin = inicio;

    for (int i = 1; i < historial.length; i++) {
      final estado = historial[i]['estado'] ?? 'desconocido';
      fin = historial[i]['timestamp'] ?? fin;
      if (estado != estadoActual) {
        bloques.add({'estado': estadoActual, 'inicio': inicio, 'fin': fin});
        estadoActual = estado;
        inicio = fin;
      }
    }
    bloques.add({'estado': estadoActual, 'inicio': inicio, 'fin': fin});
    return bloques;
  }

  @override
  Widget build(BuildContext context) {
    final bloques = _agrupar();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Línea de tiempo',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...bloques.map((b) => _BloqueTimeline(bloque: b,
                color: _colores[b['estado']] ?? _colores['desconocido']!,
                icono: _iconos[b['estado']] ?? Icons.help_outline)),
          ],
        ),
      ),
    );
  }
}

class _BloqueTimeline extends StatelessWidget {
  final Map<String, dynamic> bloque;
  final Color color;
  final IconData icono;
  const _BloqueTimeline(
      {required this.bloque, required this.color, required this.icono});

  static const _nombres = {
    'descansando': 'Descansando',
    'caminando': 'Caminando',
    'corriendo': 'Corriendo',
    'desconocido': 'Desconocido',
  };

  String _hora(String? ts) {
    if (ts == null) return '--:--';
    try {
      final dt = DateTime.parse(ts).toLocal();
      return DateFormat('HH:mm').format(dt);
    } catch (_) {
      return '--:--';
    }
  }

  Duration _duracion() {
    try {
      final ini = DateTime.parse(bloque['inicio']);
      final fin = DateTime.parse(bloque['fin']);
      return fin.difference(ini).abs();
    } catch (_) {
      return Duration.zero;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dur = _duracion();
    final durTexto = dur.inMinutes > 0
        ? '${dur.inMinutes} min'
        : '${dur.inSeconds} seg';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Icon(icono, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_nombres[bloque['estado']] ?? bloque['estado'],
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: color)),
                Text('${_hora(bloque['inicio'])} – ${_hora(bloque['fin'])}  ·  $durTexto',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
