// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get firstMoveHint => 'Faites glisser une pièce sur la grille';

  @override
  String get summaryNoCombo => 'Aucun combo';

  @override
  String get expandWindow => 'Agrandissez la fenêtre pour continuer à jouer.';

  @override
  String get mediaWriteFailed =>
      'Impossible d’enregistrer une copie sur cet appareil. Vérifiez l’espace disponible et réessayez.';

  @override
  String get pieceDoesNotFit => 'Pas de place';

  @override
  String get viewBoard => 'Voir la grille finale';

  @override
  String get noMoves =>
      'Aucune des pièces restantes ne peut être placée sur la grille.';

  @override
  String get saveWarningTitle => 'Échec de la sauvegarde';

  @override
  String get howToPlay => 'Comment jouer';

  @override
  String get helpDrag =>
      'Glissez les pièces sur les cases libres. Pour annuler, relevez le doigt au centre du bac. Placez les trois pièces pour en recevoir de nouvelles.';

  @override
  String get helpLines =>
      'Complétez une ligne ou une colonne pour l’effacer. Chaque case posée vaut 1 point.';

  @override
  String get helpCombo =>
      'Une ligne rapporte 10 points de bonus, deux à la fois en rapportent 30. Effacez des lignes plusieurs coups de suite pour multiplier le bonus jusqu’à ×5.';

  @override
  String get helpEnd =>
      'Les pièces estompées ne rentrent pas pour le moment. La partie se termine quand aucune pièce restante ne peut être placée.';

  @override
  String get loadFailed =>
      'Impossible de charger les données locales du jeu. Réessayez.';

  @override
  String get settingsSaveFailed => 'Impossible d’enregistrer les paramètres.';

  @override
  String get newRecord => 'Nouveau record !';

  @override
  String get bestSaveFailed => 'Impossible d’enregistrer le record.';

  @override
  String get bestResetFailed => 'Impossible de réinitialiser le record.';

  @override
  String get saveFailed =>
      'Échec de la sauvegarde. Vous risquez de perdre votre progression en quittant le jeu.';

  @override
  String get retrySave => 'Réessayer';

  @override
  String get newGame => 'Nouvelle partie';

  @override
  String get newGameTitle => 'Commencer une nouvelle partie ?';

  @override
  String get newGameWarning =>
      'La partie en cours sera perdue. Votre record sera conservé.';

  @override
  String get appTitle => 'Grille de blocs';

  @override
  String get play => 'Jouer';

  @override
  String get score => 'Score';

  @override
  String get best => 'Record';

  @override
  String get restart => 'Recommencer';

  @override
  String get supportAuthor => 'Soutenir l\'auteur';

  @override
  String get supportError => 'Impossible d\'ouvrir la page de soutien';

  @override
  String get gameOver => 'Partie terminée';

  @override
  String get playAgain => 'Rejouer';

  @override
  String get backToMenu => 'Menu';

  @override
  String scoreValue(int score) {
    return 'Score : $score';
  }

  @override
  String bestValue(int best) {
    return 'Record : $best';
  }

  @override
  String comboLabel(int count) {
    return 'Combo ×$count';
  }

  @override
  String get settings => 'Paramètres';

  @override
  String get sectionGameFeel => 'Sensations de jeu';

  @override
  String get settingsHaptics => 'Vibration';

  @override
  String get settingsAnimations => 'Animations';

  @override
  String get settingsPreviewLines => 'Surlignage des lignes';

  @override
  String get sectionLanguage => 'Langue';

  @override
  String get languageSystem => 'Système';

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
  String get sectionData => 'Données';

  @override
  String get statistics => 'Statistiques';

  @override
  String get finishedGames => 'Parties terminées';

  @override
  String get playTime => 'Temps de jeu';

  @override
  String get totalLines => 'Lignes effacées';

  @override
  String get bestCombo => 'Meilleur combo';

  @override
  String get statsSaveFailed => 'Impossible d’enregistrer les statistiques.';

  @override
  String get enableMusic => 'Activer la musique';

  @override
  String get disableMusic => 'Couper la musique';

  @override
  String get resetBest => 'Réinitialiser le record';

  @override
  String get resetBestTitle => 'Réinitialiser le record ?';

  @override
  String get resetBestBody =>
      'Votre meilleur score sera définitivement effacé. Vos paramètres resteront inchangés.';

  @override
  String get cancel => 'Annuler';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get sectionAbout => 'À propos';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get sectionSound => 'Son';

  @override
  String get settingsSfx => 'Effets sonores';

  @override
  String get settingsSfxVolume => 'Volume des effets';

  @override
  String get settingsMusic => 'Musique';

  @override
  String get settingsMusicVolume => 'Volume de la musique';

  @override
  String volumePercent(int value) {
    return '$value%';
  }

  @override
  String get sectionCustomSounds => 'Sons personnalisés';

  @override
  String get soundPlace => 'Pose d\'un bloc';

  @override
  String get soundClear => 'Ligne effacée';

  @override
  String get soundLose => 'Fin de partie';

  @override
  String get soundStandard => 'Standard';

  @override
  String get previewSound => 'Écouter';

  @override
  String get chooseSound => 'Choisir un fichier';

  @override
  String get resetSound => 'Revenir au standard';

  @override
  String get customSoundError => 'Impossible de lire ce son. Réessayez.';

  @override
  String get audioTooLargeError =>
      'Le fichier audio est trop volumineux (max. 5 Mo).';

  @override
  String get audioUnsupportedError =>
      'Fichier audio non pris en charge ou endommagé. Utilisez MP3, WAV, OGG ou M4A.';

  @override
  String get sectionAppearance => 'Apparence';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeGradient => 'Dégradé';

  @override
  String get backgroundPreview => 'Aperçu de l\'arrière-plan';

  @override
  String get backgroundCustom => 'Arrière-plan personnalisé';

  @override
  String get backgroundStandard => 'Arrière-plan du thème intégré';

  @override
  String get chooseBackground => 'Choisir un arrière-plan';

  @override
  String get removeBackground => 'Supprimer l\'arrière-plan personnalisé';

  @override
  String get backgroundTooLargeError =>
      'Choisissez une image de 10 Mo et 40 mégapixels maximum.';

  @override
  String get backgroundInvalidError =>
      'Impossible de lire l\'image. Utilisez JPG, PNG ou WebP.';

  @override
  String get resume => 'Continuer';

  @override
  String get runSummaryTitle => 'Résumé de la partie';

  @override
  String summaryLines(int count) {
    return 'Lignes effacées : $count';
  }

  @override
  String summaryMaxCombo(int count) {
    return 'Combo max : ×$count';
  }

  @override
  String summaryTime(String time) {
    return 'Temps : $time';
  }

  @override
  String summaryPieces(int count) {
    return 'Pièces placées : $count';
  }

  @override
  String get sectionDifficulty => 'Difficulté';

  @override
  String get difficultyHint =>
      'Les deux premiers lots ne contiennent aucune pièce difficile. L’adaptation ajuste la répartition en cours de partie. Sans elle, les chances de base sont de 50 % pour les pièces faciles, 35 % pour les moyennes et 15 % pour les difficiles.';

  @override
  String get difficultyOff => 'Désactivée';

  @override
  String get difficultyWeak => 'Faible';

  @override
  String get difficultyMedium => 'Moyenne';

  @override
  String get difficultyStrong => 'Forte';
}
