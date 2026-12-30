import 'dart:typed_data';

import '../entities/artist.dart';
import '../entities/cover_crop.dart';
import '../repositories/music_data_repository.dart';

/// Set a user-provided cover image for an artist.
class SetArtistCover {
  SetArtistCover(this._musicDataRepository);

  final MusicDataRepository _musicDataRepository;

  Future<void> call(
    Artist artist,
    Uint8List imageBytes, {
    CoverCrop? crop,
    int? color,
  }) async {
    await _musicDataRepository.setArtistCover(
      artist,
      imageBytes,
      crop: crop,
      color: color,
    );
  }
}
