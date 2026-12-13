import 'dart:typed_data';

import '../entities/album.dart';
import '../repositories/music_data_repository.dart';

/// Sets a user-provided cover image for an album.
class SetAlbumCover {
  SetAlbumCover(this._musicDataRepository);

  final MusicDataRepository _musicDataRepository;

  Future<void> call(Album album, Uint8List imageBytes) async {
    await _musicDataRepository.setAlbumCover(album, imageBytes);
  }
}
