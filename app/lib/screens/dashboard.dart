import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _actividad;
  Map<String, dynamic>? _resumen;
  Map<String, dynamic>? _ubicacion;
  Map<String, dynamic>? _estado;
  String? _error;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cargar();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _cargar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final results = await Future.wait([
        ApiService.getActividadActual(),
        ApiService.getResumenDia(),
        ApiService.getUbicacionActual(),
        ApiService.getEstado(),
      ]);
      if (!mounted) return;
      setState(() {
        _actividad = results[0];
        _resumen = results[1];
        _ubicacion = results[2];
        _estado = results[3];
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HeaderPerro(activo: _estado?['dispositivo_activo'] == true),
          const SizedBox(height: 16),
          if (_error != null)
            _ErrorCard(mensaje: _error!)
          else ...[
            _ActividadCard(actividad: _actividad),
            const SizedBox(height: 12),
            _ResumenDiaCard(resumen: _resumen),
            const SizedBox(height: 12),
            _UbicacionMiniCard(ubicacion: _ubicacion),
          ],
        ],
      ),
    );
  }
}

// Widgets internos del dashboard

class _HeaderPerro extends StatelessWidget {
  final bool activo;
  const _HeaderPerro({required this.activo});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 26,
          backgroundColor: Color(0xFF4CAF50),
          child: Icon(Icons.pets, color: Colors.white, size: 28),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mi perro',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Row(
              children: [
                Icon(Icons.circle,
                    size: 10,
                    color: activo ? Colors.green : Colors.grey),
                const SizedBox(width: 4),
                Text(activo ? 'En línea' : 'Sin señal',
                    style: TextStyle(
                        color: activo ? Colors.green : Colors.grey,
                        fontSize: 12)),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _ActividadCard extends StatelessWidget {
  final Map<String, dynamic>? actividad;
  const _ActividadCard({this.actividad});

  static const _iconos = {
    'descansando': Icons.bedtime,
    'caminando': Icons.directions_walk,
    'corriendo': Icons.directions_run,
    'desconocido': Icons.help_outline,
  };

  static const _colores = {
    'descansando': Color(0xFF5C6BC0),
    'caminando': Color(0xFF66BB6A),
    'corriendo': Color(0xFFEF5350),
    'desconocido': Color(0xFFBDBDBD),
  };

  static const _etiquetas = {
    'descansando': 'Descansando',
    'caminando': 'Caminando',
    'corriendo': 'Corriendo',
    'desconocido': 'Desconocido',
  };

  @override
  Widget build(BuildContext context) {
    final estado = actividad?['estado'] as String? ?? 'desconocido';
    final confianza = (actividad?['confianza'] as num?)?.toDouble() ?? 0.0;
    final color = _colores[estado] ?? _colores['desconocido']!;
    final icono = _iconos[estado] ?? Icons.help_outline;
    final etiqueta = _etiquetas[estado] ?? estado;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('Actividad actual',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            Icon(icono, size: 72, color: color),
            const SizedBox(height: 8),
            Text(etiqueta,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(color: color, fontWeight: FontWeight.bold)),
            if (confianza > 0) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: confianza,
                color: color,
                backgroundColor: color.withValues(alpha: 0.2),
              ),
              const SizedBox(height: 4),
              Text('Confianza: ${(confianza * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResumenDiaCard extends StatelessWidget {
  final Map<String, dynamic>? resumen;
  const _ResumenDiaCard({this.resumen});

  @override
  Widget build(BuildContext context) {
    final hoy = DateFormat('d MMMM', 'es').format(DateTime.now());

    final datos = [
      _DatoActividad('Descansando',
          (resumen?['descansando'] as num?)?.toDouble() ?? 0.0,
          const Color(0xFF5C6BC0), Icons.bedtime),
      _DatoActividad('Caminando',
          (resumen?['caminando'] as num?)?.toDouble() ?? 0.0,
          const Color(0xFF66BB6A), Icons.directions_walk),
      _DatoActividad('Corriendo',
          (resumen?['corriendo'] as num?)?.toDouble() ?? 0.0,
          const Color(0xFFEF5350), Icons.directions_run),
    ];

    final sinDatos = datos.every((d) => d.minutos == 0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resumen de hoy ($hoy)',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (sinDatos)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Text(
                    'Sin datos aún — el arnés lleva activo poco tiempo',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...datos.map((d) => _BarraActividad(dato: d)),
          ],
        ),
      ),
    );
  }
}

class _DatoActividad {
  final String nombre;
  final double minutos;
  final Color color;
  final IconData icono;
  const _DatoActividad(this.nombre, this.minutos, this.color, this.icono);
}

class _BarraActividad extends StatelessWidget {
  final _DatoActividad dato;
  const _BarraActividad({required this.dato});

  @override
  Widget build(BuildContext context) {
    final horas = dato.minutos ~/ 60;
    final mins = (dato.minutos % 60).toInt();
    final texto = horas > 0 ? '${horas}h ${mins}min' : '${mins}min';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(dato.icono, color: dato.color, size: 18),
          const SizedBox(width: 8),
          SizedBox(
              width: 80,
              child: Text(dato.nombre,
                  style: const TextStyle(fontSize: 13))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: dato.minutos > 0 ? (dato.minutos / 480).clamp(0.02, 1.0) : 0,
                color: dato.color,
                backgroundColor: dato.color.withValues(alpha: 0.15),
                minHeight: 8,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: Text(texto,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _UbicacionMiniCard extends StatelessWidget {
  final Map<String, dynamic>? ubicacion;
  const _UbicacionMiniCard({this.ubicacion});

  @override
  Widget build(BuildContext context) {
    final fix = ubicacion?['fix'] == true;
    final lat = ubicacion?['lat'] as double?;
    final lon = ubicacion?['lon'] as double?;

    return Card(
      child: ListTile(
        leading: Icon(Icons.location_on,
            color: fix ? const Color(0xFF4CAF50) : Colors.grey, size: 32),
        title: Text(fix ? 'Última ubicación conocida' : 'Sin señal GPS',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: fix && lat != null && lon != null
            ? Text(
                '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}',
                style: const TextStyle(fontSize: 12),
              )
            : const Text('El GPS aún no tiene fix'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).pushNamed('/mapa'),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String mensaje;
  const _ErrorCard({required this.mensaje});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.wifi_off, color: Colors.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(mensaje,
                  style: const TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}
