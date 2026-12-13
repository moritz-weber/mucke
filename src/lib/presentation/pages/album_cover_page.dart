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
class AlbumCoverPage extends StatefulWidget {
  const AlbumCoverPage({
    Key? key,
    required this.album,
    this.onEditCover,
    this.onResetCover,
  }) : super(key: key);

  final Album album;
  final Future<void> Function()? onEditCover;
  final Future<void> Function()? onResetCover;

  @override
  State<AlbumCoverPage> createState() => _AlbumCoverPageState();
}

class _AlbumCoverPageState extends State<AlbumCoverPage> {
  static const List<Shadow> _shadows = [
    // Shadow(color: DARK1, blurRadius: 8.0),
    Shadow(color: DARK1, blurRadius: 16.0),
  ];

  /// Whether a cover action is running. Picking and processing an image can
  /// take a while, so the page signals progress and blocks further actions.
  bool _isBusy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final NavigationStore navStore = GetIt.I<NavigationStore>();
    final Album album = widget.album;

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
          if (widget.onResetCover != null && album.customCover)
            IconButton(
              key: const ValueKey('ALBUM_COVER_RESET'),
              icon: const Icon(Icons.restart_alt_rounded, shadows: _shadows),
              tooltip: L10n.of(context)!.resetCover,
              onPressed: _isBusy ? null : () => _run(widget.onResetCover!),
            ),
          if (widget.onEditCover != null)
            IconButton(
              key: const ValueKey('ALBUM_COVER_EDIT'),
              icon: const Icon(Icons.insert_photo_rounded, shadows: _shadows),
              tooltip: L10n.of(context)!.customizeCover,
              onPressed: _isBusy ? null : () => _run(widget.onEditCover!),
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
          if (_isBusy)
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: DARK1.withValues(alpha: 0.4),
                  child: const Center(
                    child: SizedBox(
                      width: 48.0,
                      height: 48.0,
                      child: CircularProgressIndicator(strokeWidth: 4.0),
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
