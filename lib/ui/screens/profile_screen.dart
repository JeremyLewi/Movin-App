import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/config/app_config.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/core/theme/color_style.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/services/api_service.dart';
import 'package:flutter_movie_app/ui/widgets/error_view.dart';
import 'package:flutter_movie_app/ui/widgets/movie_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Layar profil pengguna yang menampilkan informasi pengguna,
/// daftar film favorit, dan daftar film yang ada di watchlist.
/// Menggunakan [ApiService] untuk mengambil data terkait akun dan film.
class ProfileScreen extends StatefulWidget {
  /// Replaces the default client, for tests.
  final ApiService? apiService;

  const ProfileScreen({super.key, this.apiService});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ApiService _apiService = widget.apiService ?? ApiService();
  Future<Map<String, dynamic>>? _profileDataFuture;
  late final HomeProvider _homeProvider;
  late int _listsVersion;
  int _latestRequest = 0;

  @override
  void initState() {
    super.initState();
    _homeProvider = context.read<HomeProvider>();
    _listsVersion = _homeProvider.listsVersion;
    _homeProvider.addListener(_onHomeChanged);
    // Mengambil data profil pengguna setelah widget diinisialisasi
    _profileDataFuture = _fetchProfileData();
  }

  @override
  void dispose() {
    _homeProvider.removeListener(_onHomeChanged);
    super.dispose();
  }

  void _onHomeChanged() {
    if (_homeProvider.listsVersion == _listsVersion) return;
    _listsVersion = _homeProvider.listsVersion;
    _refresh();
  }

  /// Reloads without a spinner. Keeps the current content on failure, and
  /// drops the answer if a newer request has started.
  Future<void> _refresh() async {
    final request = ++_latestRequest;
    try {
      final data = await _fetchProfileData();
      if (!mounted || request != _latestRequest) return;
      setState(() {
        _profileDataFuture = SynchronousFuture(data);
      });
    } catch (_) {}
  }

  /// Mengambil data profil pengguna, termasuk detail akun, film favorit, dan film dalam watchlist.
  Future<Map<String, dynamic>> _fetchProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    final sessionId = prefs.getString('session_id');
    final accountId = prefs.getString('account_id');

    if (sessionId == null || accountId == null) {
      return {};
    }

    final listsVersion = _homeProvider.listsVersion;

    // Mengambil detail akun, film favorit, dan film dalam watchlist
    final accountDetails =
        await _apiService.fetchAccountDetailsById(accountId, sessionId);
    final favoriteMovies =
        await _apiService.fetchFavoriteMovies(accountId, sessionId);
    final watchlistMovies =
        await _apiService.fetchWatchlistMovies(accountId, sessionId);

    // Cards read HomeProvider, whose own load may have failed or be pending.
    // A change made during these requests is newer than their answers.
    if (mounted && listsVersion == _homeProvider.listsVersion) {
      _homeProvider.updateLists(favoriteMovies, watchlistMovies);
    }

    return {
      'accountDetails': accountDetails,
      'favoriteMovies': favoriteMovies,
      'watchlistMovies': watchlistMovies,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorStyles.blackColors,
      appBar: AppBar(
        title: const Text(AppStrings.profileTitle),
        backgroundColor: Colors.transparent,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profileDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError ||
              !snapshot.hasData ||
              snapshot.data!.isEmpty) {
            return ErrorView(
              message: AppStrings.errorFetchingProfile,
              onRetry: () => setState(() {
                _latestRequest++;
                _profileDataFuture = _fetchProfileData();
              }),
              offerLogin: true,
            );
          }

          final data = snapshot.data!;
          final accountData =
              data['accountDetails'] as Map<String, dynamic>? ?? {};
          final favoriteMovies = data['favoriteMovies'] as List<dynamic>? ?? [];
          final watchlistMovies =
              data['watchlistMovies'] as List<dynamic>? ?? [];

          // Ambil username dan avatar URL
          final String username = accountData['username'] ?? "N/A";
          String avatarUrl = AppConfig.defaultAvatarUrl;

          // Periksa apakah profile_path tersedia untuk avatar
          if (accountData['avatar_path'] != null) {
            avatarUrl =
                '${AppConfig.imageBaseUrl}${AppConfig.imageSizeSmall}${accountData['avatar_path']}';
          }

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Profil Section
                  CircleAvatar(
                    radius: 60,
                    backgroundColor:
                        Colors.grey[800], // Warna latar belakang saat loading
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: avatarUrl,
                        width:
                            120, // Sesuaikan dengan diameter avatar (radius * 2)
                        height: 120,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 120,
                          height: 120,
                          color: Colors.grey[700], // Placeholder warna abu-abu
                          child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          width: 120,
                          height: 120,
                          color: Colors.black,
                          child: const Icon(Icons.person,
                              color: Colors.white, size: 50),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    username,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Favorite Movies Section
                  _buildSectionTitle(AppStrings.favoriteMoviesTitle),
                  _buildMovieList(favoriteMovies),

                  // Watchlist Movies Section
                  _buildSectionTitle(AppStrings.watchlistMoviesTitle),
                  _buildMovieList(watchlistMovies),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Membuat judul untuk setiap bagian (misalnya: "Film Favorit", "Watchlist").
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  /// Membuat tampilan daftar film (favorit atau watchlist).
  ///
  /// Jika daftar film kosong, menampilkan pesan "No Movies Available".
  /// Jika ada film, menampilkan daftar film menggunakan [MovieCard].
  Widget _buildMovieList(List<dynamic> movies) {
    return movies.isEmpty
        ? const Center(
            child: Text(
              AppStrings.noMoviesAvailable,
              style: TextStyle(color: Colors.white),
            ),
          )
        : SizedBox(
            height: 320,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: movies.length,
              itemBuilder: (context, index) {
                final movie = movies[index];
                final movieId = movie['id'];
                final title = movie['title'] ?? "No Title";
                final releaseDate = movie['release_date'] ?? "";
                final year = releaseDate.length >= 4
                    ? releaseDate.substring(0, 4)
                    : "N/A";
                final posterPath = movie['poster_path'];
                final posterUrl = posterPath != null
                    ? "${AppConfig.imageBaseUrl}${AppConfig.imageSizeSmall}$posterPath"
                    : AppConfig.defaultMoviePoster;
                final rating =
                    (movie['vote_average'] as num?)?.toDouble() ?? 0.0;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: MovieCard(
                    // An open menu must not act on a movie that moved here.
                    key: ValueKey(movieId),
                    movieId: movieId, // ✅ Movie ID dikirim ke MovieCard
                    imageUrl: posterUrl,
                    title: title,
                    year: year,
                    rating: rating,
                    width: 150,
                    height: 225,
                  ),
                );
              },
            ),
          );
  }
}
