import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:local_notifier/src/local_notification.dart';
import 'package:local_notifier/src/local_notification_close_reason.dart';
import 'package:local_notifier/src/local_notification_listener.dart';
import 'package:local_notifier/src/shortcut_policy.dart';
import 'package:nativeapi/nativeapi.dart' as native;

class LocalNotifier {
  LocalNotifier._(this._manager);

  @visibleForTesting
  LocalNotifier.forTesting(native.NotificationManager manager)
    : this._(manager);

  /// The shared instance backed by the system notification service.
  static final LocalNotifier instance = LocalNotifier._(
    native.NotificationManager.instance,
  );

  final native.NotificationManager _manager;
  final _listeners = ObserverList<LocalNotificationListener>();
  final _notifications = <String, LocalNotification>{};
  final _pending = <String, Completer<void>>{};
  int? _listenerId;

  List<LocalNotificationListener> get listeners => _listeners.toList();

  bool get hasListeners => _listeners.isNotEmpty;

  void addListener(LocalNotificationListener listener) {
    _listeners.add(listener);
  }

  void removeListener(LocalNotificationListener listener) {
    _listeners.remove(listener);
  }

  void _dispatch(
    LocalNotification notification,
    void Function(LocalNotificationListener) send,
  ) {
    for (final listener in listeners) {
      if (!_listeners.contains(listener)) continue;
      // Reusing an identifier replaces the old object's callbacks too.
      if (listener is LocalNotification && !identical(listener, notification)) {
        continue;
      }
      send(listener);
    }
  }

  void _onEvent(native.NotificationEvent event) {
    switch (event) {
      case native.NotificationShownEvent(:final tag):
        final notification = _notifications[tag];
        if (notification == null || tag == null) return;
        final pending = _pending.remove(tag);
        if (pending == null) return;
        pending.complete();
        _dispatch(notification, (l) => l.onLocalNotificationShow(notification));
      case native.NotificationClosedEvent(:final tag, :final reason):
        final notification = _notifications[tag];
        if (notification == null || tag == null) return;
        // A programmatic close is dispatched synchronously below. Its native
        // acknowledgement may arrive while a new show is waiting for permission.
        if (reason == native.NotificationCloseReason.unknown &&
            _pending.containsKey(tag)) {
          return;
        }
        // A Windows banner that timed out is still clickable in Action Center.
        if (reason != native.NotificationCloseReason.timedOut ||
            !Platform.isWindows) {
          _notifications.remove(tag);
        }
        _pending.remove(tag)?.complete();
        final closeReason = LocalNotificationCloseReason.values.byName(
          reason.name,
        );
        _dispatch(
          notification,
          (l) => l.onLocalNotificationClose(notification, closeReason),
        );
      case native.NotificationFailedEvent(:final tag, :final message):
        if (tag == null || _notifications.remove(tag) == null) return;
        final error = StateError(message ?? 'Notification delivery failed');
        final pending = _pending.remove(tag);
        if (pending != null) {
          pending.completeError(error);
        } else {
          FlutterError.reportError(FlutterErrorDetails(exception: error));
        }
      case native.NotificationActivatedEvent(:final argument):
        if (argument == null) return;
        final Map<String, String> fields;
        try {
          fields = Uri.splitQueryString(argument);
        } on FormatException {
          return;
        }
        final notification = _notifications[fields['tag']];
        if (notification == null) return;
        if (fields['action'] == 'open') {
          _dispatch(
            notification,
            (l) => l.onLocalNotificationClick(notification),
          );
        } else if (fields['action'] == 'button') {
          final index = int.tryParse(fields['index'] ?? '0');
          if (index == null ||
              index < 0 ||
              index >= (notification.actions?.length ?? 0)) {
            return;
          }
          _dispatch(
            notification,
            (l) => l.onLocalNotificationClickAction(notification, index),
          );
        }
    }
  }

  StateError _failure() =>
      StateError(_manager.getLastError() ?? 'Notification operation failed');

  Future<void> setup({
    required String appName,
    ShortcutPolicy shortcutPolicy = ShortcutPolicy.requireCreate,
  }) async {
    final policy = native.NotificationShortcutPolicy.values.byName(
      shortcutPolicy.name,
    );
    final id = _listenerId ?? _manager.addListener(_onEvent);
    if (id == 0) {
      throw StateError('Could not register the notification listener');
    }
    if (!_manager.initializeForApp(appName, policy)) {
      if (_listenerId == null) _manager.removeListener(id);
      throw _failure();
    }
    _listenerId = id;
  }

  /// Completes when the system accepts the notification, or it is superseded.
  Future<void> notify(LocalNotification notification) async {
    if (_listenerId == null) {
      if (!Platform.isMacOS) {
        throw StateError(
          'Call localNotifier.setup before sending notifications',
        );
      }
      await setup(appName: '');
    }
    final tag = notification.identifier;
    final actions =
        notification.actions?.map((a) => a.text ?? '').toList() ?? <String>[];
    if (!_manager.showLocal(
      tag,
      notification.title,
      notification.subtitle ?? '',
      notification.body ?? '',
      notification.silent,
      actions,
    )) {
      throw _failure();
    }
    _notifications[tag] = notification;
    _pending.remove(tag)?.complete();
    final result = _pending[tag] = Completer<void>();
    return result.future;
  }

  /// Closes an active notification. Closing an absent notification is harmless.
  Future<void> close(LocalNotification notification) async {
    final tag = notification.identifier;
    if (!identical(_notifications[tag], notification)) return;
    if (!_manager.remove(tag)) throw _failure();
    _notifications.remove(tag);
    _pending.remove(tag)?.complete();
    _dispatch(
      notification,
      (l) => l.onLocalNotificationClose(
        notification,
        LocalNotificationCloseReason.unknown,
      ),
    );
  }

  /// Closes the notification and detaches its callbacks.
  Future<void> destroy(LocalNotification notification) async {
    await close(notification);
    removeListener(notification);
  }
}

final localNotifier = LocalNotifier.instance;
