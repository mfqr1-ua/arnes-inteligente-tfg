import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_Mensaje> _mensajes = [];
  bool _pensando = false;

  Future<void> _enviar([String? texto]) async {
    final msg = (texto ?? _ctrl.text).trim();
    if (msg.isEmpty || _pensando) return;

    setState(() {
      _mensajes.add(_Mensaje(texto: msg, esUsuario: true));
      _pensando = true;
    });
    _ctrl.clear();
    _scrollAbajo();

    try {
      final respuesta = await ApiService.chat(msg);
      if (!mounted) return;
      setState(() {
        _mensajes.add(_Mensaje(texto: respuesta, esUsuario: false));
        _pensando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _mensajes.add(_Mensaje(
          texto: 'Error: $e',
          esUsuario: false,
          esError: true,
        ));
        _pensando = false;
      });
    }
    _scrollAbajo();
  }

  void _scrollAbajo() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_mensajes.isEmpty) _Sugerencias(onTap: _enviar),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: _mensajes.length + (_pensando ? 1 : 0),
            itemBuilder: (ctx, i) {
              if (i == _mensajes.length) {
                return const _BurbujaPensando();
              }
              return _Burbuja(mensaje: _mensajes[i]);
            },
          ),
        ),
        _BarraEntrada(
          ctrl: _ctrl,
          pensando: _pensando,
          onEnviar: _enviar,
        ),
      ],
    );
  }
}

// Modelos y widgets del chat

class _Mensaje {
  final String texto;
  final bool esUsuario;
  final bool esError;
  const _Mensaje({
    required this.texto,
    required this.esUsuario,
    this.esError = false,
  });
}

class _Burbuja extends StatelessWidget {
  final _Mensaje mensaje;
  const _Burbuja({required this.mensaje});

  @override
  Widget build(BuildContext context) {
    final esUsuario = mensaje.esUsuario;
    final color = mensaje.esError
        ? Colors.red.shade50
        : esUsuario
            ? const Color(0xFF4CAF50)
            : Theme.of(context).colorScheme.surfaceContainerHighest;
    final textColor = esUsuario ? Colors.white : null;

    return Align(
      alignment: esUsuario ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(esUsuario ? 16 : 4),
            bottomRight: Radius.circular(esUsuario ? 4 : 16),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(mensaje.texto,
            style: TextStyle(color: textColor, fontSize: 14)),
      ),
    );
  }
}

class _BurbujaPensando extends StatelessWidget {
  const _BurbujaPensando();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('Pensando...', style: TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _Sugerencias extends StatelessWidget {
  final void Function(String) onTap;
  const _Sugerencias({required this.onTap});

  static const _chips = [
    '¿Cuánto ha descansado hoy?',
    '¿Cuánto ha corrido hoy?',
    '¿Dónde está ahora?',
    'Resumen de actividad de hoy',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pets, color: Color(0xFF4CAF50)),
              const SizedBox(width: 8),
              Text('Asistente del arnés',
                  style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Pregúntame sobre la actividad, ubicación o salud de tu perro.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _chips
                .map((c) => ActionChip(
                      label: Text(c, style: const TextStyle(fontSize: 12)),
                      onPressed: () => onTap(c),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _BarraEntrada extends StatelessWidget {
  final TextEditingController ctrl;
  final bool pensando;
  final void Function([String?]) onEnviar;
  const _BarraEntrada(
      {required this.ctrl, required this.pensando, required this.onEnviar});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: ctrl,
                decoration: InputDecoration(
                  hintText: 'Escribe tu pregunta...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onEnviar(),
                enabled: !pensando,
              ),
            ),
            const SizedBox(width: 8),
            FloatingActionButton.small(
              onPressed: pensando ? null : () => onEnviar(),
              backgroundColor:
                  pensando ? Colors.grey : const Color(0xFF4CAF50),
              child: const Icon(Icons.send, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
