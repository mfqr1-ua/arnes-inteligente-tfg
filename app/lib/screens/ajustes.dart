import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class AjustesScreen extends StatefulWidget {
  const AjustesScreen({super.key});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();

  Map<String, dynamic>? _estadoSistema;
  bool _comprobando = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargarPreferencias();
    _comprobarEstado();
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _nombreCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarPreferencias() async {
    final host = await StorageService.getHost();
    final port = await StorageService.getPort();
    final nombre = await StorageService.getNombrePerro();
    if (!mounted) return;
    setState(() {
      _hostCtrl.text = host;
      _portCtrl.text = port.toString();
      _nombreCtrl.text = nombre;
    });
  }

  Future<void> _comprobarEstado() async {
    setState(() => _comprobando = true);
    try {
      final data = await ApiService.getEstado();
      if (!mounted) return;
      setState(() {
        _estadoSistema = data;
        _comprobando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _estadoSistema = null;
        _comprobando = false;
      });
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    await StorageService.guardar(
      host: _hostCtrl.text.trim(),
      port: int.tryParse(_portCtrl.text.trim()) ?? 8000,
      nombrePerro: _nombreCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Configuración guardada'),
          backgroundColor: Color(0xFF4CAF50)),
    );
    _comprobarEstado();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SeccionTitulo('Servidor'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _hostCtrl,
                    decoration: const InputDecoration(
                      labelText: 'IP del servidor',
                      hintText: '192.168.1.100',
                      prefixIcon: Icon(Icons.computer),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Introduce la IP' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _portCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Puerto',
                      hintText: '8000',
                      prefixIcon: Icon(Icons.settings_ethernet),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Introduce el puerto';
                      if (int.tryParse(v.trim()) == null) return 'Puerto inválido';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.wifi_find),
                          label: const Text('Comprobar conexión'),
                          onPressed: _comprobando ? null : _comprobarEstado,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          icon: const Icon(Icons.save),
                          label: _guardando
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Text('Guardar'),
                          onPressed: _guardando ? null : _guardar,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _SeccionTitulo('Perro'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextFormField(
                  controller: _nombreCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del perro',
                    prefixIcon: Icon(Icons.pets),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _SeccionTitulo('Estado del sistema'),
        _EstadoSistema(
          estado: _estadoSistema,
          cargando: _comprobando,
          onRefresh: _comprobarEstado,
        ),
      ],
    );
  }
}

class _SeccionTitulo extends StatelessWidget {
  final String titulo;
  const _SeccionTitulo(this.titulo);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(titulo,
          style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
              fontSize: 13,
              letterSpacing: 0.5)),
    );
  }
}

class _EstadoSistema extends StatelessWidget {
  final Map<String, dynamic>? estado;
  final bool cargando;
  final VoidCallback onRefresh;
  const _EstadoSistema(
      {this.estado, required this.cargando, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (estado == null) {
      return Card(
        color: Colors.red.shade50,
        child: ListTile(
          leading: const Icon(Icons.wifi_off, color: Colors.red),
          title: const Text('Sin conexión con el servidor'),
          subtitle: const Text('Comprueba la IP y que el backend está corriendo'),
          trailing: IconButton(
              icon: const Icon(Icons.refresh), onPressed: onRefresh),
        ),
      );
    }

    final activo = estado!['dispositivo_activo'] == true;
    final agenteOk = estado!['agente_ok'] == true;
    final cnnOk = estado!['modelo_cnn_ok'] == true;
    final ultima = estado!['ultima_lectura'] as String?;

    return Card(
      child: Column(
        children: [
          _FilaEstado(
              icono: Icons.router,
              nombre: 'Backend API',
              activo: true,
              descripcion: 'Conectado'),
          const Divider(height: 1),
          _FilaEstado(
              icono: Icons.sensors,
              nombre: 'Dispositivo (ESP32)',
              activo: activo,
              descripcion: activo
                  ? 'Enviando datos${ultima != null ? " · $ultima" : ""}'
                  : 'Sin datos recientes'),
          const Divider(height: 1),
          _FilaEstado(
              icono: Icons.psychology,
              nombre: 'Modelo CNN',
              activo: cnnOk,
              descripcion:
                  cnnOk ? 'Listo' : 'No cargado (entrena el modelo primero)'),
          const Divider(height: 1),
          _FilaEstado(
              icono: Icons.chat_bubble,
              nombre: 'Agente LLM (Ollama)',
              activo: agenteOk,
              descripcion: agenteOk
                  ? 'Disponible'
                  : 'No disponible (ejecuta: ollama serve)'),
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextButton.icon(
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Actualizar'),
              onPressed: onRefresh,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaEstado extends StatelessWidget {
  final IconData icono;
  final String nombre;
  final bool activo;
  final String descripcion;
  const _FilaEstado({
    required this.icono,
    required this.nombre,
    required this.activo,
    required this.descripcion,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icono,
          color: activo ? const Color(0xFF4CAF50) : Colors.grey),
      title: Text(nombre, style: const TextStyle(fontSize: 14)),
      subtitle: Text(descripcion,
          style: const TextStyle(fontSize: 12)),
      trailing: Icon(Icons.circle,
          size: 12, color: activo ? Colors.green : Colors.grey),
    );
  }
}
