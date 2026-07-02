import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _keyHost = 'server_host';
  static const _keyPort = 'server_port';
  static const _keyNombrePerro = 'nombre_perro';
  static const _keyConfigurado = 'configurado';

  static Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  static Future<String> getHost() async =>
      (await _prefs).getString(_keyHost) ?? '192.168.1.100';

  static Future<int> getPort() async =>
      (await _prefs).getInt(_keyPort) ?? 8000;

  static Future<String> getNombrePerro() async =>
      (await _prefs).getString(_keyNombrePerro) ?? 'Mi perro';

  static Future<bool> estaConfigurado() async =>
      (await _prefs).getBool(_keyConfigurado) ?? false;

  static Future<void> guardar({
    required String host,
    required int port,
    required String nombrePerro,
  }) async {
    final p = await _prefs;
    await p.setString(_keyHost, host);
    await p.setInt(_keyPort, port);
    await p.setString(_keyNombrePerro, nombrePerro);
    await p.setBool(_keyConfigurado, true);
  }

  static Future<String> getBaseUrl() async {
    final host = await getHost();
    final port = await getPort();
    return 'http://$host:$port';
  }
}
