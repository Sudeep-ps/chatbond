import 'dart:convert';
import 'package:chatbond/core/exceptions/exceptions.dart';
import 'package:chatbond/core/network/api_client.dart';
import 'package:chatbond/core/storage/auth_session.dart';
import 'package:chatbond/core/storage/token_storage.dart';
import 'package:chatbond/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:chatbond/features/auth/domain/entities/auth_user.dart';
import 'package:chatbond/features/auth/domain/entities/verify_otp_response.dart';
import 'package:dio/dio.dart';

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSourceImpl(this._apiClient);

  // call once at app startup, before runApp, to restore a cached session
  static Future<void> bootstrap() async {
    final userJson = await TokenStorage.getUserJson();
    final accessToken = await TokenStorage.getAccessToken();
    if (userJson != null && accessToken != null) {
      AuthSession.currentUser = AuthUser.fromJson(jsonDecode(userJson));
    }
  }

  Future<AuthUser> _handleAuthResponse(Response response) async {
    final data = response.data;
    final user = AuthUser.fromJson(data['user']);
    await TokenStorage.saveTokens(data['accessToken'], data['refreshToken']);
    await TokenStorage.saveUserJson(jsonEncode(data['user']));
    AuthSession.update(user);
    return user;
  }

  @override
  Future<AuthUser> login(String identifier, String password) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/login',
        data: {
          'identifier': identifier.trim().toLowerCase(),
          'password': password,
        },
      );

      return _handleAuthResponse(response);
    } on DioException catch (e) {
      throw AuthException(
          e.response?.data['message']?.toString() ?? 'Login failed');
    }
  }

  @override
  Future<AuthUser> signup(
    String email,
    String username,
    String password,
    String name,
  ) async {
    try {
      await _apiClient.dio.post(
        '/auth/register',
        data: {
          'email': email.trim().toLowerCase(),
          'username': username.trim().toLowerCase(),
          'password': password,
          'name': name.trim(),
        },
      );

      return AuthUser(
        uid: '',
        email: email,
        username: username,
        name: name,
        isVerified: false,
      );
    } on DioException catch (e) {
      throw AuthException(
          e.response?.data['message']?.toString() ?? 'Signup failed');
    }
  }

  @override
  Future<bool> checkUsernameAvailability(String username) async {
    try {
      final response = await _apiClient.dio.get(
        '/users/username-availability',
        queryParameters: {
          'username': username.trim().toLowerCase(),
        },
      );

      return response.data['available'] == true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        // First-time users have no auth token yet, and this check is meant to be
        // available before signup. Treat the auth gate as a public availability check
        // instead of a hard authorization failure.
        return true;
      }

      throw AuthException(
        e.response?.data['message']?.toString() ??
            'Could not check username availability',
      );
    }
  }

  @override
  Future<VerifyOtpResponse> verifyOtp(
    String email,
    String otp,
    String purpose,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/verify-otp',
        data: {
          'email': email,
          'otp': otp,
          'purpose': purpose,
        },
      );

      print(response.data);

      if (purpose == 'SIGNUP') {
        final user = await _handleAuthResponse(response);

        return VerifyOtpResponse(
          user: user,
        );
      }

      // RESET_PASSWORD
      return VerifyOtpResponse(
        resetToken: response.data['resetToken'],
      );
    } on DioException catch (e) {
      throw AuthException(
        e.response?.data['message']?.toString() ?? 'OTP verification failed',
      );
    }
  }

  @override
  Future<void> resendOtp(String email, String purpose) async {
    try {
      await _apiClient.dio
          .post('/auth/resend-otp', data: {'email': email, 'purpose': purpose});
    } on DioException catch (e) {
      throw AuthException(
          e.response?.data['message']?.toString() ?? 'Resending OTP failed');
    }
  }

  @override
  Future<void> forgotPassword(String email) async {
    try {
      await _apiClient.dio
          .post('/auth/forgot-password', data: {'email': email});
    } on DioException catch (e) {
      throw AuthException(
          e.response?.data['message']?.toString() ?? 'Forgot password failed');
    }
  }

  @override
  Future<void> resetPassword(String resetToken, String password) async {
    try {
      await _apiClient.dio.post('/auth/reset-password', data: {
        'resetToken': resetToken,
        'password': password,
      });
    } on DioException catch (e) {
      throw AuthException(
          e.response?.data['message']?.toString() ?? 'Password reset failed');
    }
  }

  @override
  Future<void> logout() async {
    await TokenStorage.clear();
    AuthSession.update(null);
  }

  @override
  Future<void> deleteUser() async {
    // no DELETE /users/me endpoint exists on the backend yet — add one there first
    throw AuthException('Account deletion isn\'t supported by the server yet');
  }

  @override
  AuthUser? getCurrentUser() => AuthSession.currentUser;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield AuthSession.currentUser;
    yield* AuthSession.changes;
  }
}
