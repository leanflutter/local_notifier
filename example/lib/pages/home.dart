import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:local_notifier/local_notifier.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _notifications = <LocalNotification>[];
  final _events = <String>[];
  int _nextId = 0;

  @override
  void initState() {
    super.initState();
    _addNotification();
  }

  void _addNotification() {
    final first = _nextId == 0;
    final notification = LocalNotification(
      identifier: first ? '_exampleNotification' : null,
      title: first ? 'example' : 'example - $_nextId',
      subtitle: first ? null : 'local_notifier_example',
      body: 'hello flutter!',
      actions: [
        LocalNotificationAction(text: 'Yes'),
        LocalNotificationAction(text: 'No'),
      ],
    );
    _nextId++;
    final id = notification.identifier;
    notification.onShow = () => _log('onShow $id');
    notification.onClick = () => _log('onClick $id');
    notification.onClickAction = (index) => _log('onClickAction $id - $index');
    notification.onClose = (reason) => _log('onClose $id - $reason');
    _notifications.add(notification);
  }

  void _log(String message) {
    if (kDebugMode) debugPrint(message);
    if (!mounted) return;
    setState(() {
      _events.insert(0, message);
      if (_events.length > 3) _events.removeLast();
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      _log(error.toString());
    }
  }

  @override
  void dispose() {
    for (final notification in _notifications) {
      notification.onClose = null;
      unawaited(notification.destroy());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xfff6f7fb),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              const Text(
                'Local notifications',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              _Button('New notification', () => setState(_addNotification)),
            ],
          ),
          const SizedBox(height: 16),
          for (final message in _events) Text(message),
          for (final notification in _notifications)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xffffffff),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    notification.identifier,
                    style: const TextStyle(color: Color(0xff616a7d)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _Button('show', () => _run(notification.show)),
                      _Button('close', () => _run(notification.close)),
                      _Button(
                        'destroy',
                        () => _run(() async {
                          await notification.destroy();
                          if (mounted) {
                            setState(() => _notifications.remove(notification));
                          }
                        }),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Button extends StatefulWidget {
  const _Button(this.label, this.onPressed);

  final String label;
  final VoidCallback onPressed;

  @override
  State<_Button> createState() => _ButtonState();
}

class _ButtonState extends State<_Button> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      onShowHoverHighlight: (value) => setState(() => _hovered = value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => widget.onPressed(),
        ),
      },
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: widget.onPressed,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: _focused || _hovered
                  ? const Color(0xff2146b5)
                  : const Color(0xff315ad4),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              widget.label,
              style: const TextStyle(color: Color(0xffffffff)),
            ),
          ),
        ),
      ),
    );
  }
}
