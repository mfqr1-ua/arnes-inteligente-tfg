import 'dart:convert';
import 'package:http/http.dart' as http;
import 'storage_service.dart';

class ApiException implements Exception {
  final String mensaje;
  ApiException(this.mensaje);
  @override
  String toString() => mensaje;
}

class ApiService {
  static const _timeout = Duration(seconds: 5);

  static Future<String> _base() => StorageService.getBaseUrl();

  static Future<Map<String, dynamic>> _get(String path) async {
    final base = await _base();
    final uri = Uri.parse('$base$path');
    try {
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      throw ApiException('Error ${res.statusCode}: ${res.body}');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Sin conexión con el servidor ($e)');
    }
  }

  static Future<List<dynamic>> _getList(String path) async {
    final base = await _base();
    final uri = Uri.parse('$base$path');
    try {
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
      throw ApiException('Error ${res.statusCode}');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Sin conexión con el servidor ($e)');
    }
  }

  // Endpoints

  static Future<Map<String, dynamic>> getEstado() => _get('/');

  static Future<Map<String, dynamic>> getActividadActual() =>
      _get('/actividad/actual');

  static Future<Map<String, dynamic>> getResumenDia({String? fecha}) {
    final q = fecha != null ? '?fecha=$fecha' : '';
    return _get('/actividad/dia$q');
  }

  static Future<List<dynamic>> getHistorial({
    String desde = '-24h',
    String hasta = 'now()',
  }) =>
      _getList('/actividad/historial?desde=${Uri.encodeComponent(desde)}&hasta=${Uri.encodeComponent(hasta)}');

  static Future<Map<String, dynamic>> getUbicacionActual() =>
      _get('/ubicacion/actual');

  static Future<List<dynamic>> getTrayectoria({String? fecha}) {
    final q = fecha != null ? '?fecha=$fecha' : '';
    return _getList('/ubicacion/trayectoria$q');
  }

  static Future<List<dynamic>> getPerros() => _getList('/perros');

  static Future<String> chat(String mensaje) async {
    final base = await _base();
    final uri = Uri.parse('$base/chat');
    try {
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'mensaje': mensaje}),
          )
          .timeout(const Duration(seconds: 30));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return data['respuesta'] as String? ?? 'Sin respuesta.';
      }
      throw ApiException('Error ${res.statusCode}');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Sin conexión ($e)');
    }
  }

  static Future<bool> comprobarConexion() async {
    try {
      await getEstado();
      return true;
    } catch (_) {
      return false;
    }
  }
}
