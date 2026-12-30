// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get firstMoveHint => 'Drag a piece onto the board';

  @override
  String get summaryNoCombo => 'No combos';

  @override
  String get expandWindow => 'Enlarge the window to keep playing.';

  @override
  String get mediaWriteFailed =>
      'Couldn’t save a copy on this device. Check free space and try again.';

  @override
  String get pieceDoesNotFit => 'No space';

  @override
  String get viewBoard => 'View final board';

  @override
  String get noMoves => 'None of the remaining pieces fit on the board.';

  @override
  String get saveWarningTitle => 'Save failed';

  @override
  String get howToPlay => 'How to play';

  @override
  String get helpDrag =>
      'Drag pieces to empty cells. To cancel, lift your finger over the center of the tray. Place all three pieces to get a new set.';

  @override
  String get helpLines =>
      'Fill a row or column to clear it. Each cell you place earns 1 point.';

  @override
  String get helpCombo =>
      'One line adds 10 points. Two at once add 30. Clear lines on consecutive moves to multiply the bonus up to ×5.';

  @override
  String get helpEnd =>
      'Dimmed pieces don’t fit yet. The game ends when none of the remaining pieces fit.';

  @override
  String get loadFailed => 'Couldn’t load local game data. Please try again.';

  @override
  String get settingsSaveFailed => 'Couldn’t save settings.';

  @override
  String get newRecord => 'New best!';

  @override
  String get bestSaveFailed => 'Couldn’t save your best score.';

  @override
  String get bestResetFailed => 'Couldn’t reset your best score.';

  @override
  String get saveFailed =>
      'Save failed. Progress may be lost when you close the game.';

  @override
  String get retrySave => 'Retry';

  @override
  String get newGame => 'New game';

  @override
  String get newGameTitle => 'Start a new game?';

  @override
  String get newGameWarning =>
      'Your current game will be lost. Your best score will stay.';

  @override
  String get appTitle => 'Block Grid';

  @override
  String get play => 'Play';

  @override
  String get score => 'Score';

  @override
  String get best => 'Best';

  @override
  String get restart => 'Restart';

  @override
  String get supportAuthor => 'Support the author';

  @override
  String get supportError => 'Could not open the support page';

  @override
  String get gameOver => 'Game over';

  @override
  String get playAgain => 'Play again';

  @override
  String get backToMenu => 'Menu';

  @override
  String scoreValue(int score) {
    return 'Score: $score';
  }

  @override
  String bestValue(int best) {
    return 'Best: $best';
  }

  @override
  String comboLabel(int count) {
    return 'Combo ×$count';
  }

  @override
  String get settings => 'Settings';

  @override
  String get sectionGameFeel => 'Game feel';

  @override
  String get settingsHaptics => 'Vibration';

  @override
  String get settingsAnimations => 'Animations';

  @override
  String get settingsPreviewLines => 'Line highlight';

  @override
  String get sectionLanguage => 'Language';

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
  String get sectionData => 'Data';

  @override
  String get statistics => 'Statistics';

  @override
  String get finishedGames => 'Games finished';

  @override
  String get playTime => 'Time played';

  @override
  String get totalLines => 'Lines cleared';

  @override
  String get bestCombo => 'Best combo';

  @override
  String get statsSaveFailed => 'Could not save statistics.';

  @override
  String get enableMusic => 'Turn music on';

  @override
  String get disableMusic => 'Turn music off';

  @override
  String get resetBest => 'Reset best score';

  @override
  String get resetBestTitle => 'Reset best score?';

  @override
  String get resetBestBody =>
      'Your best score will be permanently erased. Your settings will stay unchanged.';

  @override
  String get cancel => 'Cancel';

  @override
  String get reset => 'Reset';

  @override
  String get sectionAbout => 'About';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get sectionSound => 'Sound';

  @override
  String get settingsSfx => 'Sound effects';

  @override
  String get settingsSfxVolume => 'Effects volume';

  @override
  String get settingsMusic => 'Music';

  @override
  String get settingsMusicVolume => 'Music volume';

  @override
  String volumePercent(int value) {
    return '$value%';
  }

  @override
  String get sectionCustomSounds => 'Custom sounds';

  @override
  String get soundPlace => 'Block placement';

  @override
  String get soundClear => 'Line clear';

  @override
  String get soundLose => 'Game over';

  @override
  String get soundStandard => 'Standard';

  @override
  String get previewSound => 'Preview';

  @override
  String get chooseSound => 'Choose file';

  @override
  String get resetSound => 'Reset to standard';

  @override
  String get customSoundError => 'Couldn’t play this sound. Try again.';

  @override
  String get audioTooLargeError => 'Audio file is too large (max 5 MB).';

  @override
  String get audioUnsupportedError =>
      'Unsupported or damaged audio file. Use MP3, WAV, OGG, or M4A.';

  @override
  String get sectionAppearance => 'Appearance';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeGradient => 'Gradient';

  @override
  String get backgroundPreview => 'Background preview';

  @override
  String get backgroundCustom => 'Custom background';

  @override
  String get backgroundStandard => 'Built-in theme background';

  @override
  String get chooseBackground => 'Choose background';

  @override
  String get removeBackground => 'Remove custom background';

  @override
  String get backgroundTooLargeError =>
      'Choose an image up to 10 MB and 40 megapixels.';

  @override
  String get backgroundInvalidError =>
      'Could not read this image. Use JPG, PNG, or WebP.';

  @override
  String get resume => 'Continue';

  @override
  String get runSummaryTitle => 'Run summary';

  @override
  String summaryLines(int count) {
    return 'Lines cleared: $count';
  }

  @override
  String summaryMaxCombo(int count) {
    return 'Max combo: ×$count';
  }

  @override
  String summaryTime(String time) {
    return 'Time: $time';
  }

  @override
  String summaryPieces(int count) {
    return 'Pieces placed: $count';
  }

  @override
  String get sectionDifficulty => 'Difficulty';

  @override
  String get difficultyHint =>
      'The first two sets have no hard pieces. Adaptation adjusts the mix as you play. With it off, the base odds are 50% easy, 35% medium and 15% hard.';

  @override
  String get difficultyOff => 'Off';

  @override
  String get difficultyWeak => 'Weak';

  @override
  String get difficultyMedium => 'Medium';

  @override
  String get difficultyStrong => 'Strong';
}
