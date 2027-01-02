import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/core/theme/color_style.dart';
import 'package:flutter_movie_app/core/theme/text_style.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/ui/widgets/list_toggle.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:provider/provider.dart';

/// A movie poster with title, year and rating, and a menu to add it to or
/// remove it from the favorites and watchlist in [HomeProvider].
class MovieCard extends StatelessWidget {
  final int movieId; // ID film untuk keperluan navigasi dan pengelolaan data
  final String imageUrl; // URL gambar poster film
  final String title; // Judul film
  final String year; // Tahun rilis film
  final double rating; // Rating film
  final double? height; // Tinggi dari widget, jika diperlukan
  final double? width; // Lebar dari widget, jika diperlukan

  const MovieCard({
    super.key,
    required this.movieId,
    required this.imageUrl,
    required this.title,
    required this.year,
    required this.rating,
    this.height,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? 200, // Lebar container film, bisa disesuaikan
      decoration: BoxDecoration(
        color: ColorStyles.blackColors,
        borderRadius: BorderRadius.circular(12), // Membuat sudut melengkung
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Menampilkan gambar poster film menggunakan CachedNetworkImage
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              width: width ?? 200, // Ukuran gambar poster
              height: height ?? 300,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                height: height ?? 300,
                width: width ?? 200,
                color: Colors.grey[800], // Placeholder warna abu-abu
                child: const Center(child: CircularProgressIndicator()),
              ),
              errorWidget: (context, url, error) => const Icon(
                Icons.broken_image,
                size: 50,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Menampilkan informasi film seperti judul, tahun, dan rating
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: width ?? 200,
                      child: Text(
                        title,
                        style: TextStyles.titleTextSmall.copyWith(
                          color: ColorStyles.whiteColors,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis, // Menghindari overflow
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          year,
                          style: TextStyles.subTitleText.copyWith(fontSize: 12),
                        ),
                        const SizedBox(width: 8),
                        Text('•', style: TextStyles.subTitleText),
                        const SizedBox(width: 8),
                        const Icon(
                          TablerIcons.star_filled,
                          color: ColorStyles.warning400,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          rating.toString(),
                          style: TextStyles.regularText.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Watchlist and favorites menu. Each item carries the action its
              // label shows, as the state can change while the menu is open.
              PopupMenuButton<({bool watchlist, bool add})>(
                onSelected: (action) {
                  final provider = context.read<HomeProvider>();
                  if (action.watchlist) {
                    reportToggle(
                        context,
                        provider.setWatchlist(movieId, action.add),
                        AppStrings.watchlistUpdateFailed);
                  } else {
                    reportToggle(
                        context,
                        provider.setFavorite(movieId, action.add),
                        AppStrings.favoritesUpdateFailed);
                  }
                },
                itemBuilder: (_) {
                  final provider = context.read<HomeProvider>();
                  final addToWatchlist = !provider.isInWatchlist(movieId);
                  final addToFavorites = !provider.isFavorite(movieId);
                  return [
                    PopupMenuItem(
                      value: (watchlist: true, add: addToWatchlist),
                      child: Text(
                        addToWatchlist
                            ? AppStrings.addToWatchlist
                            : AppStrings.removeFromWatchlist,
                      ),
                    ),
                    PopupMenuItem(
                      value: (watchlist: false, add: addToFavorites),
                      child: Text(
                        addToFavorites
                            ? AppStrings.addToFavorites
                            : AppStrings.removeFromFavorites,
                      ),
                    ),
                  ];
                },
                icon: const Icon(
                  Icons.more_vert,
                  color: ColorStyles.whiteColors,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
