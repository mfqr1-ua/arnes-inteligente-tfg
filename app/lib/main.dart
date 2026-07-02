import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/dashboard.dart';
import 'screens/historial.dart';
import 'screens/mapa.dart';
import 'screens/chat.dart';
import 'screens/ajustes.dart';
import 'services/storage_service.dart';
import 'services/api_service.dart';

void main() {
  runApp(const ArnesApp());
}

class ArnesApp extends StatelessWidget {
  const ArnesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arnés Inteligente',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4CAF50),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('es')],
      home: const _SplashRouter(),
      routes: {
        '/home': (_) => const HomeShell(),
        '/mapa': (_) => const Scaffold(
              body: SafeArea(child: MapaScreen()),
            ),
      },
    );
  }
}

// Splash: redirige a configuración inicial o a la app principal

class _SplashRouter extends StatefulWidget {
  const _SplashRouter();

  @override
  State<_SplashRouter> createState() => _SplashRouterState();
}

class _SplashRouterState extends State<_SplashRouter> {
  @override
  void initState() {
    super.initState();
    _redirigir();
  }

  Future<void> _redirigir() async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    final configurado = await StorageService.estaConfigurado();
    if (!mounted) return;
    if (configurado) {
      Navigator.of(context).pushReplacementNamed('/home');
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ConfiguracionInicialScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.pets, size: 72, color: Color(0xFF4CAF50)),
            SizedBox(height: 16),
            Text('Arnés Inteligente',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 24),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

// Pantalla de configuración inicial (IP del servidor)

class ConfiguracionInicialScreen extends StatefulWidget {
  const ConfiguracionInicialScreen({super.key});

  @override
  State<ConfiguracionInicialScreen> createState() =>
      _ConfiguracionInicialScreenState();
}

class _ConfiguracionInicialScreenState
    extends State<ConfiguracionInicialScreen> {
  final _formKey = GlobalKey<FormState>();
  final _hostCtrl = TextEditingController(text: '192.168.1.100');
  final _portCtrl = TextEditingController(text: '8000');
  final _nombreCtrl = TextEditingController(text: 'Mi perro');

  bool _comprobando = false;
  bool _guardando = false;
  String? _estadoConexion;

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _nombreCtrl.dispose();
    super.dispose();
  }

  Future<void> _comprobarConexion() async {
    setState(() {
      _comprobando = true;
      _estadoConexion = null;
    });
    await StorageService.guardar(
      host: _hostCtrl.text.trim(),
      port: int.tryParse(_portCtrl.text.trim()) ?? 8000,
      nombrePerro: _nombreCtrl.text.trim(),
    );
    final ok = await ApiService.comprobarConexion();
    if (!mounted) return;
    setState(() {
      _comprobando = false;
      _estadoConexion = ok ? 'ok' : 'error';
    });
  }

  Future<void> _continuar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    await StorageService.guardar(
      host: _hostCtrl.text.trim(),
      port: int.tryParse(_portCtrl.text.trim()) ?? 8000,
      nombrePerro: _nombreCtrl.text.trim(),
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 32),
                const Center(
                  child: Icon(Icons.pets, size: 80, color: Color(0xFF4CAF50)),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text('Arnés Inteligente',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    'Configura la conexión con el servidor',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 40),
                TextFormField(
                  controller: _hostCtrl,
                  decoration: const InputDecoration(
                    labelText: 'IP del servidor',
                    hintText: 'Ej: 192.168.1.100',
                    prefixIcon: Icon(Icons.computer),
                    helperText:
                        'IP del ordenador donde corre el backend (hostname -I)',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Introduce la IP' : null,
                ),
                const SizedBox(height: 16),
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
                TextFormField(
                  controller: _nombreCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de tu perro',
                    prefixIcon: Icon(Icons.pets),
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  icon: _comprobando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.wifi_find),
                  label: const Text('Comprobar conexión'),
                  onPressed: _comprobando ? null : _comprobarConexion,
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48)),
                ),
                if (_estadoConexion != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        _estadoConexion == 'ok'
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: _estadoConexion == 'ok'
                            ? Colors.green
                            : Colors.red,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _estadoConexion == 'ok'
                              ? 'Conexión correcta'
                              : 'No se pudo conectar. ¿Está el backend corriendo?',
                          style: TextStyle(
                            color: _estadoConexion == 'ok'
                                ? Colors.green
                                : Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  icon: _guardando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.arrow_forward),
                  label: const Text('Continuar'),
                  onPressed: _guardando ? null : _continuar,
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Shell principal con NavigationBar inferior

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _indice = 0;

  static const _pantallas = [
    DashboardScreen(),
    HistorialScreen(),
    MapaScreen(),
    ChatScreen(),
    AjustesScreen(),
  ];

  static const _titulos = [
    'Inicio',
    'Historial',
    'Mapa',
    'Asistente',
    'Ajustes',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titulos[_indice]),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.pets),
            onPressed: () {},
            tooltip: 'Mi perro',
          ),
        ],
      ),
      body: IndexedStack(
        index: _indice,
        children: _pantallas,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Historial'),
          NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: 'Mapa'),
          NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline),
              selectedIcon: Icon(Icons.chat_bubble),
              label: 'Asistente'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Ajustes'),
        ],
      ),
    );
  }
}
