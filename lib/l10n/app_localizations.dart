import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
    Locale('es'),
    Locale('pt', 'BR'),
    Locale('pt'),
    Locale('de'),
    Locale('fr'),
  ];

  /// No description provided for @firstMoveHint.
  ///
  /// In en, this message translates to:
  /// **'Drag a piece onto the board'**
  String get firstMoveHint;

  /// No description provided for @summaryNoCombo.
  ///
  /// In en, this message translates to:
  /// **'No combos'**
  String get summaryNoCombo;

  /// No description provided for @expandWindow.
  ///
  /// In en, this message translates to:
  /// **'Enlarge the window to keep playing.'**
  String get expandWindow;

  /// No description provided for @mediaWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save a copy on this device. Check free space and try again.'**
  String get mediaWriteFailed;

  /// No description provided for @pieceDoesNotFit.
  ///
  /// In en, this message translates to:
  /// **'No space'**
  String get pieceDoesNotFit;

  /// No description provided for @viewBoard.
  ///
  /// In en, this message translates to:
  /// **'View final board'**
  String get viewBoard;

  /// No description provided for @noMoves.
  ///
  /// In en, this message translates to:
  /// **'None of the remaining pieces fit on the board.'**
  String get noMoves;

  /// No description provided for @saveWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get saveWarningTitle;

  /// No description provided for @howToPlay.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get howToPlay;

  /// No description provided for @helpDrag.
  ///
  /// In en, this message translates to:
  /// **'Drag pieces to empty cells. To cancel, lift your finger over the center of the tray. Place all three pieces to get a new set.'**
  String get helpDrag;

  /// No description provided for @helpLines.
  ///
  /// In en, this message translates to:
  /// **'Fill a row or column to clear it. Each cell you place earns 1 point.'**
  String get helpLines;

  /// No description provided for @helpCombo.
  ///
  /// In en, this message translates to:
  /// **'One line adds 10 points. Two at once add 30. Clear lines on consecutive moves to multiply the bonus up to ×5.'**
  String get helpCombo;

  /// No description provided for @helpEnd.
  ///
  /// In en, this message translates to:
  /// **'Dimmed pieces don’t fit yet. The game ends when none of the remaining pieces fit.'**
  String get helpEnd;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load local game data. Please try again.'**
  String get loadFailed;

  /// No description provided for @settingsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save settings.'**
  String get settingsSaveFailed;

  /// No description provided for @newRecord.
  ///
  /// In en, this message translates to:
  /// **'New best!'**
  String get newRecord;

  /// No description provided for @bestSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your best score.'**
  String get bestSaveFailed;

  /// No description provided for @bestResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reset your best score.'**
  String get bestResetFailed;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed. Progress may be lost when you close the game.'**
  String get saveFailed;

  /// No description provided for @retrySave.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retrySave;

  /// No description provided for @newGame.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get newGame;

  /// No description provided for @newGameTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new game?'**
  String get newGameTitle;

  /// No description provided for @newGameWarning.
  ///
  /// In en, this message translates to:
  /// **'Your current game will be lost. Your best score will stay.'**
  String get newGameWarning;

  /// Application and main menu title
  ///
  /// In en, this message translates to:
  /// **'Block Grid'**
  String get appTitle;

  /// Main menu primary button
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// Current score label on the game screen
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get score;

  /// Best score label on the game screen
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get best;

  /// Restart button on the game screen
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// Secondary button that opens the Ko-fi support page
  ///
  /// In en, this message translates to:
  /// **'Support the author'**
  String get supportAuthor;

  /// SnackBar shown when the support URL cannot be opened
  ///
  /// In en, this message translates to:
  /// **'Could not open the support page'**
  String get supportError;

  /// Game over overlay title
  ///
  /// In en, this message translates to:
  /// **'Game over'**
  String get gameOver;

  /// Game over overlay primary button
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get playAgain;

  /// Game over overlay button returning to the main menu
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get backToMenu;

  /// Score shown with its label, e.g. in the game over card
  ///
  /// In en, this message translates to:
  /// **'Score: {score}'**
  String scoreValue(int score);

  /// Best score shown with its label
  ///
  /// In en, this message translates to:
  /// **'Best: {best}'**
  String bestValue(int best);

  /// Combo multiplier label in the floating score popup
  ///
  /// In en, this message translates to:
  /// **'Combo ×{count}'**
  String comboLabel(int count);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @sectionGameFeel.
  ///
  /// In en, this message translates to:
  /// **'Game feel'**
  String get sectionGameFeel;

  /// No description provided for @settingsHaptics.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsHaptics;

  /// No description provided for @settingsAnimations.
  ///
  /// In en, this message translates to:
  /// **'Animations'**
  String get settingsAnimations;

  /// No description provided for @settingsPreviewLines.
  ///
  /// In en, this message translates to:
  /// **'Line highlight'**
  String get settingsPreviewLines;

  /// No description provided for @sectionLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get sectionLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageRussian.
  ///
  /// In en, this message translates to:
  /// **'Русский'**
  String get languageRussian;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @languagePortuguese.
  ///
  /// In en, this message translates to:
  /// **'Português'**
  String get languagePortuguese;

  /// No description provided for @languagePortugueseBr.
  ///
  /// In en, this message translates to:
  /// **'Português (Brasil)'**
  String get languagePortugueseBr;

  /// No description provided for @languageGerman.
  ///
  /// In en, this message translates to:
  /// **'Deutsch'**
  String get languageGerman;

  /// No description provided for @languageFrench.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @sectionData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get sectionData;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// No description provided for @finishedGames.
  ///
  /// In en, this message translates to:
  /// **'Games finished'**
  String get finishedGames;

  /// No description provided for @playTime.
  ///
  /// In en, this message translates to:
  /// **'Time played'**
  String get playTime;

  /// No description provided for @totalLines.
  ///
  /// In en, this message translates to:
  /// **'Lines cleared'**
  String get totalLines;

  /// No description provided for @bestCombo.
  ///
  /// In en, this message translates to:
  /// **'Best combo'**
  String get bestCombo;

  /// No description provided for @statsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save statistics.'**
  String get statsSaveFailed;

  /// No description provided for @enableMusic.
  ///
  /// In en, this message translates to:
  /// **'Turn music on'**
  String get enableMusic;

  /// No description provided for @disableMusic.
  ///
  /// In en, this message translates to:
  /// **'Turn music off'**
  String get disableMusic;

  /// No description provided for @resetBest.
  ///
  /// In en, this message translates to:
  /// **'Reset best score'**
  String get resetBest;

  /// No description provided for @resetBestTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset best score?'**
  String get resetBestTitle;

  /// No description provided for @resetBestBody.
  ///
  /// In en, this message translates to:
  /// **'Your best score will be permanently erased. Your settings will stay unchanged.'**
  String get resetBestBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @sectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get sectionAbout;

  /// App version shown in the About section
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// No description provided for @sectionSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sectionSound;

  /// No description provided for @settingsSfx.
  ///
  /// In en, this message translates to:
  /// **'Sound effects'**
  String get settingsSfx;

  /// No description provided for @settingsSfxVolume.
  ///
  /// In en, this message translates to:
  /// **'Effects volume'**
  String get settingsSfxVolume;

  /// No description provided for @settingsMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get settingsMusic;

  /// No description provided for @settingsMusicVolume.
  ///
  /// In en, this message translates to:
  /// **'Music volume'**
  String get settingsMusicVolume;

  /// Volume percentage label
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String volumePercent(int value);

  /// No description provided for @sectionCustomSounds.
  ///
  /// In en, this message translates to:
  /// **'Custom sounds'**
  String get sectionCustomSounds;

  /// No description provided for @soundPlace.
  ///
  /// In en, this message translates to:
  /// **'Block placement'**
  String get soundPlace;

  /// No description provided for @soundClear.
  ///
  /// In en, this message translates to:
  /// **'Line clear'**
  String get soundClear;

  /// No description provided for @soundLose.
  ///
  /// In en, this message translates to:
  /// **'Game over'**
  String get soundLose;

  /// No description provided for @soundStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get soundStandard;

  /// No description provided for @previewSound.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewSound;

  /// No description provided for @chooseSound.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get chooseSound;

  /// No description provided for @resetSound.
  ///
  /// In en, this message translates to:
  /// **'Reset to standard'**
  String get resetSound;

  /// No description provided for @customSoundError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t play this sound. Try again.'**
  String get customSoundError;

  /// No description provided for @audioTooLargeError.
  ///
  /// In en, this message translates to:
  /// **'Audio file is too large (max 5 MB).'**
  String get audioTooLargeError;

  /// No description provided for @audioUnsupportedError.
  ///
  /// In en, this message translates to:
  /// **'Unsupported or damaged audio file. Use MP3, WAV, OGG, or M4A.'**
  String get audioUnsupportedError;

  /// No description provided for @sectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get sectionAppearance;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get themeGradient;

  /// No description provided for @backgroundPreview.
  ///
  /// In en, this message translates to:
  /// **'Background preview'**
  String get backgroundPreview;

  /// No description provided for @backgroundCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom background'**
  String get backgroundCustom;

  /// No description provided for @backgroundStandard.
  ///
  /// In en, this message translates to:
  /// **'Built-in theme background'**
  String get backgroundStandard;

  /// No description provided for @chooseBackground.
  ///
  /// In en, this message translates to:
  /// **'Choose background'**
  String get chooseBackground;

  /// No description provided for @removeBackground.
  ///
  /// In en, this message translates to:
  /// **'Remove custom background'**
  String get removeBackground;

  /// No description provided for @backgroundTooLargeError.
  ///
  /// In en, this message translates to:
  /// **'Choose an image up to 10 MB and 40 megapixels.'**
  String get backgroundTooLargeError;

  /// No description provided for @backgroundInvalidError.
  ///
  /// In en, this message translates to:
  /// **'Could not read this image. Use JPG, PNG, or WebP.'**
  String get backgroundInvalidError;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get resume;

  /// No description provided for @runSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Run summary'**
  String get runSummaryTitle;

  /// Lines cleared total in run summary
  ///
  /// In en, this message translates to:
  /// **'Lines cleared: {count}'**
  String summaryLines(int count);

  /// Maximum combo multiplier in run summary
  ///
  /// In en, this message translates to:
  /// **'Max combo: ×{count}'**
  String summaryMaxCombo(int count);

  /// Run duration in minutes:seconds
  ///
  /// In en, this message translates to:
  /// **'Time: {time}'**
  String summaryTime(String time);

  /// Number of placed pieces in run summary
  ///
  /// In en, this message translates to:
  /// **'Pieces placed: {count}'**
  String summaryPieces(int count);

  /// No description provided for @sectionDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get sectionDifficulty;

  /// No description provided for @difficultyHint.
  ///
  /// In en, this message translates to:
  /// **'The first two sets have no hard pieces. Adaptation adjusts the mix as you play. With it off, the base odds are 50% easy, 35% medium and 15% hard.'**
  String get difficultyHint;

  /// No description provided for @difficultyOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get difficultyOff;

  /// No description provided for @difficultyWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get difficultyWeak;

  /// No description provided for @difficultyMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get difficultyMedium;

  /// No description provided for @difficultyStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get difficultyStrong;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'pt',
    'ru',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
