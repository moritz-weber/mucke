import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';

import '../../domain/entities/album.dart';
import '../../domain/entities/artist.dart';
import '../../domain/entities/cover_crop.dart';
import '../../domain/entities/shuffle_mode.dart';
import '../../domain/repositories/music_data_repository.dart';
import '../../domain/usecases/set_artist_cover.dart';
import '../state/artist_page_store.dart';
import '../state/audio_store.dart';
import '../state/music_data_store.dart';
import '../state/navigation_store.dart';
import '../theming.dart';
import '../utils.dart' as utils;
import '../widgets/artist_albums.dart';
import '../widgets/artist_header.dart';
import '../widgets/artist_header_simple.dart';
import '../widgets/artist_highlighted_songs.dart';
import 'album_cover_crop_page.dart';
import 'album_details_page.dart';
import 'cover_page.dart';

class ArtistDetailsPage extends StatefulWidget {
  const ArtistDetailsPage({
    Key? key,
    required this.artist,
  }) : super(key: key);

  final Artist artist;

  @override
  _ArtistDetailsPageState createState() => _ArtistDetailsPageState();
}

class _ArtistDetailsPageState extends State<ArtistDetailsPage> {
  late ArtistPageStore store;

  @override
  void initState() {
    super.initState();

    store = GetIt.I<ArtistPageStore>(param1: widget.artist);
  }

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AudioStore audioStore = GetIt.I<AudioStore>();
    final MusicDataStore musicDataStore = GetIt.I<MusicDataStore>();

