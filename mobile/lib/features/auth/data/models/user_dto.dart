// User DTO for API communication.
import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/user.dart';

part 'user_dto.g.dart';


@JsonSerializable()
class UserDto {
  final int id;
  @JsonKey(name: 'full_name')
  final String fullName;
  final String email;
  final String timezone;
  @JsonKey(name: 'is_active')
  final bool isActive;
  @JsonKey(name: 'created_at')
  final String createdAt;
  @JsonKey(name: 'birth_date')
  final String? birthDate;
  final String? gender;
  @JsonKey(name: 'phone_number')
  final String? phoneNumber;
  
  const UserDto({
    required this.id,
    required this.fullName,
    required this.email,
    required this.timezone,
    required this.isActive,
    required this.createdAt,
    this.birthDate,
    this.gender,
    this.phoneNumber,
  });
  
  factory UserDto.fromJson(Map<String, dynamic> json) => _$UserDtoFromJson(json);
  Map<String, dynamic> toJson() => _$UserDtoToJson(this);
  
  User toEntity() {
    return User(
      id: id,
      fullName: fullName,
      email: email,
      timezone: timezone,
      isActive: isActive,
      createdAt: DateTime.parse(createdAt),
      birthDate: birthDate != null ? DateTime.parse(birthDate!) : null,
      gender: gender,
      phoneNumber: phoneNumber,
    );
  }
}


@JsonSerializable()
class TokenResponseDto {
  @JsonKey(name: 'access_token')
  final String accessToken;
  @JsonKey(name: 'refresh_token')
  final String refreshToken;
  @JsonKey(name: 'token_type')
  final String tokenType;
  
  const TokenResponseDto({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
  });
  
  factory TokenResponseDto.fromJson(Map<String, dynamic> json) =>
      _$TokenResponseDtoFromJson(json);
  Map<String, dynamic> toJson() => _$TokenResponseDtoToJson(this);
}
