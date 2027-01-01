import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';

/// Centered error message with a Retry button and an optional second button.
class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  /// Adds a "Log in again" button that clears the stack and opens login.
  final bool offerLogin;

  const ErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.offerLogin = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text(AppStrings.retry),
            ),
            if (offerLogin)
              TextButton(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                    context, AppRoutes.login, (_) => false),
                child: const Text(AppStrings.logInAgain),
              ),
          ],
        ),
      ),
    );
  }
}
