// User entity model.


class User {
  final int id;
  final String fullName;
  final String email;
  final String timezone;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? birthDate;
  final String? gender;
  final String? phoneNumber;
  
  const User({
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
}
