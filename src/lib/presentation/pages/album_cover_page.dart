import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';

import '../../domain/entities/album.dart';
import '../state/navigation_store.dart';
import '../theming.dart';
import '../utils.dart';

/// Displays the cover of an album enlarged on a dark background.
///
/// The cover can be zoomed with a pinch gesture. The edit action is the entry
/// point for customizing the album cover.
class AlbumCoverPage extends StatelessWidget {
  const AlbumCoverPage({Key? key, required this.album, this.onEditCover}) : super(key: key);

  final Album album;
  final VoidCallback? onEditCover;

  static const List<Shadow> _shadows = [
    // Shadow(color: DARK1, blurRadius: 8.0),
    Shadow(color: DARK1, blurRadius: 16.0),
  ];

  @override
  Widget build(BuildContext context) {
    final NavigationStore navStore = GetIt.I<NavigationStore>();

    return Scaffold(
      backgroundColor: DARK1,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0.0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [DARK1, DARK1.withValues(alpha: 0.0)],
            ),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, shadows: _shadows),
          onPressed: () => navStore.pop(context),
        ),
        actions: [
          if (onEditCover != null)
            IconButton(
              key: const ValueKey('ALBUM_COVER_EDIT'),
              icon: const Icon(Icons.edit_rounded, shadows: _shadows),
              tooltip: L10n.of(context)!.customizeCover,
              onPressed: onEditCover,
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.0,
            child: SizedBox.expand(
              child: Image(
                image: getAlbumImage(album.albumArtPath),
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.only(
                  top: 64.0,
                  left: HORIZONTAL_PADDING,
                  right: HORIZONTAL_PADDING,
                  bottom: HORIZONTAL_PADDING,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [DARK1.withValues(alpha: 0.0), DARK1],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        album.title,
                        style: TEXT_HEADER.copyWith(shadows: _shadows),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        album.artist,
                        style: TEXT_SUBTITLE.copyWith(shadows: _shadows),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
