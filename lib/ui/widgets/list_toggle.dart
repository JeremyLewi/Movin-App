import 'package:flutter/material.dart';

/// Shows [failureMessage] in a SnackBar if [toggle] fails.
Future<void> reportToggle(
    BuildContext context, Future<bool> toggle, String failureMessage) async {
  // Captured now: the widget may be gone when the request ends.
  final messenger = ScaffoldMessenger.of(context);
  if (await toggle || !messenger.mounted) return;
  messenger.showSnackBar(SnackBar(
    content: Text(failureMessage),
    backgroundColor: Colors.red,
  ));
}
