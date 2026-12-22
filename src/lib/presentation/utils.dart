import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';

import '../domain/entities/album.dart';
import '../domain/entities/playable.dart';
import '../domain/entities/playlist.dart';
import '../domain/entities/scan_failure.dart';
import '../domain/entities/scan_result.dart';
import '../domain/entities/smart_list.dart';
import '../domain/entities/song.dart';
import 'gradients.dart';
import 'mucke_icons.dart';
import 'pages/scan_failures_page.dart';
import 'state/audio_store.dart';
import 'state/music_data_store.dart';
import 'state/queue_page_store.dart';
import 'theming.dart';
import 'undo_controller.dart';
import 'widgets/playlist_cover.dart';

/// Shows a snackbar describing the result of a library scan.
void showScanResult(BuildContext context, ScanResult result) {
  final l10n = L10n.of(context)!;

  if (result.permissionDenied) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_rounded, color: RED),
            const SizedBox(width: 16.0),
            Expanded(child: Text(l10n.scanPermissionDenied)),
          ],
        ),
        duration: const Duration(seconds: 10),
        showCloseIcon: true,
      ),
    );
    return;
  }

  final bool success = !result.hasFailures;
  final List<ScanFailure> failures = result.failures;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          if (success) const Icon(Icons.check_circle_rounded, color: GREEN),
          if (!success) const Icon(Icons.warning_rounded, color: YELLOW),
          const SizedBox(width: 16.0),
          Expanded(
            child: Text(
              success ? l10n.scanSuccessful : l10n.scanFailed(result.failureCount),
            ),
          ),
        ],
      ),
      action: success
          ? null
          : SnackBarAction(
              label: l10n.scanErrorDetails,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => ScanFailuresPage(failures: failures),
                ),
              ),
            ),
      duration: const Duration(seconds: 10),
      showCloseIcon: true,
    ),
  );
}

/// Identify the lists for the [UndoController].
const String QUEUE_UNDO_KEY = 'queue';
String playlistUndoKey(Playlist playlist) => 'playlist-${playlist.id}';

/// Remove the [songs] at the given [positions] and offer to undo this.
Future<void> removeFromPlaylist(
  BuildContext context, {
  required Playlist playlist,
  required List<Song> songs,
  required List<int> positions,
}) async {
  if (positions.isEmpty) return;

  final musicDataStore = GetIt.I<MusicDataStore>();
  final removal = musicDataStore.removePlaylistEntries(playlist.id, positions);

  GetIt.I<UndoController>().show(
    context,
    UndoableAction(
      message: _removalMessage(context, songs),
      undo: () async => musicDataStore.restorePlaylistEntries(playlist.id, await removal),
      // several songs don't have a common position to show the undo button at
      list: positions.length == 1 ? playlistUndoKey(playlist) : null,
      position: positions.first,
    ),
  );
  await removal;
}

/// Remove the [songs] at the given [indices] and offer to undo this.
Future<void> removeFromQueue(
  BuildContext context, {
  required List<Song> songs,
  required List<int> indices,
}) async {
  if (indices.isEmpty) return;

  final audioStore = GetIt.I<AudioStore>();
  final removal = audioStore.removeQueueIndices(indices);

  GetIt.I<UndoController>().show(
    context,
    UndoableAction(
      message: _removalMessage(context, songs),
      undo: () async {
        final success = await audioStore.restoreQueueItems(await removal);
        // the selection is based on positions, which refer to other songs now
        GetIt.I<QueuePageStore>().deselectAll();
        return success;
      },
      // several songs don't have a common position to show the undo button at
      list: indices.length == 1 ? QUEUE_UNDO_KEY : null,
      position: indices.first,
    ),
  );
  await removal;
}

String _removalMessage(BuildContext context, List<Song> songs) {
  final l10n = L10n.of(context)!;
  return songs.length == 1
      ? l10n.songRemoved(songs.first.title)
      : l10n.nSongsRemoved(songs.length);
}

/// Keys for a list that might contain the same song multiple times.
List<Key> uniqueSongKeys(Iterable<Song> songs) {
  final occurrences = <String, int>{};
  return songs.map((song) {
    final occurrence = occurrences.update(song.path, (n) => n + 1, ifAbsent: () => 0);
    return ValueKey('${song.path}#$occurrence');
  }).toList();
}

