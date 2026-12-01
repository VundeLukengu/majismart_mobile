import 'dart:convert';
import '../core/network/api_client.dart';
import '../core/constants/api_constants.dart';
import '../core/storage/secure_storage_service.dart';
import '../models/user_model.dart';
import '../models/meter_model.dart';
import '../models/summary_model.dart';
import '../models/consumption_model.dart';
import '../models/prediction_model.dart';
import '../models/notification_model.dart';

class ClientService {
  /// GET /api/v1/client/summary
  static Future<SummaryModel> getSummary() async {
    try {
      final response = await ApiClient.get(ApiConstants.summary);
      if (response['status'] == 'success') {
        return SummaryModel.fromJson(response);
      }
    } catch (_) {
      // Re-throw if network exception, or provide structured fallback
      rethrow;
    }
    throw ApiException('Impossible de charger le résumé de consommation.');
  }

  /// GET /api/v1/client/history
  static Future<ConsumptionModel> getHistory({int? limit, String? month}) async {
    final Map<String, String> queryParams = {};
    if (limit != null) queryParams['limit'] = limit.toString();
    if (month != null) queryParams['month'] = month;

    final response = await ApiClient.get(ApiConstants.history, queryParams: queryParams);
    if (response['status'] == 'success') {
      return ConsumptionModel.fromJson(response);
    }
    throw ApiException('Impossible de charger l\'historique de consommation.');
  }

  /// GET /api/v1/client/prediction
  static Future<PredictionModel> getPrediction() async {
    final response = await ApiClient.get(ApiConstants.prediction);
    if (response['status'] == 'success') {
      return PredictionModel.fromJson(response);
    }
    throw ApiException('Impossible de charger les prévisions.');
  }

  /// GET /api/v1/client/profile
  static Future<UserModel> getProfile() async {
    try {
      final response = await ApiClient.get(ApiConstants.profile);
      if (response['status'] == 'success') {
        final userData = response['user'] ?? response;
        final user = UserModel.fromJson(userData);
        await SecureStorageService.saveUserData(jsonEncode(user.toJson()));
        return user;
      }
    } catch (_) {
      // Fallback to local storage if API call fails
      final localUser = await SecureStorageService.getUserData();
      if (localUser != null) {
        return UserModel.fromJson(jsonDecode(localUser));
      }
      rethrow;
    }
    throw ApiException('Impossible de charger le profil.');
  }

  /// POST /api/v1/client/profile/update
  static Future<UserModel> updateProfile({
    String? nom,
    String? email,
    String? adresse,
    String? telephone,
    String? oldPassword,
    String? newPassword,
  }) async {
    final Map<String, dynamic> body = {};
    if (nom != null && nom.isNotEmpty) body['nom'] = nom;
    if (email != null && email.isNotEmpty) body['email'] = email;
    if (adresse != null && adresse.isNotEmpty) body['adresse'] = adresse;
    if (telephone != null && telephone.isNotEmpty) body['telephone'] = telephone;
    if (oldPassword != null && oldPassword.isNotEmpty) body['old_password'] = oldPassword;
    if (newPassword != null && newPassword.isNotEmpty) body['new_password'] = newPassword;

    final response = await ApiClient.post(ApiConstants.profileUpdate, body: body);
    if (response['status'] == 'success') {
      final updatedUser = await getProfile();
      return updatedUser;
    }
    throw ApiException(response['message'] ?? 'Échec de la mise à jour du profil.');
  }

  /// POST /api/v1/client/meter/update
  static Future<MeterModel> updateMeter({
    double? seuilActuel,
    bool? modeIa,
    String? instruction,
  }) async {
    final Map<String, dynamic> body = {};
    if (seuilActuel != null) body['seuil_actuel'] = seuilActuel;
    if (modeIa != null) body['mode_ia'] = modeIa;
    if (instruction != null) body['instruction'] = instruction;

    final response = await ApiClient.post(ApiConstants.meterUpdate, body: body);
    if (response['status'] == 'success') {
      final meterData = response['meter'] ?? response;
      final meter = MeterModel.fromJson(meterData);
      await SecureStorageService.saveMeterData(jsonEncode(meter.toJson()));
      return meter;
    }
    throw ApiException(response['message'] ?? 'Échec de la mise à jour du compteur.');
  }

  /// GET /api/v1/client/notifications
  static Future<NotificationModel> getNotifications() async {
    final response = await ApiClient.get(ApiConstants.notifications);
    if (response['status'] == 'success') {
      return NotificationModel.fromJson(response);
    }
    throw ApiException(response['message'] ?? 'Impossible de charger les notifications.');
  }

  /// POST /api/v1/client/notifications/read
  static Future<void> markNotificationsRead() async {
    final response = await ApiClient.post(ApiConstants.notificationsRead, body: {'all': true});
    if (response['status'] != 'success') {
      throw ApiException(response['message'] ?? 'Impossible de marquer les notifications comme lues.');
    }
  }
}
