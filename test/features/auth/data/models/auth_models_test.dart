// ============================================================================
// TEST TYPE: UNIT TEST (Data / Models)
// Tests JSON conversion (toJson / fromJson) for auth request & response models.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_link/features/auth/data/models/login_request_model.dart';
import 'package:pulse_link/features/auth/data/models/login_response_model.dart';
import 'package:pulse_link/features/auth/data/models/user_model.dart';
import 'package:pulse_link/features/auth/domain/entities/user_entity.dart';

void main() {
  group('Auth Models', () {
    test('LoginRequestModel.toJson serializes email and password', () {
      const model = LoginRequestModel(
        email: 'user@example.com',
        password: 'secret',
      );

      expect(model.toJson(), {
        'email': 'user@example.com',
        'password': 'secret',
      });
    });

    test('UserModel.fromJson parses user and is a UserEntity', () {
      final json = {
        'id': 42,
        'name': 'Jane Doe',
        'email': 'jane@example.com',
      };

      final result = UserModel.fromJson(json);

      expect(result, isA<UserEntity>());
      expect(result.id, '42');
      expect(result.name, 'Jane Doe');
      expect(result.email, 'jane@example.com');
    });

    test('LoginResponseModel.fromJson parses tokens and nested user', () {
      final json = {
        'access_token': 'acc_token',
        'refresh_token': 'ref_token',
        'user': {
          'id': '1',
          'name': 'Jane Doe',
          'email': 'jane@example.com',
        },
      };

      final result = LoginResponseModel.fromJson(json);

      expect(result.accessToken, 'acc_token');
      expect(result.refreshToken, 'ref_token');
      expect(result.user.email, 'jane@example.com');
    });
  });
}
