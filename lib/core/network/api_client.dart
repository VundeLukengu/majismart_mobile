import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../storage/secure_storage_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  static Function()? onUnauthorized;

  static Future<Map<String, String>> _getHeaders({bool withAuth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (withAuth) {
      final token = await SecureStorageService.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  static Future<dynamic> get(String endpoint, {Map<String, String>? queryParams, bool withAuth = true}) async {
    try {
      Uri uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }

      final headers = await _getHeaders(withAuth: withAuth);
      final response = await http.get(uri, headers: headers).timeout(const Duration(seconds: 15));

      return _processResponse(response);
    } on SocketException {
      throw ApiException('Aucune connexion Internet. Veuillez vérifier votre réseau.');
    } on http.ClientException {
      throw ApiException('Impossible de se connecter au serveur.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Une erreur inattendue est survenue: $e');
    }
  }

  static Future<dynamic> post(String endpoint, {dynamic body, bool withAuth = true}) async {
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final headers = await _getHeaders(withAuth: withAuth);
      final response = await http
          .post(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));

      return _processResponse(response);
    } on SocketException {
      throw ApiException('Aucune connexion Internet. Veuillez vérifier votre réseau.');
    } on http.ClientException {
      throw ApiException('Impossible de se connecter au serveur.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Une erreur inattendue est survenue: $e');
    }
  }

  static Future<dynamic> put(String endpoint, {dynamic body, bool withAuth = true}) async {
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final headers = await _getHeaders(withAuth: withAuth);
      final response = await http
          .put(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));

      return _processResponse(response);
    } on SocketException {
      throw ApiException('Aucune connexion Internet. Veuillez vérifier votre réseau.');
    } on http.ClientException {
      throw ApiException('Impossible de se connecter au serveur.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Une erreur inattendue est survenue: $e');
    }
  }

  static dynamic _processResponse(http.Response response) {
    if (response.statusCode == 401) {
      SecureStorageService.clearAll();
      if (onUnauthorized != null) {
        onUnauthorized!();
      }
      throw ApiException('Session expirée. Veuillez vous reconnecter.', statusCode: 401);
    }

    dynamic responseJson;
    try {
      responseJson = jsonDecode(response.body);
    } catch (_) {
      throw ApiException('Réponse du serveur au format invalide.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return responseJson;
    } else {
      final message = responseJson['message'] ?? responseJson['error'] ?? 'Erreur du serveur (${response.statusCode})';
      throw ApiException(message.toString(), statusCode: response.statusCode);
    }
  }
}
