import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:propertyintelmobileapp/core/utils/error/app_failures.dart';
import 'package:propertyintelmobileapp/core/utils/push_messaging.dart';

class MockPushBackend extends Mock implements PushBackend {}

void main() {
  late MockPushBackend backend;
  late PushMessaging push;

  const tapped = PushMessage(data: {'id': 'n-1'});
  const launch = PushMessage(data: {'id': 'n-0'});

  setUp(() {
    backend = MockPushBackend();
    push = PushMessaging(backend);
    when(() => backend.register()).thenAnswer((_) async {});
  });

  group('enable', () {
    test('registers once permission is given', () async {
      when(() => backend.requestPermission()).thenAnswer((_) async => true);

      expect((await push.enable()).isOk, isTrue);
      verify(() => backend.register()).called(1);
    });

    test('a refusal still registers, and comes back as a failure', () async {
      when(() => backend.requestPermission()).thenAnswer((_) async => false);

      expect((await push.enable()).failureOrNull, AppFailures.notificationsOff);
      verify(() => backend.register()).called(1);
    });

    test('a plugin failure is a failure, not a throw', () async {
      when(() => backend.requestPermission()).thenThrow(Exception('channel'));

      expect((await push.enable()).failureOrNull, AppFailures.notificationsOff);
    });
  });

  group('opened', () {
    test('replays the launch push before later taps', () async {
      when(() => backend.launchedWith()).thenAnswer((_) async => launch);
      when(() => backend.opened).thenAnswer((_) => Stream.value(tapped));

      expect(await push.opened.toList(), [launch, tapped]);
    });

    test('carries on when the launch push cannot be read', () async {
      when(() => backend.launchedWith()).thenThrow(Exception('channel'));
      when(() => backend.opened).thenAnswer((_) => Stream.value(tapped));

      expect(await push.opened.toList(), [tapped]);
    });

    test('a stream error never reaches the listener', () async {
      when(() => backend.launchedWith()).thenAnswer((_) async => null);
      when(() => backend.opened).thenAnswer(
        (_) => Stream.fromFutures([
          Future<PushMessage>.error(Exception('channel')),
          Future.value(tapped),
        ]),
      );

      expect(await push.opened.toList(), [tapped]);
    });
  });
}
