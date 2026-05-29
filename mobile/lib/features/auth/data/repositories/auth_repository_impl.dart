// Authentication repository implementation.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../../../../core/config/app_config.dart';


class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final FlutterSecureStorage _storage;
  
  AuthRepositoryImpl(this._remoteDataSource, this._storage);
  
  @override
  Future<User> register({
    required String fullName,
    required String email,
    required String password,
    String timezone = 'UTC',
  }) async {
    final tokenResponse = await _remoteDataSource.register(
      fullName: fullName,
      email: email,
      password: password,
      timezone: timezone,
    );
    
    // Store tokens
    await _storage.write(
      key: AppConfig.accessTokenKey,
      value: tokenResponse.accessToken,
    );
    await _storage.write(
      key: AppConfig.refreshTokenKey,
      value: tokenResponse.refreshToken,
    );
    
    // Get user info
    return await getCurrentUser();
  }
  
  @override
  Future<User> login({
    required String email,
    required String password,
  }) async {
    final tokenResponse = await _remoteDataSource.login(
      email: email,
      password: password,
    );
    
    // Store tokens
    await _storage.write(
      key: AppConfig.accessTokenKey,
      value: tokenResponse.accessToken,
    );
    await _storage.write(
      key: AppConfig.refreshTokenKey,
      value: tokenResponse.refreshToken,
    );
    
    // Get user info
    return await getCurrentUser();
  }
  
  @override
  Future<void> logout() async {
    try {
      await _remoteDataSource.logout();
    } catch (e) {
      // Continue even if logout API fails
    } finally {
      // Clear local storage
      await _storage.deleteAll();
    }
  }
  
  @override
  Future<User> getCurrentUser() async {
    final userDto = await _remoteDataSource.getCurrentUser();
    
    // Store user info
    await _storage.write(
      key: AppConfig.userIdKey,
      value: userDto.id.toString(),
    );
    await _storage.write(
      key: AppConfig.userEmailKey,
      value: userDto.email,
    );
    
    return userDto.toEntity();
  }
  
  @override
  Future<bool> isAuthenticated() async {
    final token = await _storage.read(key: AppConfig.accessTokenKey);
    return token != null && token.isNotEmpty;
  }

  @override
  Future<User> updateProfile({
    String? fullName,
    String? email,
    String? timezone,
    DateTime? birthDate,
    String? gender,
    String? phoneNumber,
  }) async {
    final userDto = await _remoteDataSource.updateMe(
      fullName: fullName,
      email: email,
      timezone: timezone,
      birthDate: birthDate?.toIso8601String().split('T')[0],
      gender: gender,
      phoneNumber: phoneNumber,
    );
    return userDto.toEntity();
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _remoteDataSource.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}
