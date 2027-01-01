// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'localizations.dart';

// ignore_for_file: type=lint

/// The translations for Estonian (`et`).
class L10nEt extends L10n {
  L10nEt([String locale = 'et']) : super(locale);

  @override
  String get home => 'Avaleht';

  @override
  String get customizeHomePage => 'Kohenda avalehte';

  @override
  String get settings => 'Seadistused';

  @override
  String get noSongsYet =>
      'Tundub, et su muusikakogus pole ühtegi lugu: ava seadistused, lisa oma muusikakaustad ja uuenda muusikakogu.';

  @override
  String get library => 'Muusikakogu';

  @override
  String get search => 'Otsi';

  @override
  String get updateLibrary => 'Uuenda muusikakogu';

  @override
  String get rescanAll => 'Skaneeri kõik failid uuesti (aeglane)';

  @override
  String artistsAlbumsSongs(int artistCount, int albumCount, int songCount) {
    return '$artistCount esitajat, $albumCount albumit, $songCount lugu';
  }

  @override
  String get scanSuccessful => 'Muusikakogu skaneerimine on lõppenud.';

  @override
  String scanFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count skaneerimisviga',
      one: '1 skaneerimisviga',
    );
    return '$_temp0';
  }

  @override
  String get scanPermissionDenied =>
      'Muusikakogu skaneerimine eeldab õigust lugeda helifaile.';

  @override
  String get scanErrorDetails => 'Üksikasjad';

  @override
  String get scanFailures => 'Skaneerimisvead';

  @override
  String get scanFailureStage => 'Samm';

  @override
  String get scanStageMetadata => 'Metateave';

  @override
  String get scanStageAlbumArt => 'Kaanepildid';

  @override
  String get scanStageAccentColor => 'Aktsentvärv';

  @override
  String get scanStagePermission => 'Õigused';

  @override
  String get scanErrorMetadata => 'Metaandmete lugemine ei õnnestunud.';

  @override
  String get scanErrorAlbumArt => 'Kaanepiltide lugemine ei õnnestunud.';

  @override
  String get scanErrorAccentColor => 'Aktsentvärvi loomine ei õnnestunud.';

  @override
  String get scanErrorPermission =>
      'Õigused helifailide kasutamiseks on puudu.';

  @override
  String get manageLibraryFolders => 'Halda muusikakogu kaustu';

  @override
  String get allowedFileExtensions => 'Lubatud faililaiendid';

  @override
  String get allowedFileExtensionsDescription =>
      'Komadega eraldatud loend lubatud faililaienditest. Suurtähed ja väiketähed ei ole olulised. Kui sa selles osas pole kindel, kasuta lihtsalt vaikimisi valikut.';

  @override
  String get artistCoverFileStems => 'Artist picture file names';

  @override
  String get artistCoverFileStemsDescription =>
      'A comma-separated list of file names used to find artist pictures. The default is \'artist\'. Supported extensions are jpg, jpeg, png, and webp. Lower- or uppercase doesn\'t matter.';

  @override
  String get manageBlockedFiles => 'Halda blokeeritud faile';

  @override
  String numberOfBlockedFiles(int blockedFiles) {
    return 'Hetkel blokeeritud faile: $blockedFiles';
  }

  @override
  String get playback => 'Taasesitus';

  @override
  String get playAlbumsInOrder => 'Esita albumeid järjekorras';

  @override
  String get playAlbumsInOrderDescription =>
      'Kui klõpsad albumis mõnda lugu, hakatakse laule mängima õiges järjestuses, mitte ei säilitata eelmist taasesitusrežiimi.';

  @override
  String countSongsPlayed(int percentage) {
    return 'Arvesta lugusid, kui sellest on esitatud $percentage%';
  }

  @override
  String get libraryFolders => 'Muusikakogu kaustad';

  @override
  String get blockedFiles => 'Blokeeritud failid';

  @override
  String get homeCustomization => 'Avalehe kohendamine';

  @override
  String get albumOfTheDay => 'Tänase päeva album';

  @override
  String get artistOfTheDay => 'Tänase päeva esitaja';

  @override
  String get shuffleAll => 'Sega kõik lood';

  @override
  String get history => 'Ajalugu';

  @override
  String get addWidgetToHome => 'Lisa vidin avalehele';

  @override
  String get noPlaylistsYet =>
      'Esitusloendeid veel pole. Saad neid lisada muusikakogust.';

  @override
  String get lastPlayed => 'Viimati esitatud';

  @override
  String get noHistoryYet =>
      'Siin pole veel midagi huvitavat. Kuula mõnda lugu.';

  @override
  String get allSongs => 'Kõik lood';

  @override
  String get song => 'Lugu';

  @override
  String get songs => 'Lood';

  @override
  String nSongs(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lugu',
      one: 'üks lugu',
      zero: 'lugusid pole',
    );
    return '$_temp0';
  }

  @override
  String get album => 'Album';

  @override
  String get albums => 'Albumid';

  @override
  String get artist => 'Esitaja';

  @override
  String get artists => 'Esitajad';

  @override
  String get playlist => 'Esitusloend';

  @override
  String get playlists => 'Esitusloendid';

  @override
  String get smartlist => 'Nutikas esitusloend';

  @override
  String get smartlists => 'Nutikad esitusloendid';

  @override
  String get noShuffle => 'Puudub (säilita senine segamisviis)';

  @override
  String get normalMode => 'Tavaline viis';

  @override
  String get shuffleMode => 'Segamisviis';

  @override
  String get favShuffleMode => 'Lemmikupõhine segamisviis';

  @override
  String get playlistNormalMode => 'Esita ülalt';

  @override
  String get playlistShuffleMode => 'Esita segatud järjestuses';

  @override
  String get playlistFavShuffleMode =>
      'Esita segatud järjestuses arvestades lemmikuid';

  @override
  String get name => 'Nimi';

  @override
  String get sortingFilterSettings => 'Järjestuse ja filtrite seadistused';

  @override
  String get maxNumberEntries => 'Maksimaalne kirjete arv';

  @override
  String get creationDate => 'Loomise kuupäev';

  @override
  String get changeDate => 'Muuda kuupäeva';

  @override
  String get lastTimePlayed => 'Viimase esitamise aeg';

  @override
  String get ascending => 'Järjesta kasvavalt';

  @override
  String get descending => 'Järjesta kahanevalt';

  @override
  String get both => 'Mõlemad';

  @override
  String get playlistsOnly => 'Vaid esitusloendid';

  @override
  String get smartlistsOnly => 'Vaid nutikad esitusloendid';

  @override
  String get displaySettings => 'Ekraani seadistused';

  @override
  String get addSmartlist => 'Lisa nutikas esitusloend';

  @override
  String get addPlaylist => 'Lisa esitusloend';

  @override
  String get createPlaylist => 'Loo esitusloend';

  @override
  String get editPlaylist => 'Muuda esitusloendit';

  @override
  String get customizeCover => 'Kohenda kaanepilti';

  @override
  String get cropSquare => 'Square';

  @override
  String get cropLandscape => 'Landscape';

  @override
  String get cropFree => 'Free';

  @override
  String get cropNone => 'No crop';

  @override
  String get cropOriginal => 'Original';

  @override
  String get resetCover => 'Reset Cover';

  @override
  String get playbackMode => 'Taasesituse režiim';

  @override
  String get excludeAllSongs => 'Välista vastavalt märgitud lood.';

  @override
  String get excludeInShuffle =>
      'Välista segatud režiimi jaoks vastavalt märgitud lood.';

  @override
  String get excludeAlways => 'Välista alatiseks vastavalt märgitud lood.';

  @override
  String get dontExclude => 'Ära välista ütegi lugu.';

  @override
  String get filterSettings => 'Filtrite seadistused';

  @override
  String filterLikes(int min, int max) {
    return 'Meeldimisi vahemikust $min kuni $max';
  }

  @override
  String get minPlayCount => 'Minimaalne esitamiste arv';

  @override
  String get maxPlayCount => 'Maksimaalne esitamiste arv';

  @override
  String get minYear => 'Väikseim aasta';

  @override
  String get maxYear => 'Suurim aasta';

  @override
  String selectArtistsExclude(int num) {
    return 'Vali välistatavad esitajad: $num on valitud.';
  }

  @override
  String selectArtistsInclude(int num) {
    return 'Vali kaasatavad esitajad: $num on valitud.';
  }

  @override
  String get includeAllArtists =>
      'Kui ühtegi pole valitud, kaasa kõik esitajad.';

  @override
  String get excludeArtists => 'Välista valitud esitajad';

  @override
  String get limitSongs => 'Piira lugusde arvu';

  @override
  String get orderSettings => 'Järjestuse seadistused';

  @override
  String get orderSettingsDescription =>
      'Olulisuse muutmiseks kohenda järjestust.';

  @override
  String get createSmartlist => 'Koosta nutikas esitusloend';

  @override
  String get editSmartlist => 'Muuda nutikat esitusloendit';

  @override
  String get play => 'Esita';

  @override
  String nSongsSelected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lugu on valitud',
      one: 'üks lugu on valitud',
      zero: 'ühtegi lugu pole valitud',
    );
    return '$_temp0';
  }

  @override
  String get playNext => 'Esita järgmisena';

  @override
  String get appendToQueued => 'Lisa käsitsi lisatud lugudele';

  @override
  String get addToQueue => 'Lisa esitusjärjekorda';

  @override
  String get disc => 'Plaat';

  @override
  String get blockFromLibrary => 'Eemalda ja blokeeri muusikakogust';

  @override
  String get highlights => 'Esiletõstetud';

  @override
  String get shuffle => 'Sega lood';

  @override
  String get selectArtists => 'Vali esitajad';

  @override
  String get removeFromQueue => 'Eemalda esitusjärjekorrast';

  @override
  String get currentlyPlaying => 'Hetkel kuulamisel';

  @override
  String nSongsInQueue(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'on $count lugu',
      one: 'on üks lugu',
      zero: 'pole lugusid',
    );
    return 'esitusjärjekorras $_temp0';
  }

  @override
  String moreAvailable(int num) {
    return 'veel $num on saadaval';
  }

  @override
  String get nameMustNotBeEmpty => 'Nimi ei tohi jääda tühjaks.';

  @override
  String get artistName => 'Esitaja nimi';

  @override
  String get likeCount => 'Meeldimisi';

  @override
  String get playCount => 'Esituskordi';

  @override
  String get songTitle => 'Loo pealkiri';

  @override
  String get year => 'Aasta';

  @override
  String get timeAdded => 'Lisamise aeg';

  @override
  String get addToPlaylist => 'Lisa esitusloendisse';

  @override
  String get createPlaylistFromSongs => 'Create playlist from songs';

  @override
  String nSongsFrom(String name, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: 'One song',
      zero: 'No songs',
    );
    return '$_temp0 from $name';
  }

  @override
  String get removeFromPlaylist => 'Eemalda esitusloendist';

  @override
  String get handling => 'Handling';

  @override
  String swipeThreshold(int percentage) {
    return 'Threshold for swipe gestures: $percentage%';
  }

  @override
  String get swipeFurtherToRemove => 'Keep swiping to remove';

  @override
  String get releaseToRemove => 'Release to remove';

  @override
  String songRemoved(String title) {
    return '“$title” removed';
  }

  @override
  String homeWidgetRemoved(String title) {
    return '“$title” removed';
  }

  @override
  String nSongsRemoved(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: 'One song',
    );
    return '$_temp0 removed';
  }

  @override
  String get undo => 'Undo';

  @override
  String get undoNotPossible => 'This can\'t be undone anymore.';

  @override
  String get cancel => 'Katkesta';

  @override
  String get nextUp => 'Järgmiseks esitamisel';

  @override
  String get previousSong => 'eelmine';

  @override
  String playedNTimes(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'esitatud $count korda',
      one: 'esitatud üks kord',
      zero: 'pole veel esitatud',
    );
    return '$_temp0';
  }

  @override
  String get alwaysPlayPrevious => 'Alati esita eelmine lugu enne';

  @override
  String get alwaysPlayNext => 'Alati esita järgmine lugu hiljem';

  @override
  String get dontExcludeSong => 'Ära välista seda lugu.';

  @override
  String get excludeShuffleAllSong => 'Välista lugude segamisel.';

  @override
  String get excludeShuffleSong => 'Välista segamisel.';

  @override
  String get alwaysExcludeSong => 'Välista alati see lugu.';

  @override
  String get welcomeToMucke => 'Tere tulemast, see on mucke!';

  @override
  String get setupLibrary => 'Seadista muusikakogu';

  @override
  String get setupLibraryDescription =>
      'Vali kaustad, lubatud faililaiendid, jne.';

  @override
  String get importData => 'Impordi andmeid';

  @override
  String get importDataDescription =>
      'Impordi oma andmed varasemast mucke paigaldusest.';

  @override
  String get yourLibrary => 'Sinu muusikakogu:';

  @override
  String get scan => 'Skaneeri';

  @override
  String get noFoldersSelected => 'Sa pole veel ühtegi kausta valinud.';

  @override
  String get addFolder => 'Lisa kaust';

  @override
  String get availableFromImport => 'Imporditud andmetest on saadaval:';

  @override
  String get use => 'Kasuta';

  @override
  String get reset => 'Lähtesta';

  @override
  String get blockedFilesDescription =>
      'Blokeeritud failid imporditud andmetest. Muusikakogu skaneerimisest jäetakse välja ainult täpsed vasteid. Lisafaile saad hiljem rakenduses blokeerida.';

  @override
  String get importLibData => 'Impordi muusikakogu andmed';

  @override
  String get songMetaData => 'Lugude metateave';

  @override
  String metaDataAvailable(int num) {
    return 'Saadaval on $num loo metateave';
  }

  @override
  String get metaDataDescription => 'Impordi meeldimised, blokeerimised, jne.';

  @override
  String get imported => 'Imporditud';

  @override
  String get importVerb => 'Impordi';

  @override
  String get miscellaneous => 'Varia';

  @override
  String get exportData => 'Ekspordi andmed';

  @override
  String get saveLogFiles => 'Salvesta logifaile';

  @override
  String get saveLogFilesDescription =>
      'Järgnevaga luuakse alamkaust logifailidega.';

  @override
  String logFilesSavedTo(String path) {
    return 'Logifail on salvestatud asukohta:\n$path';
  }

  @override
  String get logFilesSaveFailed => 'Logifailide salvestamine ei õnnestunud!';

  @override
  String get exportDescription =>
      'Vali andmed, mida tahad eksportida. Vaikimisi eksporditakse kõik. Lisaks saad valida kausta, kuhu ekspordifail salvestatakse.';

  @override
  String get songsAlbumsArtists => 'Lood, albumid ja esitajad';

  @override
  String get customCovers => 'Custom cover images';

  @override
  String customCoversAvailable(int num) {
    return '$num custom covers available';
  }

  @override
  String get customCoversDescription => 'Restore custom cover images.';

  @override
  String get librarySettings => 'Muusikakogu seadistused';

  @override
  String dataExportedTo(String path) {
    return 'Andmed on eksporditud kausta:\n$path';
  }

  @override
  String get dataExportFailed => 'Andmete eksportimine ei õnnestunud!';

  @override
  String get dataImportFailed => 'Data import failed!';

  @override
  String get yourPlaylists => 'Sinu esitusloendid';

  @override
  String get systemSettings => 'Süsteemi seadistused';

  @override
  String get batteryExplanation =>
      'Alates Androidi 12-st versioonist akukasutuse optimeerimine tekitab helifookuse kaotamisel (näiteks kõne ajal) teavituste vea. Optimeerimise keelamine lahendab selle vea.';

  @override
  String get openBattery => 'Ava akukasutuse seadistused';

  @override
  String get disableBattery =>
      'Lülita akukasutuse optimeerimine mucke jaoks välja.';

  @override
  String get disableBatteryDescription =>
      'Akukasutuse optimeerimise väljalülitamisega võid lahendada võimalikke teavituse vigu.';

  @override
  String get disabledBattery => 'Akukasutuse optimeerimine on lülitatud välja.';

  @override
  String get manageExternalExplanation =>
      'Selle õiguse lubamine parandab märgatakselt muusikakogu loomisel skaneerimise kiirust. Muus osas rakenduse toimimine ei muutu.';

  @override
  String get grantManagePermission =>
      'Anna õigused kõikide failide haldamiseks.';

  @override
  String get managePermissionSubtitle =>
      'Õiguste keelamisel see rakendus käivitub uuesti.';

  @override
  String get favorites => 'Lemmikud';

  @override
  String get favoritesDesc => 'Sisaldab lugusid, mis sulle meeldivad.';

  @override
  String get newlyAdded => 'Äsjalisatud';

  @override
  String get newlyAddedDesc => 'Sisaldab 100 viimatilisatud lugu.';

  @override
  String get back => 'Tagasi';

  @override
  String get next => 'Järgmine';

  @override
  String get finish => 'Lõpeta';

  @override
  String get errorReadData => 'Viga andmefaili laadmisel.';

  @override
  String get errorSetCover => 'Could not set the cover image.';

  @override
  String get createSmartlists => 'Loo nutikaid esitusloendeid';

  @override
  String get createSmartlistsDesc =>
      'Parema kuulamiskogemuse nimel koosta soovitatud nutikaid esitusloendeid. Neid saad hiljem oma maitse järgi kohendada.';

  @override
  String get create => 'Loo';

  @override
  String get created => 'Loodud';

  @override
  String get viewLyrics => 'Näita laulusõnu';

  @override
  String get whatsNew => 'Mida on meil uut';

  @override
  String whatsNewInVersion(String version) {
    return 'Mida uut on versioonis $version';
  }

  @override
  String get whatsNewDescription => 'Siin on selle versiooni muudatused.';

  @override
  String get autoDismissWhatsNew => 'Loobu automaatselt';

  @override
  String get autoDismissWhatsNewDescription =>
      'Peale uue versiooni teabe vaatamist peida see vidin avalehelt.';

  @override
  String get dismiss => 'Loobu';

  @override
  String get releaseNoteAdded => 'Uus';

  @override
  String get releaseNoteChanged => 'Muudatused';

  @override
  String get releaseNoteFixed => 'Parandused';
}
