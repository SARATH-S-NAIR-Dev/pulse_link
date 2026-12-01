/// Data we send to the API when logging in.
class LoginRequestModel {
  final String email;
  final String password;

  const LoginRequestModel({required this.email, required this.password});

  /// Converts this Dart object into a JSON Map so Dio can send it.
  Map<String, dynamic> toJson() {
    return {'email': email, 'password': password};
  }
}
