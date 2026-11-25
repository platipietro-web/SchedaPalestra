import 'package:flutter/widgets.dart';

import 'data/app_state.dart';
import 'data/settings.dart';
import 'services/file_transfer.dart';
import 'services/notifications.dart';
import 'services/pro.dart';
import 'services/rest_timer.dart';

/// Rende disponibili stato e servizi a tutte le schermate.
/// Non ricostruisce nulla da solo: chi deve aggiornarsi usa
/// `ListenableBuilder` su [state] o [rest].
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.state,
    required this.rest,
    required this.notifications,
    required this.pro,
    required this.settings,
    this.files = const FileTransfer(),
    required super.child,
  });

  final AppState state;
  final RestTimer rest;
  final ProStore pro;
  final AppSettings settings;
  final RestNotifications? notifications;
  final FileTransfer files;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      state != oldWidget.state ||
      rest != oldWidget.rest ||
      pro != oldWidget.pro ||
      settings != oldWidget.settings;
}
