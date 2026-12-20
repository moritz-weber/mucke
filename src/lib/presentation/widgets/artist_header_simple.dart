import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../domain/entities/artist.dart';
import '../state/navigation_store.dart';

class ArtistHeaderSimple extends StatelessWidget {
  const ArtistHeaderSimple({
    Key? key,
    required this.artist,
    this.onSelectCover,
  }) : super(key: key);

  final Artist artist;
  final VoidCallback? onSelectCover;

  @override
  Widget build(BuildContext context) {
    final navStore = GetIt.I<NavigationStore>();

    const double height = 144.0;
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
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: true,
        titlePadding: EdgeInsets.only(
          left: 48.0,
          right: 48.0,
          top: MediaQuery.of(context).padding.top,
        ),
        title: Builder(
          builder: (context) {
            final settings = context
                .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
            final collapseProgress =
                settings == null || settings.maxExtent == settings.minExtent
                    ? 0.0
                    : ((settings.maxExtent - settings.currentExtent) /
                            (settings.maxExtent - settings.minExtent))
                        .clamp(0.0, 1.0);

            return Container(
              alignment: Alignment.center,
              height: height * 0.66,
              child: Text(
                artist.name,
                style: TextStyle.lerp(
                  Theme.of(context).textTheme.displaySmall,
                  Theme.of(context).textTheme.titleLarge,
                  collapseProgress,
                ),
                textAlign: TextAlign.center,
                maxLines: 3,
              ),
            );
          },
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
    );
  }
}
