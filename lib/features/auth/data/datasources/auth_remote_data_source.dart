import 'package:chatbond/features/auth/domain/entities/auth_user.dart';
import 'package:chatbond/features/auth/domain/entities/verify_otp_response.dart';

abstract class AuthRemoteDataSource {
  Future<AuthUser> login(String identifier, String password);
  Future<AuthUser> signup(
      String email, String username, String password, String name);
  Future<bool> checkUsernameAvailability(String username);
  Future<VerifyOtpResponse?> verifyOtp(
      String email, String otp, String purpose);
  Future<void> resendOtp(String email, String purpose);
  Future<void> forgotPassword(String email);
  Future<void> resetPassword(String resetToken, String password);
  Future<void> logout();
  Future<void> deleteUser();
  Stream<AuthUser?> authStateChanges();
  AuthUser? getCurrentUser();
}
