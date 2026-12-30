import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../domain/entities/artist.dart';
import '../../domain/entities/shuffle_mode.dart';
import '../state/navigation_store.dart';
import '../theming.dart';
import 'play_shuffle_button.dart';

class ArtistHeaderSimple extends StatelessWidget {
  const ArtistHeaderSimple({
    Key? key,
    required this.artist,
    required this.info,
    required this.onPlay,
    this.onSelectCover,
  }) : super(key: key);

  final Artist artist;
  final String info;
  final VoidCallback onPlay;
  final VoidCallback? onSelectCover;

  @override
  Widget build(BuildContext context) {
    final navStore = GetIt.I<NavigationStore>();

    const double height = 176.0;
    final topPadding = MediaQuery.of(context).padding.top;
    return SliverAppBar(
      pinned: true,
      expandedHeight: height,
      backgroundColor: Theme.of(context).primaryColor,
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      leading: IconButton(
        icon: const Icon(Icons.chevron_left_rounded),
        onPressed: () => navStore.pop(context),
      ),
      actions: [
        if (onSelectCover != null)
          IconButton(
            icon: const Icon(Icons.add_photo_alternate_rounded),
            onPressed: onSelectCover,
          ),
      ],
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
          final infoFade = ((collapseProgress - 0.2) / 0.3).clamp(0.0, 1.0);
          final buttonOffset = 64.0 * collapseProgress;

          return Stack(
            fit: StackFit.expand,
            children: [
              FlexibleSpaceBar(
                centerTitle: true,
                titlePadding: EdgeInsets.only(
                  left: 48.0,
                  right: 48.0,
                  top: topPadding,
                  bottom: 48.0 * (1.0 - collapseProgress),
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
                background: Container(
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
              ),
              Positioned(
                right: HORIZONTAL_PADDING,
                bottom: 4.0 - buttonOffset,
                child: PlayShuffleButton(
                  size: 56,
                  shuffleMode: ShuffleMode.plus,
                  onPressed: onPlay,
                ),
              ),
              Positioned(
                left: 80.0,
                right: 80.0,
                bottom: 24.0,
                child: Opacity(
                  opacity: 1.0 - infoFade,
                  child: Text(
                    info,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
