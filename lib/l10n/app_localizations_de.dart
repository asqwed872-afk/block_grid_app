// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get firstMoveHint => 'Ziehe eine Form aufs Spielfeld';

  @override
  String get summaryNoCombo => 'Keine Combo';

  @override
  String get expandWindow => 'Vergrößere das Fenster, um weiterzuspielen.';

  @override
  String get mediaWriteFailed =>
      'Die Kopie konnte nicht gespeichert werden. Prüfe den freien Speicherplatz und versuche es erneut.';

  @override
  String get pieceDoesNotFit => 'Kein Platz';

  @override
  String get viewBoard => 'Spielfeld ansehen';

  @override
  String get noMoves =>
      'Keine der übrigen Formen passt mehr auf das Spielfeld.';

  @override
  String get saveWarningTitle => 'Speicherfehler';

  @override
  String get howToPlay => 'Spielregeln';

  @override
  String get helpDrag =>
      'Ziehe die Formen auf freie Felder. Zum Abbrechen lass in der Mitte der Ablage los. Nach drei Formen bekommst du neue.';

  @override
  String get helpLines =>
      'Fülle eine Reihe oder Spalte, um sie zu entfernen. Jedes gesetzte Feld bringt 1 Punkt.';

  @override
  String get helpCombo =>
      'Eine Linie bringt 10 Extrapunkte, zwei auf einmal 30. Entferne in mehreren Zügen hintereinander Linien, um den Bonus bis auf das Fünffache zu steigern.';

  @override
  String get helpEnd =>
      'Blasse Formen passen gerade nicht. Das Spiel endet, wenn keine der übrigen Formen mehr passt.';

  @override
  String get loadFailed =>
      'Lokale Spieldaten konnten nicht geladen werden. Bitte versuche es erneut.';

  @override
  String get settingsSaveFailed =>
      'Einstellungen konnten nicht gespeichert werden.';

  @override
  String get newRecord => 'Neuer Rekord!';

  @override
  String get bestSaveFailed => 'Rekord konnte nicht gespeichert werden.';

  @override
  String get bestResetFailed => 'Rekord konnte nicht zurückgesetzt werden.';

  @override
  String get saveFailed =>
      'Speichern fehlgeschlagen. Beim Beenden kann Fortschritt verloren gehen.';

  @override
  String get retrySave => 'Erneut versuchen';

  @override
  String get newGame => 'Neues Spiel';

  @override
  String get newGameTitle => 'Neues Spiel starten?';

  @override
  String get newGameWarning =>
      'Das aktuelle Spiel geht verloren. Dein Rekord bleibt erhalten.';

  @override
  String get appTitle => 'Blockraster';

  @override
  String get play => 'Spielen';

  @override
  String get score => 'Punkte';

  @override
  String get best => 'Rekord';

  @override
  String get restart => 'Neustart';

  @override
  String get supportAuthor => 'Autor unterstützen';

  @override
  String get supportError =>
      'Die Unterstützungsseite konnte nicht geöffnet werden';

  @override
  String get gameOver => 'Spiel beendet';

  @override
  String get playAgain => 'Erneut spielen';

  @override
  String get backToMenu => 'Zum Menü';

  @override
  String scoreValue(int score) {
    return 'Punkte: $score';
  }

  @override
  String bestValue(int best) {
    return 'Rekord: $best';
  }

  @override
  String comboLabel(int count) {
    return 'Combo ×$count';
  }

  @override
  String get settings => 'Einstellungen';

  @override
  String get sectionGameFeel => 'Spielgefühl';

  @override
  String get settingsHaptics => 'Vibration';

  @override
  String get settingsAnimations => 'Animationen';

  @override
  String get settingsPreviewLines => 'Linienhervorhebung';

  @override
  String get sectionLanguage => 'Sprache';

  @override
  String get languageSystem => 'System';

  @override
  String get languageRussian => 'Русский';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languagePortuguese => 'Português';

  @override
  String get languagePortugueseBr => 'Português (Brasil)';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageFrench => 'Français';

  @override
  String get sectionData => 'Daten';

  @override
  String get statistics => 'Statistik';

  @override
  String get finishedGames => 'Beendete Spiele';

  @override
  String get playTime => 'Spielzeit';

  @override
  String get totalLines => 'Abgeräumte Linien';

  @override
  String get bestCombo => 'Beste Kombo';

  @override
  String get statsSaveFailed => 'Statistik konnte nicht gespeichert werden.';

  @override
  String get enableMusic => 'Musik einschalten';

  @override
  String get disableMusic => 'Musik ausschalten';

  @override
  String get resetBest => 'Rekord zurücksetzen';

  @override
  String get resetBestTitle => 'Rekord zurücksetzen?';

  @override
  String get resetBestBody =>
      'Dein Bestwert wird dauerhaft gelöscht. Deine Einstellungen bleiben unverändert.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get reset => 'Zurücksetzen';

  @override
  String get sectionAbout => 'Über die App';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get sectionSound => 'Ton';

  @override
  String get settingsSfx => 'Soundeffekte';

  @override
  String get settingsSfxVolume => 'Effektlautstärke';

  @override
  String get settingsMusic => 'Musik';

  @override
  String get settingsMusicVolume => 'Musiklautstärke';

  @override
  String volumePercent(int value) {
    return '$value%';
  }

  @override
  String get sectionCustomSounds => 'Eigene Töne';

  @override
  String get soundPlace => 'Block setzen';

  @override
  String get soundClear => 'Linie leeren';

  @override
  String get soundLose => 'Spielende';

  @override
  String get soundStandard => 'Standard';

  @override
  String get previewSound => 'Anhören';

  @override
  String get chooseSound => 'Datei wählen';

  @override
  String get resetSound => 'Auf Standard zurücksetzen';

  @override
  String get customSoundError =>
      'Dieser Ton konnte nicht abgespielt werden. Versuche es erneut.';

  @override
  String get audioTooLargeError => 'Audiodatei ist zu groß (max. 5 MB).';

  @override
  String get audioUnsupportedError =>
      'Nicht unterstützte oder beschädigte Audiodatei. Verwende MP3, WAV, OGG oder M4A.';

  @override
  String get sectionAppearance => 'Darstellung';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeGradient => 'Verlauf';

  @override
  String get backgroundPreview => 'Hintergrundvorschau';

  @override
  String get backgroundCustom => 'Eigener Hintergrund';

  @override
  String get backgroundStandard => 'Hintergrund des eingebauten Designs';

  @override
  String get chooseBackground => 'Hintergrund wählen';

  @override
  String get removeBackground => 'Eigenen Hintergrund entfernen';

  @override
  String get backgroundTooLargeError =>
      'Wähle ein Bild mit höchstens 10 MB und 40 Megapixeln.';

  @override
  String get backgroundInvalidError =>
      'Bild konnte nicht gelesen werden. Verwende JPG, PNG oder WebP.';

  @override
  String get resume => 'Fortsetzen';

  @override
  String get runSummaryTitle => 'Lauf-Zusammenfassung';

  @override
  String summaryLines(int count) {
    return 'Gelöschte Linien: $count';
  }

  @override
  String summaryMaxCombo(int count) {
    return 'Max. Combo: ×$count';
  }

  @override
  String summaryTime(String time) {
    return 'Zeit: $time';
  }

  @override
  String summaryPieces(int count) {
    return 'Platzierte Teile: $count';
  }

  @override
  String get sectionDifficulty => 'Schwierigkeit';

  @override
  String get difficultyHint =>
      'Die ersten beiden Dreiergruppen enthalten keine schweren Formen. Die Anpassung verändert die Verteilung im Spiel. Ohne sie gelten 50 % für leichte, 35 % für mittlere und 15 % für schwere Formen als Grundwerte.';

  @override
  String get difficultyOff => 'Aus';

  @override
  String get difficultyWeak => 'Schwach';

  @override
  String get difficultyMedium => 'Mittel';

  @override
  String get difficultyStrong => 'Stark';
}
