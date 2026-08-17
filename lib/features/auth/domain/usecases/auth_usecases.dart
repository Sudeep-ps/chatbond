import 'package:chatbond/features/auth/domain/entities/auth_user.dart';
import 'package:chatbond/features/auth/domain/entities/verify_otp_response.dart';
import 'package:chatbond/features/auth/domain/repositories/auth_repository.dart';

class LoginUsecase {
  final AuthRepository repository;

  LoginUsecase(this.repository);

  Future<AuthUser> call(String identifier, String password) {
    return repository.login(identifier, password);
  }
}

class SignupUsecase {
  final AuthRepository repository;

  SignupUsecase(this.repository);

  Future<AuthUser> call(
      String email, String username, String password, String name) {
    return repository.signup(email, username, password, name);
  }
}

class CheckUsernameAvailabilityUsecase {
  final AuthRepository repository;

  CheckUsernameAvailabilityUsecase(this.repository);

  Future<bool> call(String username) {
    return repository.checkUsernameAvailability(username);
  }
}

class VerifyOtpUsecase {
  final AuthRepository repository;
  VerifyOtpUsecase(this.repository);

  Future<VerifyOtpResponse?> call(String email, String otp, String purpose) {
    return repository.verifyOtp(email, otp, purpose);
  }
}

class ResendOtpUsecase {
  final AuthRepository repository;
  ResendOtpUsecase(this.repository);

  Future<void> call(String email, String purpose) {
    return repository.resendOtp(email, purpose);
  }
}

class ForgotPasswordUsecase {
  final AuthRepository repository;
  ForgotPasswordUsecase(this.repository);

  Future<void> call(String email) {
    return repository.forgotPassword(email);
  }
}

class ResetPasswordUsecase {
  final AuthRepository repository;
  ResetPasswordUsecase(this.repository);

  Future<void> call(String email, String password) {
    return repository.resetPassword(email, password);
  }
}

class LogoutUsecase {
  final AuthRepository repository;

  LogoutUsecase(this.repository);

  Future<void> call() {
    return repository.logout();
  }
}

class DeleteUserUsecase {
  final AuthRepository repository;

  DeleteUserUsecase(this.repository);

  Future<void> call() {
    return repository.deleteUser();
  }
}

class GetCurrentUserUsecase {
  final AuthRepository repository;

  GetCurrentUserUsecase(this.repository);

  AuthUser? call() {
    return repository.getCurrentUser();
  }
}

class AuthStateChangesUsecase {
  final AuthRepository repository;

  AuthStateChangesUsecase(this.repository);

  Stream<AuthUser?> call() {
    return repository.authStateChanges();
  }
}
