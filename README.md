# Movin App

A Flutter movie app backed by [TMDB](https://www.themoviedb.org/): browse now
playing and popular movies, view details, and manage your TMDB favorites and
watchlist. Browsing works without logging in; favorites, watchlist and profile
need a TMDB account (the app itself still needs `TMDB_TOKEN`).

## Setup

1. Get a TMDB **API Read Access Token** (the long v4 bearer token, not the v3
   API key) from your
   [TMDB API settings](https://www.themoviedb.org/settings/api).
2. Create your local config file:

   ```sh
   cp env.example.json env.json
   ```

3. Put the token in `env.json` as the value of `TMDB_TOKEN`. The file is
   git-ignored.
4. Run the app:

   ```sh
   flutter run --dart-define-from-file=env.json
   ```

Builds need the same flag:

```sh
flutter build apk --dart-define-from-file=env.json
```

Android builds need JDK 17 or newer (up to 24).

You can also pass `--dart-define=TMDB_TOKEN=...` directly, but the token then
ends up in your shell history.

Note: a compile-time define keeps the token out of git, but it can still be
extracted from a built app.

## Tests

```sh
flutter test
```

Tests need no token. CI runs `flutter analyze` and `flutter test` on every pull request and on pushes to `develop`.
