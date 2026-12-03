import 'package:flutter/widgets.dart';

import 'feedback_service.dart';

/// Provides a [FeedbackService] to the subtree (dependency injection, no singleton).
///
/// Components that play sound or haptics look the service up here unless one is
/// passed explicitly. With no scope above them, they stay silent.
class PpFeedbackScope extends InheritedWidget {
  const PpFeedbackScope(
      {super.key, required this.service, required super.child});

  final FeedbackService service;

  static FeedbackService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PpFeedbackScope>()?.service;

  @override
  bool updateShouldNotify(covariant PpFeedbackScope oldWidget) =>
      service != oldWidget.service;
}
