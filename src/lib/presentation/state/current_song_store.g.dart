// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'current_song_store.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$CurrentSongStore on _CurrentSongStore, Store {
  Computed<Song?>? _$songComputed;

  @override
  Song? get song => (_$songComputed ??=
          Computed<Song?>(() => super.song, name: '_CurrentSongStore.song'))
      .value;

  late final _$_personalizedSongAtom =
      Atom(name: '_CurrentSongStore._personalizedSong', context: context);

  @override
  Song? get _personalizedSong {
    _$_personalizedSongAtom.reportRead();
    return super._personalizedSong;
  }

  @override
  set _personalizedSong(Song? value) {
    _$_personalizedSongAtom.reportWrite(value, super._personalizedSong, () {
      super._personalizedSong = value;
    });
  }

  @override
  String toString() {
    return '''
song: ${song}
    ''';
  }
}
