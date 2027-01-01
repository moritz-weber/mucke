// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class L10nIt extends L10n {
  L10nIt([String locale = 'it']) : super(locale);

  @override
  String get home => 'Home';

  @override
  String get customizeHomePage => 'Personalizza Pagina Home';

  @override
  String get settings => 'Impostazioni';

  @override
  String get noSongsYet =>
      'Sembra che tu non abbia alcuna canzone nella tua libreria: Vai nelle impostazioni, aggiungi le tue cartelle della musica, e aggiorna la tua libreria.';

  @override
  String get library => 'Libreria';

  @override
  String get search => 'Ricerca';

  @override
  String get updateLibrary => 'Aggiorna libreria';

  @override
  String get rescanAll => 'Rescan all files (slow)';

  @override
  String artistsAlbumsSongs(int artistCount, int albumCount, int songCount) {
    return '$artistCount artisti, $albumCount album, $songCount canzoni';
  }

  @override
  String get scanSuccessful => 'Library scan completed.';

  @override
  String scanFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count scan failures',
      one: '1 scan failure',
    );
    return '$_temp0';
  }

  @override
  String get scanPermissionDenied =>
      'Audio permission required to scan the library.';

  @override
  String get scanErrorDetails => 'Details';

  @override
  String get scanFailures => 'Scan failures';

  @override
  String get scanFailureStage => 'Stage';

  @override
  String get scanStageMetadata => 'Metadata';

  @override
  String get scanStageAlbumArt => 'Album art';

  @override
  String get scanStageAccentColor => 'Accent color';

  @override
  String get scanStagePermission => 'Permission';

  @override
  String get scanErrorMetadata => 'Metadata could not be read.';

  @override
  String get scanErrorAlbumArt => 'Album art could not be read.';

  @override
  String get scanErrorAccentColor => 'Accent color could not be generated.';

  @override
  String get scanErrorPermission => 'Audio permission was denied.';

  @override
  String get manageLibraryFolders => 'Gestisci cartelle libreria';

  @override
  String get allowedFileExtensions => 'Estensioni file permesse';

  @override
  String get allowedFileExtensionsDescription =>
      'Una lista separata da virgola di estensioni file permesse. Maiuscolo o minuscolo non importa. Se non sei certo di quello che stai facendo, limitati a usare quelle predefinite.';

  @override
  String get artistCoverFileStems => 'Artist picture file names';

  @override
  String get artistCoverFileStemsDescription =>
      'A comma-separated list of file names used to find artist pictures. The default is \'artist\'. Supported extensions are jpg, jpeg, png, and webp. Lower- or uppercase doesn\'t matter.';

  @override
  String get manageBlockedFiles => 'Gestisci file bloccati';

  @override
  String numberOfBlockedFiles(int blockedFiles) {
    return 'Numero di file bloccati al momento: $blockedFiles';
  }

  @override
  String get playback => 'Riproduzione';

  @override
  String get playAlbumsInOrder => 'Riproduci album in ordine';

  @override
  String get playAlbumsInOrderDescription =>
      'Quando clicchi una canzone in un album, le canzoni saranno riprodotte in ordine invece di mantenere la modalità di riproduzione precedente.';

  @override
  String countSongsPlayed(int percentage) {
    return 'Considera le canzoni riprodotte dopo il: $percentage%';
  }

  @override
  String get libraryFolders => 'Cartelle Libreria';

  @override
  String get blockedFiles => 'File Bloccati';

  @override
  String get homeCustomization => 'Personalizzazione Home';

  @override
  String get albumOfTheDay => 'Album del Giorno';

  @override
  String get artistOfTheDay => 'Artista del Giorno';

  @override
  String get shuffleAll => 'Mischia Tutto';

  @override
  String get history => 'Cronologia';

  @override
  String get addWidgetToHome => 'Aggiungi un Widget alla Tua Schermata Home';

  @override
  String get noPlaylistsYet =>
      'Ancora nessuna playlist. Puoi aggiungerle nella libreria.';

  @override
  String get lastPlayed => 'Ultime riproduzioni';

  @override
  String get noHistoryYet => 'Ancora niente da vedere qui. Riproduci qualcosa.';

  @override
  String get allSongs => 'Tutte le Canzoni';

  @override
  String get song => 'Canzone';

  @override
  String get songs => 'Canzoni';

  @override
  String nSongs(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canzoni',
      one: 'una canzone',
      zero: 'nessuna canzone',
    );
    return '$_temp0';
  }

  @override
  String get album => 'Album';

  @override
  String get albums => 'Album';

  @override
  String get artist => 'Artista';

  @override
  String get artists => 'Artisti';

  @override
  String get playlist => 'Playlist';

  @override
  String get playlists => 'Playlist';

  @override
  String get smartlist => 'Lista intelligente';

  @override
  String get smartlists => 'Liste intelligenti';

  @override
  String get noShuffle => 'Nessuna (mantieni la modalità casuale corrente)';

  @override
  String get normalMode => 'Modalità normale';

  @override
  String get shuffleMode => 'Modalità casuale';

  @override
  String get favShuffleMode => 'Modalità casuale preferiti';

  @override
  String get playlistNormalMode => 'Play from the top';

  @override
  String get playlistShuffleMode => 'Start shuffle playback';

  @override
  String get playlistFavShuffleMode => 'Start favorite shuffle playback';

  @override
  String get name => 'Nome';

  @override
  String get sortingFilterSettings => 'Impostazioni ordinamento e filtri';

  @override
  String get maxNumberEntries => 'Numero massimo di elementi';

  @override
  String get creationDate => 'Data di creazione';

  @override
  String get changeDate => 'Data di modifica';

  @override
  String get lastTimePlayed => 'Data dell\'ultima riproduzione';

  @override
  String get ascending => 'Crescente';

  @override
  String get descending => 'Decrescente';

  @override
  String get both => 'Entrambe';

  @override
  String get playlistsOnly => 'Solo playlist';

  @override
  String get smartlistsOnly => 'Solo liste intelligenti';

  @override
  String get displaySettings => 'Impostazioni visualizzazione';

  @override
  String get addSmartlist => 'Aggiungi una lista intelligente';

  @override
  String get addPlaylist => 'Aggiungi una playlist';

  @override
  String get createPlaylist => 'Crea una playlist';

  @override
  String get editPlaylist => 'Modifica la playlist';

  @override
  String get customizeCover => 'Personalizza la copertina';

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
  String get playbackMode => 'Modalità riproduzione';

  @override
  String get excludeAllSongs =>
      'Escudi tutte le canzoni contrassegnate per l\'esclusione.';

  @override
  String get excludeInShuffle =>
      'Escludi tutte le canzoni contrassegnate per l\'esclusione in modalità casuale.';

  @override
  String get excludeAlways =>
      'Escludi solo le canzoni contrassegnate con \"escludi sempre\".';

  @override
  String get dontExclude => 'Non escludere alcuna canzone.';

  @override
  String get filterSettings => 'Impostazioni Filtro';

  @override
  String filterLikes(int min, int max) {
    return '\"Mi piace\" tra $min e $max';
  }

  @override
  String get minPlayCount => 'Numero riproduzioni minimo';

  @override
  String get maxPlayCount => 'Numero riproduzioni massimo';

  @override
  String get minYear => 'Anno minimo';

  @override
  String get maxYear => 'Anno massimo';

  @override
  String selectArtistsExclude(int num) {
    return 'Seleziona artisti da escludere: $num selezionati.';
  }

  @override
  String selectArtistsInclude(int num) {
    return 'Seleziona artisti da includere: $num selezionati.';
  }

  @override
  String get includeAllArtists =>
      'Includi tutti gli artisti se nessuno è selezionato.';

  @override
  String get excludeArtists => 'Escludi artisti selezionati';

  @override
  String get limitSongs => 'Limita numero di canzoni';

  @override
  String get orderSettings => 'Impostazioni ordinamento';

  @override
  String get orderSettingsDescription =>
      'Riordina le opzioni per cambiare le priorità.';

  @override
  String get createSmartlist => 'Crea una lista intelligente';

  @override
  String get editSmartlist => 'Modifica la lista intelligente';

  @override
  String get play => 'Riproduci';

  @override
  String nSongsSelected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canzoni selezionate',
      one: 'una canzone selezionata',
      zero: 'nessuna canzone selezionata',
    );
    return '$_temp0';
  }

  @override
  String get playNext => 'Riproduci successiva';

  @override
  String get appendToQueued =>
      'Aggiungi alle canzoni messe in coda manualmente';

  @override
  String get addToQueue => 'Aggiungi alla coda';

  @override
  String get disc => 'Disco';

  @override
  String get blockFromLibrary => 'Rimuovi e blocca dalla libreria';

  @override
  String get highlights => 'In evidenza';

  @override
  String get shuffle => 'Casuale';

  @override
  String get selectArtists => 'Seleziona artisti';

  @override
  String get removeFromQueue => 'Rimuovi dalla coda';

  @override
  String get currentlyPlaying => 'In riproduzione';

  @override
  String nSongsInQueue(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canzoni',
      one: 'una canzone',
      zero: 'nessuna canzone',
    );
    return '$_temp0 in coda';
  }

  @override
  String moreAvailable(int num) {
    return 'altre $num disponibili';
  }

  @override
  String get nameMustNotBeEmpty => 'Il nome non può essere vuoto.';

  @override
  String get artistName => 'Nome artista';

  @override
  String get likeCount => 'Numero \"mi piace\"';

  @override
  String get playCount => 'Numero riproduzioni';

  @override
  String get songTitle => 'Titolo canzone';

  @override
  String get year => 'Anno';

  @override
  String get timeAdded => 'Data di aggiunta';

  @override
  String get addToPlaylist => 'Aggiungi a playlist';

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
  String get removeFromPlaylist => 'Rimuovi da playlist';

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
  String get cancel => 'Annulla';

  @override
  String get nextUp => 'Avanti';

  @override
  String get previousSong => 'precendente';

  @override
  String playedNTimes(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'riprodotta $count volte',
      one: 'riprodotta una volta',
      zero: 'non ancora riprodotta',
    );
    return '$_temp0';
  }

  @override
  String get alwaysPlayPrevious =>
      'Riproduci sempre prima la canzone precedente';

  @override
  String get alwaysPlayNext => 'Riproduci sempre la canzone successiva dopo';

  @override
  String get dontExcludeSong => 'Non escludere questa canzone.';

  @override
  String get excludeShuffleAllSong =>
      'Escludi quando si mischiano tutte le canzoni.';

  @override
  String get excludeShuffleSong => 'Escludi quando in modalità casuale.';

  @override
  String get alwaysExcludeSong => 'Escludi sempre questa canzone.';

  @override
  String get welcomeToMucke => 'Benvenuti a mucke!';

  @override
  String get setupLibrary => 'Configura Libreria';

  @override
  String get setupLibraryDescription =>
      'Seleziona cartelle, estensioni file incluse, ecc.';

  @override
  String get importData => 'Importa dati';

  @override
  String get importDataDescription =>
      'Importa i tuoi dati da un\'installazione mucke precedente.';

  @override
  String get yourLibrary => 'La Tua Libreria:';

  @override
  String get scan => 'Scansiona';

  @override
  String get noFoldersSelected => 'Ancora nessuna cartella selezionata.';

  @override
  String get addFolder => 'Aggiungi cartella';

  @override
  String get availableFromImport => 'Disponibile da dati importati:';

  @override
  String get use => 'Usa';

  @override
  String get reset => 'Reset';

  @override
  String get blockedFilesDescription =>
      'File bloccati dai dati importati. Solo i riscontri esatti saranno esclusi dalla scansione della libreria. Altri file possono essere bloccati più tardi nell\'app.';

  @override
  String get importLibData => 'Importa Dati Libreria';

  @override
  String get songMetaData => 'Metadati Canzone';

  @override
  String metaDataAvailable(int num) {
    return 'Metadati per $num canzoni disponibili';
  }

  @override
  String get metaDataDescription => 'Importa \"mi piace\", blocchi ecc.';

  @override
  String get imported => 'Importato';

  @override
  String get importVerb => 'Importa';

  @override
  String get miscellaneous => 'Miscellanea';

  @override
  String get exportData => 'Esporta dati';

  @override
  String get saveLogFiles => 'Save log files';

  @override
  String get saveLogFilesDescription =>
      'This creates a subfolder with the log files in it.';

  @override
  String logFilesSavedTo(String path) {
    return 'Log files saved to:\n$path';
  }

  @override
  String get logFilesSaveFailed => 'Saving log files failed!';

  @override
  String get exportDescription =>
      'Seleziona i dati che vuoi esportare. Di base, tutto è esportato. Quando esporti, puoi selezionare una cartella in cui il file è salvato.';

  @override
  String get songsAlbumsArtists => 'Canzoni, Album, e Artisti';

  @override
  String get customCovers => 'Custom cover images';

  @override
  String customCoversAvailable(int num) {
    return '$num custom covers available';
  }

  @override
  String get customCoversDescription => 'Restore custom cover images.';

  @override
  String get librarySettings => 'Impostazioni Libreria';

  @override
  String dataExportedTo(String path) {
    return 'Dati esportati a:\n$path';
  }

  @override
  String get dataExportFailed => 'Esportazione dati fallita!';

  @override
  String get dataImportFailed => 'Data import failed!';

  @override
  String get yourPlaylists => 'Le Tue Playlist';

  @override
  String get systemSettings => 'Impostazioni di Sistema';

  @override
  String get batteryExplanation =>
      'Da Android 12 in poi, l\'ottimizzazione batteria causa un errore con la notifica dopo aver perso il focus dell\'audio, per esempio quando si riceve una chiamata. Disabilitare l\'ottimizzazione per mucke risolve il problema.';

  @override
  String get openBattery => 'Apri impostazioni batteria';

  @override
  String get disableBattery =>
      'Disabilita l\'ottimizzazione per mucke per risolvere problemi di notifiche.';

  @override
  String get disableBatteryDescription =>
      'Disabling battery optimization can solve potential notification issues.';

  @override
  String get disabledBattery => 'L\'ottimizzazione batteria è disabilitata.';

  @override
  String get manageExternalExplanation =>
      'Garantire questo permesso può migliorare significativamente la velocità della libreria. Non cambia il comportamento dell\'app in altri modi.';

  @override
  String get grantManagePermission => 'Dai permesso di gestire tutti i file.';

  @override
  String get managePermissionSubtitle =>
      'Revocare il permesso risulterà in un riavvio dell\'app.';

  @override
  String get favorites => 'Preferiti';

  @override
  String get favoritesDesc => 'Contiene tutte le canzoni che ti piacciono.';

  @override
  String get newlyAdded => 'Aggiunte di recente';

  @override
  String get newlyAddedDesc =>
      'Contiene le 100 canzoni che sono state aggiunte per ultime.';

  @override
  String get back => 'Indietro';

  @override
  String get next => 'Prossima';

  @override
  String get finish => 'Fine';

  @override
  String get errorReadData => 'Errore nella lettura del file di dati.';

  @override
  String get errorSetCover => 'Could not set the cover image.';

  @override
  String get createSmartlists => 'Crea liste intelligenti';

  @override
  String get createSmartlistsDesc =>
      'Crea liste intelligenti consigliate per migliorare la tua esperienza di ascolto. Puoi personalizzare queste liste più tardi.';

  @override
  String get create => 'Crea';

  @override
  String get created => 'Creato';

  @override
  String get viewLyrics => 'View lyrics';

  @override
  String get whatsNew => 'What\'s new';

  @override
  String whatsNewInVersion(String version) {
    return 'What\'s new in $version';
  }

  @override
  String get whatsNewDescription => 'Here is what changed in this version.';

  @override
  String get autoDismissWhatsNew => 'Dismiss automatically';

  @override
  String get autoDismissWhatsNewDescription =>
      'Hide this widget from the home page after the release notes have been viewed.';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get releaseNoteAdded => 'New';

  @override
  String get releaseNoteChanged => 'Changed';

  @override
  String get releaseNoteFixed => 'Fixed';
}
