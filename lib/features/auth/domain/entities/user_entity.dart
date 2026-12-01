import 'package:equatable/equatable.dart';

/// Pure User object used by the domain and UI layers.
/// Extending Equatable lets us compare two UserEntity objects by their values.
class UserEntity extends Equatable {
  final String id;
  final String name;
  final String email;

  const UserEntity({required this.id, required this.name, required this.email});

  @override
  List<Object?> get props => [id, name, email];
}
