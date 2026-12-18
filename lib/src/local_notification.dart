import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:local_notifier/src/local_notification_action.dart';
import 'package:local_notifier/src/local_notification_close_reason.dart';
import 'package:local_notifier/src/local_notification_listener.dart';
import 'package:local_notifier/src/local_notifier.dart';

class LocalNotification with LocalNotificationListener {
  LocalNotification({
    String? identifier,
    required this.title,
    this.subtitle,
    this.body,
    this.silent = false,
    this.actions,
  }) : identifier = identifier ?? _newIdentifier() {
    localNotifier.addListener(this);
  }

  factory LocalNotification.fromJson(Map<String, dynamic> json) {
    List<LocalNotificationAction>? actions;

    if (json['actions'] != null) {
      Iterable<dynamic> l = json['actions'] as List;
      actions = l
          .map(
            (item) =>
                LocalNotificationAction.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    }

    return LocalNotification(
      identifier: json['identifier'] as String?,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String?,
      body: json['body'] as String?,
      silent: json['silent'] as bool,
      actions: actions,
    );
  }

  String identifier;

  static final _random = Random.secure();

  // Preserve the UUID v4 format used by persisted notifications.
  static String _newIdentifier() {
    final bytes = List.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final id = StringBuffer();
    for (var i = 0; i < bytes.length; i++) {
      if (i == 4 || i == 6 || i == 8 || i == 10) id.write('-');
      id.write(bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return id.toString();
  }

  /// Representing the title of the notification.
  String title;

  /// Representing the subtitle of the notification.
  String? subtitle;

  /// Representing the body of the notification.
  String? body;

  /// Representing whether the notification is silent.
  bool silent;

  /// Representing the actions of the notification.
  List<LocalNotificationAction>? actions;

  VoidCallback? onShow;
  ValueChanged<LocalNotificationCloseReason>? onClose;
  VoidCallback? onClick;
  ValueChanged<int>? onClickAction;

  Map<String, dynamic> toJson() {
    return {
      'identifier': identifier,
      'title': title,
      'subtitle': subtitle ?? '',
      'body': body ?? '',
      'silent': silent,
      'actions': (actions ?? []).map((e) => e.toJson()).toList(),
    }..removeWhere((key, value) => value == null);
  }

  /// Immediately shows the notification to the user
  Future<void> show() {
    return localNotifier.notify(this);
  }

  /// Closes the notification immediately.
  Future<void> close() {
    return localNotifier.close(this);
  }

  /// Destroys the notification immediately.
  Future<void> destroy() {
    return localNotifier.destroy(this);
  }

  @override
  void onLocalNotificationShow(LocalNotification notification) {
    if (identifier != notification.identifier || onShow == null) {
      return;
    }
    onShow!();
  }

  @override
  void onLocalNotificationClose(
    LocalNotification notification,
    LocalNotificationCloseReason closeReason,
  ) {
    if (identifier != notification.identifier || onClose == null) {
      return;
    }
    onClose!(closeReason);
  }

  @override
  void onLocalNotificationClick(LocalNotification notification) {
    if (identifier != notification.identifier || onClick == null) {
      return;
    }
    onClick!();
  }

  @override
  void onLocalNotificationClickAction(
    LocalNotification notification,
    int actionIndex,
  ) {
    if (identifier != notification.identifier || onClickAction == null) {
      return;
    }
    onClickAction!(actionIndex);
  }
}
