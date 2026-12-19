import 'dart:typed_data';

import '../entities/album.dart';
import '../entities/cover_crop.dart';
import '../repositories/music_data_repository.dart';

/// Sets a user-provided cover image for an album.
class SetAlbumCover {
  SetAlbumCover(this._musicDataRepository);

  final MusicDataRepository _musicDataRepository;

  Future<void> call(
    Album album,
    Uint8List imageBytes, {
    CoverCrop? crop,
  }) async {
    await _musicDataRepository.setAlbumCover(
      album,
      imageBytes,
      crop: crop,
    );
  }
}
