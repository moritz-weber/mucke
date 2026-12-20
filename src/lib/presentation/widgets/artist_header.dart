import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../domain/entities/artist.dart';
import '../state/navigation_store.dart';
import '../utils.dart' as utils;

class ArtistHeader extends StatelessWidget {
  const ArtistHeader({
    Key? key,
    required this.artist,
  }) : super(key: key);

  final Artist artist;

  @override
  Widget build(BuildContext context) {
    final navStore = GetIt.I<NavigationStore>();

    const double height = 172.0;
    final appBarColor = artist.color == null
        ? Theme.of(context).primaryColor
        : utils.bgColor(artist.color);
    final topPadding = MediaQuery.of(context).padding.top;
    return SliverAppBar(
      pinned: true,
      expandedHeight: height,
      backgroundColor: appBarColor,
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      leading: IconButton(
        icon: const Icon(Icons.chevron_left_rounded),
        onPressed: () => navStore.pop(context),
      ),
      flexibleSpace: Builder(
        builder: (context) {
          final settings = context
              .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
          final collapseProgress =
              settings == null || settings.maxExtent == settings.minExtent
                  ? 0.0
                  : ((settings.maxExtent - settings.currentExtent) /
                          (settings.maxExtent - settings.minExtent))
                      .clamp(0.0, 1.0);
          final compact = collapseProgress >= 1.0;

          return FlexibleSpaceBar(
            centerTitle: true,
            titlePadding: EdgeInsets.only(
              left: 48.0,
              right: 48.0,
              top: topPadding,
              bottom: 8.0 * (1.0 - collapseProgress),
            ),
            title: SizedBox.expand(
              child: Align(
                alignment: Alignment(0.0, 1.0 - collapseProgress),
                child: Text(
                  artist.name,
                  style: TextStyle.lerp(
                    Theme.of(context).textTheme.displaySmall,
                    Theme.of(context).textTheme.titleLarge,
                    collapseProgress,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: compact ? 1 : 3,
                  overflow: compact ? TextOverflow.ellipsis : null,
                ),
              ),
            ),
            background: Stack(
              fit: StackFit.expand,
              children: [
                if (artist.coverPath != null)
                  Positioned(
                    top: topPadding,
                    left: 0.0,
                    right: 0.0,
                    bottom: 0.0,
                    child: Image(
                      image: utils.getArtistImage(artist.coverPath),
                      fit: BoxFit.cover,
                      alignment: const AlignmentGeometry.xy(0.0, -0.33),
                    ),
                  ),
                if (artist.coverPath != null)
                  Positioned(
                    top: 0.0,
                    left: 0.0,
                    right: 0.0,
                    height: 48.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            appBarColor,
                            appBarColor.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Theme.of(context).scaffoldBackgroundColor,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
