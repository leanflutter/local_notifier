import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:nativeapi/nativeapi.dart' as native;

class _Manager implements native.NotificationManager {
  late FutureOr<void> Function(native.NotificationEvent) send;
  int registrations = 0;
  bool accept = true;
  native.NotificationShortcutPolicy? policy;
  List<Object> request = [];
  final removed = <String>[];

  @override
  int addListener(FutureOr<void> Function(native.NotificationEvent) callback) {
    send = callback;
    return ++registrations;
  }

  @override
  bool initializeForApp(
    String appName,
    native.NotificationShortcutPolicy shortcutPolicy,
  ) {
    policy = shortcutPolicy;
    return accept;
  }

  @override
  bool showLocal(
    String tag,
    String title,
    String subtitle,
    String message,
    bool isSilent,
    List<String> actions,
  ) {
    request = [tag, title, subtitle, message, isSilent, actions];
    return accept;
  }

  @override
  bool remove(String tag) {
    removed.add(tag);
    return accept;
  }

  @override
  String getLastError() => 'service unavailable';

  @override
  bool removeListener(int listenerId) => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Manager manager;
  late LocalNotifier notifier;
  late LocalNotification item;
  const tag = '中文 +&';
  final calls = <Object>[];

  setUp(() async {
    calls.clear();
    manager = _Manager();
    notifier = LocalNotifier.forTesting(manager);
    await notifier.setup(appName: 'Demo');
    item =
        LocalNotification(
            identifier: tag,
            title: 'title',
            subtitle: 'subtitle',
            body: 'message',
            silent: true,
            actions: [
              LocalNotificationAction(text: 'Yes'),
              LocalNotificationAction(text: 'No'),
            ],
          )
          ..onShow = (() => calls.add('show'))
          ..onClick = (() => calls.add('click'))
          ..onClickAction = calls.add
          ..onClose = calls.add;
    notifier.addListener(item);
  });

  tearDown(() => localNotifier.removeListener(item));

  test('generated identifiers are distinct UUID v4 strings and round-trip', () {
    final first = LocalNotification(title: 'same title');
    final second = LocalNotification(title: first.title);
    final restored = LocalNotification.fromJson(first.toJson());
    for (final notification in [first, second, restored]) {
      addTearDown(() => localNotifier.removeListener(notification));
    }
    expect(
      first.identifier,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(second.identifier, isNot(first.identifier));
    expect(restored.identifier, first.identifier);
    expect(item.identifier, tag);
  });

  test('native binding rejects delivery before initialization', () {
    // Exercise the real build hook, FFI string list and error path without
    // creating a shortcut, requesting permission or posting a banner.
    const api = native.NotificationManager.instance;
    expect(
      api.showLocal(tag, 'title', 'subtitle', 'message', true, ['Yes', 'No']),
      isFalse,
    );
    expect(api.getLastError(), isNotEmpty);
  });

  test('setup is idempotent and preserves Windows shortcut policies', () async {
    for (final policy in ShortcutPolicy.values) {
      await notifier.setup(appName: 'Demo', shortcutPolicy: policy);
      expect(manager.policy?.name, policy.name);
    }
    expect(manager.registrations, 1);
  });

  test(
    'forwards fields and routes encoded identifiers, actions and dismissal',
    () async {
      final shown = notifier.notify(item);
      expect(manager.request, [
        tag,
        'title',
        'subtitle',
        'message',
        true,
        ['Yes', 'No'],
      ]);
      manager.send(const native.NotificationShownEvent(tag: tag));
      await shown;
      for (final action in [
        'open',
        'button',
        'button&index=1',
        'button&index=2',
      ]) {
        manager.send(
          native.NotificationActivatedEvent(
            argument: 'tag=${Uri.encodeComponent(tag)}&action=$action',
          ),
        );
      }
      manager.send(
        const native.NotificationClosedEvent(
          tag: tag,
          reason: native.NotificationCloseReason.userCanceled,
        ),
      );
      expect(calls, [
        'show',
        'click',
        0,
        1,
        LocalNotificationCloseReason.userCanceled,
      ]);
    },
  );

  test('close cancels a pending show and destroy drops late events', () async {
    final first = notifier.notify(item);
    await notifier.close(item);
    await first;
    final second = notifier.notify(item);
    manager.send(
      const native.NotificationClosedEvent(
        tag: tag,
        reason: native.NotificationCloseReason.unknown,
      ),
    );
    manager.send(const native.NotificationShownEvent(tag: tag));
    await second;
    await notifier.destroy(item);
    manager.send(const native.NotificationShownEvent(tag: tag));
    expect(notifier.hasListeners, isFalse);
    expect(manager.removed, [tag, tag]);
    expect(calls, [
      LocalNotificationCloseReason.unknown,
      'show',
      LocalNotificationCloseReason.unknown,
    ]);
  });

  test(
    'same identifier replaces callbacks and stale destroy cannot close it',
    () async {
      final first = notifier.notify(item);
      final next = LocalNotification.fromJson(item.toJson())
        ..onShow = () => calls.add('new');
      addTearDown(() => localNotifier.removeListener(next));
      notifier.addListener(next);
      final second = notifier.notify(next);
      await first;
      await notifier.destroy(item);
      manager.send(const native.NotificationShownEvent(tag: tag));
      await second;
      expect(calls, ['new']);
      expect(manager.removed, isEmpty);
    },
  );

  test(
    'synchronous errors and asynchronous permission denial reach callers',
    () async {
      manager.accept = false;
      await expectLater(notifier.notify(item), throwsStateError);
      manager.accept = true;
      final shown = notifier.notify(item);
      manager.send(
        const native.NotificationFailedEvent(tag: tag, message: 'denied'),
      );
      await expectLater(
        shown,
        throwsA(
          isA<StateError>().having((e) => e.message, 'message', 'denied'),
        ),
      );
      expect(calls, isEmpty);
    },
  );
}
