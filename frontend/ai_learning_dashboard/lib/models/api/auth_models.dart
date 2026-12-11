import 'api_json.dart';

class AuthUserModel {
  const AuthUserModel({
    required this.id,
    required this.email,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String email;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'email': email,
    'is_active': isActive,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory AuthUserModel.fromJson(JsonMap json) {
    final isActive = json['is_active'];
    if (isActive is! bool) {
      throw const FormatException('Expected a boolean in "is_active".');
    }
    return AuthUserModel(
      id: readJsonInt(json, 'id'),
      email: readJsonString(json, 'email'),
      isActive: isActive,
      createdAt: readJsonDateTime(json, 'created_at'),
      updatedAt: readJsonDateTime(json, 'updated_at'),
    );
  }
}

class AccessTokenResponseModel {
  const AccessTokenResponseModel({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
    required this.user,
  });

  final String accessToken;
  final String tokenType;
  final int expiresIn;
  final AuthUserModel user;

  factory AccessTokenResponseModel.fromJson(JsonMap json) {
    return AccessTokenResponseModel(
      accessToken: readJsonString(json, 'access_token'),
      tokenType: readJsonString(json, 'token_type'),
      expiresIn: readJsonInt(json, 'expires_in'),
      user: AuthUserModel.fromJson(
        requireJsonMap(json['user'], context: 'user'),
      ),
    );
  }
}
