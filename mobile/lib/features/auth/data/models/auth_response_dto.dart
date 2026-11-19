import 'user_dto.dart';

/// DTO pembungkus respons login dan verifikasi OTP ({data: {token, user}}).
class AuthResponseDto {
  final String token;
  final UserDto user;

  const AuthResponseDto({
    required this.token,
    required this.user,
  });

  factory AuthResponseDto.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    return AuthResponseDto(
      token: data['token'] as String,
      user: UserDto.fromJson(data['user'] as Map<String, dynamic>),
    );
  }
}