    return Observer(
      builder: (BuildContext context) {
        final artist = musicDataStore.artistStream.value
                ?.firstWhereOrNull((a) => a.id == widget.artist.id) ??
            widget.artist;
        final albums = store.artistAlbumStream.value ?? [];
        final songs = store.artistSongStream.value ?? [];
        final totalDuration = songs.fold(
          Duration.zero,
          (duration, song) => duration + song.duration,
        );
        final info =
            '${albums.length} ${L10n.of(context)!.albums} • ${L10n.of(context)!.nSongs(songs.length)} • ${utils.msToTimeString(totalDuration)}';

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              if (artist.coverPath == null)
                ArtistHeaderSimple(
                  artist: artist,
                  info: info,
                  onPlay: () => audioStore.playArtist(
                    artist,
                    ShuffleMode.plus,
                  ),
                  onSelectCover: () => _selectNewCover(context, artist),
                )
              else
                ArtistHeader(
                  artist: artist,
                  info: info,
                  onPlay: () => audioStore.playArtist(
                    artist,
                    ShuffleMode.plus,
                  ),
                  onViewCover: () => _openCover(context),
                ),
              SliverList(
                delegate: SliverChildListDelegate(
                  [
                    ListTile(
                      title: Text(L10n.of(context)!.highlights,
                          style: TEXT_HEADER),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: HORIZONTAL_PADDING,
                        vertical: 0.0,
                      ),
                    ),
                    const Divider(),
                  ],
                ),
              ),
              ArtistHighlightedSongs(artistPageStore: store),
              SliverList(
                delegate: SliverChildListDelegate(
                  [
                    ListTile(
                      title: Text(L10n.of(context)!.albums, style: TEXT_HEADER),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: HORIZONTAL_PADDING,
                        vertical: 0.0,
                      ),
                    ),
                    const Divider(),
                  ],
                ),
              ),
              ArtistAlbumSliverList(
                albums: store.artistAlbumStream.value ?? [],
                onTap: (Album album) => _tapAlbum(album, context),
                onTapPlay: (Album album) => audioStore.playAlbum(album),
              ),
              const SliverPadding(
                padding: EdgeInsets.only(bottom: 8.0),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openCover(BuildContext context) {
    final navStore = GetIt.I<NavigationStore>();
    final musicDataStore = GetIt.I<MusicDataStore>();

    navStore.push(
      context,
      MaterialPageRoute<Widget>(
        builder: (BuildContext coverContext) => Observer(
          builder: (BuildContext context) {
            final artist = musicDataStore.artistStream.value
                    ?.firstWhereOrNull((a) => a.id == widget.artist.id) ??
                widget.artist;

            return CoverPage(
              title: artist.name,
              image: utils.getArtistImage(artist.coverPath),
              customCover: artist.customCover,
              onEditCover: () => _pickCoverImage(context, artist),
              onResetCover: () => _resetCover(context, artist),
              editKey: const ValueKey('ARTIST_COVER_EDIT'),
              resetKey: const ValueKey('ARTIST_COVER_RESET'),
            );
          },
        ),
      ),
    );
  }

  Future<void> _selectNewCover(BuildContext context, Artist artist) async {
    final navStore = GetIt.I<NavigationStore>();

    try {
      final picked = await FilePicker.pickFile(type: FileType.image);
      if (picked == null || !context.mounted) return;

      final imageBytes = await picked.readAsBytes();
      if (!context.mounted) return;

      final crop = await navStore.push<CoverCrop>(
        context,
        MaterialPageRoute<CoverCrop>(
          builder: (context) => AlbumCoverCropPage(imageBytes: imageBytes),
        ),
      );
      if (crop == null || !context.mounted) return;

      final setArtistCover = GetIt.I<SetArtistCover>();
      await navStore.push<Widget>(
        context,
        MaterialPageRoute<Widget>(
          builder: (context) => CoverPage(
            title: artist.name,
            image: MemoryImage(imageBytes),
            customCover: true,
            onEditCover: () => _pickCoverImage(context, artist),
            onResetCover: () => _resetCover(context, artist),
            editKey: const ValueKey('ARTIST_COVER_EDIT'),
            resetKey: const ValueKey('ARTIST_COVER_RESET'),
            onLoad: () async {
              try {
                await setArtistCover(artist, imageBytes, crop: crop);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.error_rounded, color: RED),
                        const SizedBox(width: 16.0),
                        Expanded(child: Text(L10n.of(context)!.errorSetCover)),
                      ],
                    ),
                    duration: const Duration(seconds: 5),
                    showCloseIcon: true,
                  ),
                );
              }
            },
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_rounded, color: RED),
              const SizedBox(width: 16.0),
              Expanded(child: Text(L10n.of(context)!.errorSetCover)),
            ],
          ),
          duration: const Duration(seconds: 5),
          showCloseIcon: true,
        ),
      );
    }
  }

  Future<void> _pickCoverImage(BuildContext context, Artist artist) async {
    final setArtistCover = GetIt.I<SetArtistCover>();
    final navStore = GetIt.I<NavigationStore>();

    try {
      final picked = await FilePicker.pickFile(type: FileType.image);
      if (picked == null || !context.mounted) return;

      final imageBytes = await picked.readAsBytes();
      if (!context.mounted) return;

      final crop = await navStore.push<CoverCrop>(
        context,
        MaterialPageRoute<CoverCrop>(
          builder: (context) => AlbumCoverCropPage(imageBytes: imageBytes),
        ),
      );
      if (crop == null || !context.mounted) return;

      await setArtistCover(artist, imageBytes, crop: crop);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_rounded, color: RED),
              const SizedBox(width: 16.0),
              Expanded(child: Text(L10n.of(context)!.errorSetCover)),
            ],
          ),
          duration: const Duration(seconds: 5),
          showCloseIcon: true,
        ),
      );
    }
  }

  Future<void> _resetCover(BuildContext context, Artist artist) async {
    final musicDataRepository = GetIt.I<MusicDataRepository>();

    try {
      await musicDataRepository.resetArtistCover(artist);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_rounded, color: RED),
              const SizedBox(width: 16.0),
              Expanded(child: Text(L10n.of(context)!.errorSetCover)),
            ],
          ),
          duration: const Duration(seconds: 5),
          showCloseIcon: true,
        ),
      );
    }
  }

  void _tapAlbum(Album album, BuildContext context) {
    final NavigationStore navStore = GetIt.I<NavigationStore>();

    navStore.push(
      context,
      MaterialPageRoute<Widget>(
        builder: (BuildContext context) => AlbumDetailsPage(
          album: album,
        ),
      ),
    );
  }
}
