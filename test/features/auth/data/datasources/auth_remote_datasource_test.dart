import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:propertyintelmobileapp/core/network/api_client.dart';
import 'package:propertyintelmobileapp/core/network/api_endpoints.dart';
import 'package:propertyintelmobileapp/core/network/api_response.dart';
import 'package:propertyintelmobileapp/core/session/staff_role.dart';
import 'package:propertyintelmobileapp/core/utils/device_identity.dart';
import 'package:propertyintelmobileapp/core/utils/error/app_failures.dart';
import 'package:propertyintelmobileapp/features/auth/data/datasources/auth_remote_datasource.dart';

class MockApiClient extends Mock implements ApiClient {}

class MockInstallationIdBackend extends Mock implements InstallationIdBackend {}

void main() {
  late MockApiClient client;
  late MockInstallationIdBackend installations;
  late AuthRemoteDataSourceImpl source;

  setUp(() {
    client = MockApiClient();
    installations = MockInstallationIdBackend();
    when(() => installations.id()).thenAnswer((_) async => 'fid-1');
    source = AuthRemoteDataSourceImpl(
      client,
      DeviceIdentity(installations, platform: 'ios'),
    );
  });

  void stubPost(Map<String, dynamic> body) {
    when(
      () => client.post<Object?>(any(), data: any(named: 'data')),
    ).thenAnswer((_) async => ApiResponse<Object?>.fromJson(body));
  }

  group('signIn', () {
    test('reads the token from the top of the envelope', () async {
      stubPost({'status': 'success', 'token': 'jwt'});

      final token = await source.signIn(email: 'a@b.co', password: 'pw');

      expect(token, 'jwt');
      verify(
        () => client.post<Object?>(
          ApiEndpoints.signIn,
          data: {
            'email': 'a@b.co',
            'password': 'pw',
            'firebaseInstallationId': 'fid-1',
            'platform': 'ios',
          },
        ),
      ).called(1);
    });

    test('without an installation id, never reaches the API', () async {
      when(() => installations.id()).thenThrow(Exception('offline'));

      await expectLater(
        source.signIn(email: 'a@b.co', password: 'pw'),
        throwsA(AppFailures.deviceUnregistered),
      );
      verifyNever(() => client.post<Object?>(any(), data: any(named: 'data')));
    });

    test('fails rather than storing an empty session', () async {
      stubPost({'status': 'success'});

      expect(
        () => source.signIn(email: 'a@b.co', password: 'pw'),
        throwsFormatException,
      );
    });
  });

  test('sign-out names the installation it deactivates', () async {
    stubPost({'status': 'success', 'message': 'Logged out successfully'});

    await source.signOut();

    verify(
      () => client.post<Object?>(
        ApiEndpoints.signOut,
        data: {'firebaseInstallationId': 'fid-1'},
      ),
    ).called(1);
  });

  test('both code checks go to verify-otp', () async {
    stubPost({'status': 'success', 'message': 'OTP is successfully verified'});

    await source.resetPassword(email: 'a@b.co', otp: '1', password: 'pw');

    final body =
        verify(
              () => client.post<Object?>(
                ApiEndpoints.verifyOtp,
                data: captureAny(named: 'data'),
              ),
            ).captured.single
            as Map<String, dynamic>;
    expect(body['otpType'], 'password-reset');
  });

  group('fetchStaffRole', () {
    void stubStaff(Map<String, dynamic> data) {
      when(
        () => client.get<StaffRole>(
          any(),
          headers: any(named: 'headers'),
          decoder: any(named: 'decoder'),
        ),
      ).thenAnswer((invocation) async {
        final decoder =
            invocation.namedArguments[#decoder] as StaffRole Function(Object?);
        return ApiResponse<StaffRole>.fromJson({
          'status': 'success',
          'data': data,
        }, decoder: decoder);
      });
    }

    test(
      'reads the role from their own record, with the given token',
      () async {
        // Trimmed from the live response for a super-admin, 6 Oct 2026.
        stubStaff({'id': 'staff-1', 'type': 'staff', 'role': 'super-admin'});

        final role = await source.fetchStaffRole(
          userId: 'staff-1',
          token: 'jwt',
        );

        expect(role, StaffRole.superAdmin);
        verify(
          () => client.get<StaffRole>(
            ApiEndpoints.staffById('staff-1'),
            headers: {'Authorization': 'Bearer jwt'},
            decoder: any(named: 'decoder'),
          ),
        ).called(1);
      },
    );

    test('an unrecognised role grants nothing', () async {
      stubStaff({'id': 'staff-1', 'role': 'auditor'});

      final role = await source.fetchStaffRole(userId: 'staff-1', token: 'jwt');

      expect(role, StaffRole.unknown);
    });
  });
}
