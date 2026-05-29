// Authentication repository interface.
import '../entities/user.dart';


abstract class AuthRepository {
  Future<User> register({
    required String fullName,
    required String email,
    required String password,
    String timezone = 'UTC',
  });
  
  Future<User> login({
    required String email,
    required String password,
  });
  
  Future<void> logout();
  
  Future<User> getCurrentUser();
  
  Future<bool> isAuthenticated();

  Future<User> updateProfile({
    String? fullName,
    String? email,
    String? timezone,
    DateTime? birthDate,
    String? gender,
    String? phoneNumber,
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