ImageProvider getAlbumImage(String? albumArtPath) {
  // return Image.asset('assets/no_cover.png');

  if (albumArtPath == null || !File(albumArtPath).existsSync()) {
    return const AssetImage('assets/no_cover.png');
  }
  return FileImage(File(albumArtPath));
}

String msToTimeString(Duration duration) {
  String twoDigits(num n) {
    if (n >= 10) {
      return '$n';
    }
    return '0$n';
  }

  final int hours = duration.inHours;
  final int minutes = duration.inMinutes.remainder(60);

  final String twoDigitMinutes = twoDigits(minutes);
  final String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));

  if (hours > 0) {
    return '$hours:$twoDigitMinutes:$twoDigitSeconds';
  }
  return '$minutes:$twoDigitSeconds';
}

String? validateNumber(bool enabled, String number) {
  if (!enabled) return null;
  return int.tryParse(number) == null ? 'Error' : null;
}

Color bgColor(Color? color) => Color.lerp(DARK3, color, 0.4) ?? DARK3;

Color bgColorLight(Color? color) => Color.lerp(DARK4, color, 0.4) ?? DARK4;

IconData blockLevelIcon(int blockLevel) {
  switch (blockLevel) {
    case 1:
      return MuckeIcons.exclude_shuffle_all;
    case 2:
      return MuckeIcons.exclude_shuffle;
    case 3:
      return MuckeIcons.exclude_always;
    default:
      return MuckeIcons.exclude_never;
  }
}

Color blockLevelColor(int blockLevel) {
  return blockLevel == 0 ? Colors.white24 : Colors.white;
}

const _LIKE_COUNT_ICONS = [
  Icons.favorite_border_rounded,
  MuckeIcons.favorite_1_3,
  MuckeIcons.favorite_2_3,
  Icons.favorite_rounded
];

IconData likeCountIcon(int likeCount) {
  return _LIKE_COUNT_ICONS[likeCount];
}

Color likeCountColor(int likeCount) {
  return likeCount == 3 ? LIGHT1 : Colors.white.withValues(alpha: 0.24 + 0.18 * likeCount);
}

IconData linkIcon(bool prev, bool next) {
  if (prev && next) {
    return MuckeIcons.link_both;
  } else if (prev) {
    return MuckeIcons.link_prev;
  } else if (next) {
    return MuckeIcons.link_next;
  }
  return Icons.link_off_rounded;
}

Color linkColor(bool prev, bool next) {
  if (next && prev) {
    return LIGHT1;
  } else if (next) {
    return Colors.red;
  } else if (prev) {
    return Colors.blue;
  }
  return Colors.white24;
}

Widget createPlayableCover(Playable playable, double size) {
  switch (playable.type) {
    case PlayableType.all:
      return PlaylistCover(
          size: size, gradient: CUSTOM_GRADIENTS['toxic']!, icon: Icons.all_inclusive_rounded);
    case PlayableType.album:
      playable as Album;
      return SizedBox(
        width: size,
        height: size,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2.0),
          ),
          child: Image(
            image: getAlbumImage(playable.albumArtPath),
            fit: BoxFit.cover,
          ),
        ),
      );
    case PlayableType.artist:
      return PlaylistCover(
        gradient: CUSTOM_GRADIENTS['kashmir']!,
        icon: Icons.person_rounded,
        size: size,
        circle: true,
      );
    case PlayableType.playlist:
      playable as Playlist;
      return PlaylistCover(size: size, gradient: playable.gradient, icon: playable.icon);
    case PlayableType.smartlist:
      playable as SmartList;
      return PlaylistCover(size: size, gradient: playable.gradient, icon: playable.icon);
    case PlayableType.search:
      return PlaylistCover(
        size: size,
        gradient: CUSTOM_GRADIENTS['cactus']!,
        icon: Icons.search_rounded,
      );
  }
}

double? getProgressOrNull(int? numerator, int? denominator) {
  if (numerator == null || denominator == null) return null;
  return numerator / denominator;
}
