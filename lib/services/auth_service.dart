import 'dart:convert';
import '../core/network/api_client.dart';
import '../core/constants/api_constants.dart';
import '../core/storage/secure_storage_service.dart';
import '../models/user_model.dart';
import '../models/meter_model.dart';

class AuthService {
  static Future<Map<String, dynamic>> login({
    String? meterId,
    String? email,
    required String password,
  }) async {
    final Map<String, dynamic> body = {'password': password};
    if (meterId != null && meterId.trim().isNotEmpty) {
      body['meter_id'] = meterId.trim();
    } else if (email != null && email.trim().isNotEmpty) {
      body['email'] = email.trim();
    } else {
      throw ApiException('Veuillez fournir un Identifiant Compteur ou un Email.');
    }

    final response = await ApiClient.post(
      ApiConstants.login,
      body: body,
      withAuth: false,
    );

    if (response['status'] == 'success' && response['token'] != null) {
      final token = response['token'].toString();
      await SecureStorageService.saveToken(token);

      if (response['user'] != null) {
        await SecureStorageService.saveUserData(jsonEncode(response['user']));
      }
      if (response['meter'] != null) {
        await SecureStorageService.saveMeterData(jsonEncode(response['meter']));
      }

      return response;
    } else {
      throw ApiException(response['message'] ?? 'Échec de la connexion.');
    }
  }

  static Future<void> logout() async {
    try {
      await ApiClient.post(ApiConstants.logout);
    } catch (_) {
      // Ignore network errors on logout to ensure local logout succeeds
    } finally {
      await SecureStorageService.clearAll();
    }
  }

  static Future<bool> isLoggedIn() async {
    final token = await SecureStorageService.getToken();
    return token != null && token.isNotEmpty;
  }

  static Future<UserModel?> getCurrentUser() async {
    final userData = await SecureStorageService.getUserData();
    if (userData != null && userData.isNotEmpty) {
      try {
        return UserModel.fromJson(jsonDecode(userData));
      } catch (_) {}
    }
    return null;
  }

  static Future<MeterModel?> getCurrentMeter() async {
    final meterData = await SecureStorageService.getMeterData();
    if (meterData != null && meterData.isNotEmpty) {
      try {
        return MeterModel.fromJson(jsonDecode(meterData));
      } catch (_) {}
    }
    return null;
  }
}
