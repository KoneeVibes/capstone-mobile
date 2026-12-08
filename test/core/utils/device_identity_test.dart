import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:propertyintelmobileapp/core/utils/device_identity.dart';
import 'package:propertyintelmobileapp/core/utils/error/app_failures.dart';

class MockInstallationIdBackend extends Mock implements InstallationIdBackend {}

void main() {
  late MockInstallationIdBackend backend;
  late DeviceIdentity identity;

  setUp(() {
    backend = MockInstallationIdBackend();
    identity = DeviceIdentity(backend, platform: 'android');
  });

  test('pairs the installation id with the platform', () async {
    when(() => backend.id()).thenAnswer((_) async => 'fid-1');

    final result = await identity.current();

    expect(
      result.valueOrNull,
      const DeviceRegistration(installationId: 'fid-1', platform: 'android'),
    );
  });

  test('a plugin failure or a blank id is a failure, not a throw', () async {
    when(() => backend.id()).thenThrow(Exception('no network'));
    expect(
      (await identity.current()).failureOrNull,
      AppFailures.deviceUnregistered,
    );

    when(() => backend.id()).thenAnswer((_) async => '');
    expect(
      (await identity.current()).failureOrNull,
      AppFailures.deviceUnregistered,
    );
  });
}
