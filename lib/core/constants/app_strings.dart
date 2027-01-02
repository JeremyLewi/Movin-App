/// Kelas `AppStrings` menyimpan semua string konstanta yang digunakan di seluruh aplikasi.
/// Kelas ini digunakan untuk mengelola teks-teks yang ditampilkan pada UI, pesan kesalahan,
/// dan string lainnya yang bersifat statis dan digunakan berulang-ulang.
class AppStrings {
  /// Pesan sambutan yang ditampilkan pada layar utama aplikasi.
  static const String welcomeMessage = "Welcome to MOVIN SHOW";

  /// Deskripsi yang menjelaskan aplikasi saat pengguna pertama kali login.
  static const String loginDescription =
      "Discover movies, Popular movies, and more!\nLogin to continue your journey.";

  /// Teks yang ditampilkan pada tombol login.
  static const String loginButton = "Login with TMDB";

  /// Pesan yang ditampilkan jika proses otentikasi gagal.
  static const String authFailedMessage = "Authentication failed";

  /// Judul untuk daftar film yang sedang tayang.
  static const String nowPlaying = "Now Playing";

  /// Judul untuk daftar film populer.
  static const String popular = "Popular Movies";

  // Error states
  /// Button that repeats a failed request.
  static const String retry = "Retry";

  /// Button that leaves an error screen for the login screen.
  static const String logInAgain = "Log in again";

  // Missing token
  /// Title shown when the app is built without a TMDB token.
  static const String missingTokenTitle = "TMDB_TOKEN is missing";

  /// How to run the app with a TMDB token.
  static const String missingTokenMessage =
      "Copy env.example.json to env.json, add your token, then run:\n\n"
      "flutter run --dart-define-from-file=env.json\n\n"
      "See README.md for details.";

  // Movie Details
  /// Pesan yang ditampilkan jika terjadi kesalahan saat mengambil detail film.
  static const String errorFetchingMovieDetail = "Error fetching movie detail";

  /// Pesan yang ditampilkan jika tidak ada overview yang tersedia untuk film.
  static const String noOverviewAvailable = "No overview available.";

  /// Teks yang ditampilkan pada tombol untuk menambahkan film ke daftar watchlist.
  static const String addToWatchlist = "Add to Watchlist";

  /// Teks yang ditampilkan pada tombol untuk melihat detail film.
  static const String viewDetails = "View Details";

  /// Pesan yang ditampilkan jika tanggal rilis film tidak diketahui.
  static const String unknownReleaseDate = "Unknown Release Date";

  /// Pesan yang ditampilkan jika rating film tidak tersedia.
  static const String unknownRating = "N/A";

  /// Pesan yang ditampilkan jika terjadi kesalahan saat mengambil daftar film.
  static const String errorFetchingMovies = "Error fetching movies";

  /// Pesan yang ditampilkan jika tidak ada film yang tersedia.
  static const String noMoviesAvailable = "No movies available";

  /// Removes a movie from the watchlist.
  static const String removeFromWatchlist = "Remove from Watchlist";

  /// Shown when a watchlist change fails.
  static const String watchlistUpdateFailed = "Could not update your watchlist";

  /// Teks yang ditampilkan pada tombol untuk menambahkan film ke daftar favorit.
  static const String addToFavorites = "Add to Favorites";

  /// Removes a movie from the favorites.
  static const String removeFromFavorites = "Remove from Favorites";

  /// Shown when a favorites change fails.
  static const String favoritesUpdateFailed = "Could not update your favorites";

  /// Judul untuk tampilan profil pengguna.
  static const String profileTitle = "Profile";

  /// Pesan yang ditampilkan jika terjadi kesalahan saat mengambil data profil.
  static const String errorFetchingProfile = "Error fetching profile";

  /// Judul untuk daftar film favorit pengguna.
  static const String favoriteMoviesTitle = "Favorite Movies";

  /// Judul untuk daftar film yang ada di watchlist pengguna.
  static const String watchlistMoviesTitle = "Watchlist Movies";

  // Section Titles
  /// Judul untuk bagian sinopsis film.
  static const String synopsis = "Synopsis";

  /// Judul untuk bagian film yang mirip dengan film yang sedang ditonton.
  static const String similarMovies = "Similar Movies";

  // URLs
  /// URL dasar untuk autentikasi pengguna melalui TMDB.
  static const String authUrlBase = "https://www.themoviedb.org/authenticate/";

  // Image assets
  /// Lokasi file logo aplikasi yang digunakan dalam aplikasi.
  static const String logo = 'assets/images/logo.png';
}
