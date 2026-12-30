import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mucke/system/datasources/artist_cover_finder.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late Directory library;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('mucke_artist_cover_test');
    library = Directory(p.join(tempDir.path, 'Library'))..createSync();
  });

  tearDown(() {
    tempDir.deleteSync(recursive: true);
  });

  String song(String relativePath) {
    final file = File(p.join(library.path, relativePath));
    file.createSync(recursive: true);
    return file.path;
  }

  void cover(String directory, String filename) {
    File(p.join(directory, filename)).writeAsStringSync('image');
  }

  test('finds the nearest artist cover for each song', () {
    cover(library.path, 'artist.jpg');
    final album = Directory(p.join(library.path, 'Album'))..createSync();
    cover(album.path, 'artist.png');
    final songPath = song(p.join('Album', 'Disc 1', 'Song.mp3'));

    expect(
      findArtistCoverImage([songPath], [library.path]),
      p.join(album.path, 'artist.png'),
    );
  });

  test('matches artist cover filenames case-insensitively', () {
    cover(library.path, 'Artist.JPG');
    final songPath = song('Album/Song.mp3');

    expect(
      findArtistCoverImage([songPath], [library.path]),
      p.join(library.path, 'Artist.JPG'),
    );
  });

  test('finds any configured file stem with the fixed extensions', () {
    cover(library.path, 'cover.webp');
    cover(library.path, 'artist.png');
    final songPath = song('Album/Song.mp3');

    expect(
      findArtistCoverImage(
        [songPath],
        [library.path],
        ' artist, cover ',
      ),
      p.join(library.path, 'artist.png'),
    );

    cover(library.path, 'cover.jpg');
    expect(
      ArtistCoverFinder(fileStems: 'cover').find([songPath], [library.path]),
      p.join(library.path, 'cover.jpg'),
    );
  });

  test('ignores extensions and unconfigured file stems', () {
    cover(library.path, 'cover.gif');
    cover(library.path, 'cover');
    cover(library.path, 'other.png');
    final songPath = song('Album/Song.mp3');

    expect(
      ArtistCoverFinder(fileStems: 'cover').find([songPath], [library.path]),
      isNull,
    );
  });

  test('uses the default stem when the setting is empty', () {
    cover(library.path, 'artist.jpeg');
    final songPath = song('Album/Song.mp3');

    expect(
      ArtistCoverFinder(fileStems: ' , ').find([songPath], [library.path]),
      p.join(library.path, 'artist.jpeg'),
    );
  });

  test('chooses the cover with the most songs and breaks ties by path', () {
    final first = Directory(p.join(library.path, 'A'))..createSync();
    final second = Directory(p.join(library.path, 'B'))..createSync();
    cover(first.path, 'artist.jpg');
    cover(second.path, 'artist.jpeg');
    final songs = [
      song(p.join('A', 'One.mp3')),
      song(p.join('A', 'Two.mp3')),
      song(p.join('B', 'Three.mp3')),
    ];

    expect(
      findArtistCoverImage(songs, [library.path]),
      p.join(first.path, 'artist.jpg'),
    );

    expect(
      findArtistCoverImage([songs[0], songs[2]], [library.path]),
      p.join(first.path, 'artist.jpg'),
    );
  });

  test('uses the nearest library root for nested library folders', () {
    final nested = Directory(p.join(library.path, 'Nested'))..createSync();
    cover(library.path, 'artist.jpg');
    cover(nested.path, 'artist.png');
    final songPath = song(p.join('Nested', 'Album', 'Song.mp3'));

    expect(
      findArtistCoverImage([songPath], [library.path, nested.path]),
      p.join(nested.path, 'artist.png'),
    );
  });

  test('applies nested library boundaries during cover selection', () {
    final nested = Directory(p.join(library.path, 'Nested'))..createSync();
    cover(library.path, 'artist.jpg');
    cover(nested.path, 'artist.png');
    final outerSongs = [
      song(p.join('Album', 'Outer.mp3')),
      song(p.join('Album', 'Another.mp3')),
    ];
    final nestedSong = song(p.join('Nested', 'Album', 'Inner.mp3'));

    expect(
      findArtistCoverImage([...outerSongs, nestedSong], [library.path]),
      p.join(library.path, 'artist.jpg'),
    );
    expect(
      findArtistCoverImage([...outerSongs, nestedSong], [nested.path]),
      p.join(nested.path, 'artist.png'),
    );
  });

  test('does not search above the library root', () {
    final parent = library.parent;
    cover(parent.path, 'artist.jpg');
    final songPath = song('Album/Song.mp3');

    expect(findArtistCoverImage([songPath], [library.path]), isNull);
  });

  test('returns null when no artist cover exists', () {
    final songPath = song('Album/Song.mp3');

    expect(findArtistCoverImage([songPath], [library.path]), isNull);
  });

  test('ignores songs outside all library folders', () {
    cover(library.path, 'artist.jpg');
    final outside = File(p.join(tempDir.path, 'outside.mp3'))..createSync();

    expect(findArtistCoverImage([outside.path], [library.path]), isNull);
  });
}
