import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/providers/auth_provider.dart';

/// Returns true with a saved login. Otherwise invites the user to log in and
/// returns false.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (await AuthProvider.hasSavedSession()) return true;
  if (!context.mounted) return false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text(AppStrings.loginRequiredTitle),
      content: const Text(AppStrings.loginRequiredMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text(AppStrings.notNow),
        ),
        // Uses the dialog's context: the caller's may be gone by now.
        TextButton(
          onPressed: () =>
              Navigator.popAndPushNamed(dialogContext, AppRoutes.login),
          child: const Text(AppStrings.logIn),
        ),
      ],
    ),
  );
  return false;
}
