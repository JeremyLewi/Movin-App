import 'package:flutter/material.dart';
import 'package:flutter_movie_app/models/now_playing_model.dart';
import 'package:flutter_movie_app/models/popular_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';

/// Kelas `HomeProvider` mengelola state untuk film-film yang sedang tayang (Now Playing),
/// film populer, serta daftar film favorit dan watchlist pengguna. Kelas ini juga mengelola status
/// pemuatan data dan melakukan pemanggilan API untuk memperbarui daftar film yang relevan.
class HomeProvider with ChangeNotifier {
  final ApiService _apiService;

  HomeProvider({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  List<NowPlayingResult> _nowPlayingMovies = [];
  List<PopularResult> _popularMovies = [];
  List<dynamic> _favoriteMovies = [];
  List<dynamic> _watchlistMovies = [];
  bool _isLoading = false;
  bool _hasError = false;
  int _listsVersion = 0;
  final _pendingChanges = <(String, int)>{};

  /// Mendapatkan daftar film yang sedang tayang.
  ///
  /// Mengembalikan daftar film yang sedang tayang yang disimpan dalam [_nowPlayingMovies].
  List<NowPlayingResult> get nowPlayingMovies => _nowPlayingMovies;

  /// Mendapatkan daftar film populer.
  ///
  /// Mengembalikan daftar film populer yang disimpan dalam [_popularMovies].
  List<PopularResult> get popularMovies => _popularMovies;

  /// Mendapatkan daftar film favorit pengguna.
  ///
  /// Mengembalikan daftar film favorit yang disimpan dalam [_favoriteMovies].
  List<dynamic> get favoriteMovies => _favoriteMovies;

  /// Mendapatkan daftar film yang ada di watchlist pengguna.
  ///
  /// Mengembalikan daftar film dalam watchlist yang disimpan dalam [_watchlistMovies].
  List<dynamic> get watchlistMovies => _watchlistMovies;

  /// Mendapatkan status apakah data sedang dimuat.
  ///
  /// Mengembalikan nilai boolean yang menunjukkan apakah data sedang dimuat.
  bool get isLoading => _isLoading;

  /// Whether the last [fetchAllMoviesAndLists] failed.
  bool get hasError => _hasError;

  /// Increases after every successful add or remove, not on loads.
  int get listsVersion => _listsVersion;

  bool isFavorite(int movieId) => _contains(_favoriteMovies, movieId);

  bool isInWatchlist(int movieId) => _contains(_watchlistMovies, movieId);

  bool _contains(List<dynamic> movies, int movieId) =>
      movies.any((movie) => movie['id'] == movieId);

  /// Mengambil semua data film dan daftar pengguna sekaligus.
  ///
  /// Fungsi ini mengambil data film yang sedang tayang, film populer, serta daftar film favorit dan watchlist
  /// pengguna. Semua data akan diambil dalam satu operasi dan diperbarui di UI.
  Future<void> fetchAllMoviesAndLists() async {
    final prefs = await SharedPreferences.getInstance();

    final sessionId = prefs.getString('session_id');
    final accountId = prefs.getString('account_id');
    _isLoading = true;
    _hasError = false;
    notifyListeners();

    try {
      final nowPlayingResponse = await _apiService.fetchNowPlaying();
      final popularResponse = await _apiService.fetchPopularMovies();
      List<dynamic> favoriteMoviesResponse, watchlistMoviesResponse;
      int version;
      // Read again if a list changed meanwhile, or the change would be lost.
      do {
        version = _listsVersion;
        favoriteMoviesResponse =
            await _apiService.fetchFavoriteMovies(accountId!, sessionId!);
        watchlistMoviesResponse =
            await _apiService.fetchWatchlistMovies(accountId, sessionId);
      } while (version != _listsVersion);

      _nowPlayingMovies = nowPlayingResponse
          .map((json) => NowPlayingResult.fromMap(json))
          .toList();
      _popularMovies =
          popularResponse.map((json) => PopularResult.fromMap(json)).toList();
      _favoriteMovies = favoriteMoviesResponse;
      _watchlistMovies = watchlistMoviesResponse;
    } catch (e) {
      _hasError = true;
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Adds the movie, or removes it. Returns false if the request failed.
  Future<bool> setFavorite(int movieId, bool favorite) {
    if (isFavorite(movieId) == favorite) return Future.value(true);
    return _change(
      ('favorite', movieId),
      () => _apiService.setFavoriteMovie(movieId, favorite),
      () => _favoriteMovies = _changed(_favoriteMovies, movieId, favorite),
    );
  }

  /// Adds the movie, or removes it. Returns false if the request failed.
  Future<bool> setWatchlist(int movieId, bool watchlist) {
    if (isInWatchlist(movieId) == watchlist) return Future.value(true);
    return _change(
      ('watchlist', movieId),
      () => _apiService.setWatchlistMovie(movieId, watchlist),
      () => _watchlistMovies = _changed(_watchlistMovies, movieId, watchlist),
    );
  }

  /// Takes lists that another screen just fetched. This is not a change, so
  /// [listsVersion] stays.
  void updateLists(List<dynamic> favorites, List<dynamic> watchlist) {
    _favoriteMovies = favorites;
    _watchlistMovies = watchlist;
    notifyListeners();
  }

  /// Ignores a repeat while [key] is in flight and returns true, as nothing
  /// failed.
  Future<bool> _change((String, int) key, Future<bool> Function() request,
      VoidCallback apply) async {
    if (!_pendingChanges.add(key)) return true;
    try {
      final success = await request();
      if (success) {
        apply();
        _listsVersion++;
        notifyListeners();
      }
      return success;
    } finally {
      _pendingChanges.remove(key);
    }
  }

  /// A copy of [movies] with or without the movie.
  List<dynamic> _changed(List<dynamic> movies, int movieId, bool add) => [
        ...movies.where((movie) => movie['id'] != movieId),
        if (add) {'id': movieId},
      ];
}
