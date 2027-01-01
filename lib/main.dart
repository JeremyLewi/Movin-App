import 'package:flutter/material.dart';
import 'package:flutter_movie_app/app.dart';
import 'package:flutter_movie_app/core/config/app_config.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_movie_app/providers/auth_provider.dart';
import 'package:flutter_movie_app/providers/detail_provider.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/ui/screens/missing_token_screen.dart';
import 'package:provider/provider.dart';

/// Fungsi utama aplikasi yang menjalankan widget `MyApp`
/// dan mengatur penyediaan state dengan menggunakan `MultiProvider`
/// yang menyediakan beberapa provider untuk aplikasi.
Future<void> main() async {
  // Without a token every TMDB request fails, so explain that instead.
  if (!AppConfig.hasToken) {
    runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MissingTokenScreen(),
    ));
    return;
  }

  WidgetsFlutterBinding.ensureInitialized();
  final hasSession = await AuthProvider.hasSavedSession();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) =>
                AuthProvider()), // Menyediakan provider untuk autentikasi
        ChangeNotifierProvider(
            create: (_) =>
                HomeProvider()), // Menyediakan provider untuk data utama (film)
        ChangeNotifierProvider(
            create: (_) =>
                DetailProvider()), // Menyediakan provider untuk detail film
      ],
      child: MyApp(
        initialRoute: hasSession ? AppRoutes.main : AppRoutes.login,
      ),
    ),
  );
}
