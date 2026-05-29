// Authentication remote data source.
import '../../../../core/network/api_client.dart';
import '../models/user_dto.dart';


class AuthRemoteDataSource {
  final ApiClient _apiClient;
  
  AuthRemoteDataSource(this._apiClient);
  
  Future<TokenResponseDto> register({
    required String fullName,
    required String email,
    required String password,
    String timezone = 'UTC',
  }) async {
    await _apiClient.post(
      '/auth/register',
      data: {
        'full_name': fullName,
        'email': email,
        'password': password,
        'timezone': timezone,
      },
    );
    
    // First register, then login to get tokens
    final loginResponse = await login(email: email, password: password);
    return loginResponse;
  }
  
  Future<TokenResponseDto> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      '/auth/login',
      data: {
        'email': email,
        'password': password,
      },
    );
    
    return TokenResponseDto.fromJson(response.data);
  }
  
  Future<UserDto> getCurrentUser() async {
    final response = await _apiClient.get('/auth/me');
    return UserDto.fromJson(response.data);
  }
  
  Future<void> logout() async {
    await _apiClient.post('/auth/logout');
  }

  Future<UserDto> updateMe({
    String? fullName,
    String? email,
    String? timezone,
    String? birthDate,
    String? gender,
    String? phoneNumber,
  }) async {
    final Map<String, dynamic> data = {};
    if (fullName != null) data['full_name'] = fullName;
    if (email != null) data['email'] = email;
    if (timezone != null) data['timezone'] = timezone;
    if (birthDate != null) data['birth_date'] = birthDate;
    if (gender != null) data['gender'] = gender;
    if (phoneNumber != null) data['phone_number'] = phoneNumber;
    
    final response = await _apiClient.put('/auth/profile', data: data);
    return UserDto.fromJson(response.data);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _apiClient.post(
      '/auth/change-password',
      data: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
  }
}
