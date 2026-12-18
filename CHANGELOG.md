## Unreleased

* Keep Flutter and nativeapi as the only runtime dependencies. Automatically generated identifiers retain their UUID v4 format.
* Simplify the example to use Flutter widgets and show the latest notification callbacks in the window. Remove the tray menu and window controls.

* Use nativeapi for macOS, Windows and Linux. Remove the platform plugins and the Linux libnotify dependency.
* Preserve the Dart notification and listener APIs. Support silent notifications, multiple action buttons and system dismissal reasons where available.
* Require Dart 3.14 and Flutter 3.50. macOS requests notification permission on first use. Setup and delivery failures now complete the returned Future with an error.

## 0.1.6

* Updates minimum supported SDK version to Flutter 3.3/Dart 3.0.
* Fixed deprecations and dependencies version #27

## 0.1.5

* [windows] Add setup method for initialization and removed setAppName method #16 #14 #9 #7

## 0.1.4

* [linux] Fixed build failed with error. #8

## 0.1.3

* [windows] Fix auto-create shortcut #5
* [windows] Add closeReason in onLocalNotificationClose event #6

## 0.1.2

* Implemented `close` method.
* Implemented `destroy` method.
* `LocalNotification` Add `onShow` event.
* `LocalNotification` Add `onClose` event.
* `LocalNotification` Add `onClick` event.
* `LocalNotification` Add `onClickAction` event.

## 0.1.1

* [macos] Support macOS < 10.15 #4

## 0.1.0

* First release.
