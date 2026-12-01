import '../../domain/entities/user_entity.dart';

/// UserModel IS a UserEntity, plus it knows how to convert from/to JSON.
class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.name,
    required super.email,
  });

  /// Builds a UserModel from the API's JSON response.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '') as String,
      email: (json['email'] ?? '') as String,
    );
  }
}
