import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/core/theme/color_style.dart';
import 'package:flutter_movie_app/core/theme/text_style.dart';
import 'package:flutter_movie_app/providers/auth_provider.dart';
import 'package:provider/provider.dart';

/// Layar login untuk aplikasi yang memungkinkan pengguna untuk login menggunakan
/// TMDB API. Layar ini menampilkan pesan sambutan, deskripsi login, dan tombol
/// untuk melakukan autentikasi melalui TMDB.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;

  /// Leaves for browsing without an account.
  Future<void> _continueAsGuest(AuthProvider authProvider) async {
    // An expired login must not break guest browsing.
    await authProvider.clearSavedSession();
    // Not current after a second tap has already left.
    if (!mounted || !ModalRoute.of(context)!.isCurrent) return;

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.main);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    return Scaffold(
      backgroundColor: ColorStyles.blackColors,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Menampilkan logo aplikasi
              Image.asset(
                AppStrings.logo,
                height: 80,
              ),
              const SizedBox(height: 20),

              // Menampilkan pesan sambutan
              const Text(
                AppStrings.welcomeMessage,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              // Menampilkan deskripsi login
              const Text(
                AppStrings.loginDescription,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              // Menampilkan indikator loading atau tombol login
              _isLoading
                  ? const CircularProgressIndicator(
                      color:
                          Colors.deepPurple) // Jika loading, tampilkan spinner
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 32,
                        ),
                        backgroundColor: Colors.deepPurple,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: () async {
                        // Kept so a login that finishes after the screen was
                        // left still opens a fresh main screen.
                        final navigator = Navigator.of(context);

                        // Mengubah status loading saat tombol ditekan
                        setState(() {
                          _isLoading = true;
                        });

                        // Memanggil fungsi autentikasi
                        bool success = await authProvider
                            .createRequestTokenAndAuthenticate();

                        if (success) {
                          // Login may sit on top of other screens: drop them.
                          if (navigator.mounted) {
                            navigator.pushNamedAndRemoveUntil(
                                AppRoutes.main, (_) => false);
                          }
                          return;
                        }
                        if (!context.mounted) return;

                        // Jika gagal, tampilkan pesan kesalahan
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(AppStrings.authFailedMessage),
                            backgroundColor: Colors.red,
                          ),
                        );

                        // Mengubah status loading setelah autentikasi selesai
                        setState(() {
                          _isLoading = false;
                        });
                      },
                      child: Text(
                        AppStrings.loginButton,
                        style: TextStyles.titleTextSmall.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
              if (!_isLoading) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => _continueAsGuest(authProvider),
                  child: const Text(
                    AppStrings.continueAsGuest,
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
