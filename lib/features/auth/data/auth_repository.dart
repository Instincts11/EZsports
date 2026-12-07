import 'package:dio/dio.dart';
import 'package:ezsports/core/auth/auth_session.dart';
import 'package:ezsports/core/network/api_endpoints.dart';
import 'package:ezsports/core/network/dio_client.dart';
import 'package:ezsports/features/auth/data/models/user_model.dart';

class AuthRepository {
  Future<UserModel> login({required String identifier, required String password}) async {
    final response = await DioClient.instance.post(
      ApiEndpoints.login,
      data: <String, String>{'identifier': identifier, 'password': password},
    );
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> logout() async {
    try {
      await DioClient.instance.post(ApiEndpoints.logout);
    } on DioException {
      // Sign out on this phone even when the API cannot be reached.
    } finally {
      await AuthSession.clear();
    }
  }

  Future<UserModel> me() async {
    final response = await DioClient.instance.get(ApiEndpoints.me);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Creates the player account and signs them in. No OTP step.
  Future<UserModel> signup(Map<String, dynamic> payload) async {
    final response = await DioClient.instance.post(
      ApiEndpoints.signup,
      data: payload,
    );
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    await DioClient.instance.post(
      ApiEndpoints.changePassword,
      data: <String, String>{'current_password': currentPassword, 'new_password': newPassword},
    );
  }
}
