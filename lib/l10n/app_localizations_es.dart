// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get firstMoveHint => 'Arrastra una pieza al tablero';

  @override
  String get summaryNoCombo => 'Sin combos';

  @override
  String get expandWindow => 'Amplía la ventana para seguir jugando.';

  @override
  String get mediaWriteFailed =>
      'No se pudo guardar una copia en el dispositivo. Comprueba el espacio libre e inténtalo de nuevo.';

  @override
  String get pieceDoesNotFit => 'No cabe';

  @override
  String get viewBoard => 'Ver tablero final';

  @override
  String get noMoves => 'Ninguna de las piezas restantes cabe en el tablero.';

  @override
  String get saveWarningTitle => 'Error al guardar';

  @override
  String get howToPlay => 'Cómo jugar';

  @override
  String get helpDrag =>
      'Arrastra las piezas a casillas vacías. Para cancelar, levanta el dedo en el centro de la bandeja. Coloca las tres piezas para recibir otras nuevas.';

  @override
  String get helpLines =>
      'Completa una fila o columna para eliminarla. Cada casilla que ocupas vale 1 punto.';

  @override
  String get helpCombo =>
      'Una línea suma 10 puntos extra y dos a la vez suman 30. Elimina líneas en turnos consecutivos para multiplicar el bonus hasta por 5.';

  @override
  String get helpEnd =>
      'Las piezas atenuadas aún no caben. La partida termina cuando no cabe ninguna de las piezas restantes.';

  @override
  String get loadFailed =>
      'No se pudieron cargar los datos locales del juego. Inténtalo de nuevo.';

  @override
  String get settingsSaveFailed => 'No se pudo guardar la configuración.';

  @override
  String get newRecord => '¡Nuevo récord!';

  @override
  String get bestSaveFailed => 'No se pudo guardar el récord.';

  @override
  String get bestResetFailed => 'No se pudo restablecer el récord.';

  @override
  String get saveFailed =>
      'No se pudo guardar. Al salir podrías perder el progreso.';

  @override
  String get retrySave => 'Reintentar';

  @override
  String get newGame => 'Nueva partida';

  @override
  String get newGameTitle => '¿Empezar una nueva partida?';

  @override
  String get newGameWarning =>
      'Perderás la partida actual. Conservarás tu récord.';

  @override
  String get appTitle => 'Cuadrícula de bloques';

  @override
  String get play => 'Jugar';

  @override
  String get score => 'Puntuación';

  @override
  String get best => 'Récord';

  @override
  String get restart => 'Reiniciar';

  @override
  String get supportAuthor => 'Apoyar al autor';

  @override
  String get supportError => 'No se pudo abrir la página de apoyo';

  @override
  String get gameOver => 'Fin del juego';

  @override
  String get playAgain => 'Jugar de nuevo';

  @override
  String get backToMenu => 'Menú';

  @override
  String scoreValue(int score) {
    return 'Puntuación: $score';
  }

  @override
  String bestValue(int best) {
    return 'Récord: $best';
  }

  @override
  String comboLabel(int count) {
    return 'Combo ×$count';
  }

  @override
  String get settings => 'Ajustes';

  @override
  String get sectionGameFeel => 'Sensaciones de juego';

  @override
  String get settingsHaptics => 'Vibración';

  @override
  String get settingsAnimations => 'Animaciones';

  @override
  String get settingsPreviewLines => 'Resaltado de líneas';

  @override
  String get sectionLanguage => 'Idioma';

  @override
  String get languageSystem => 'Sistema';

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
  String get sectionData => 'Datos';

  @override
  String get statistics => 'Estadísticas';

  @override
  String get finishedGames => 'Partidas terminadas';

  @override
  String get playTime => 'Tiempo de juego';

  @override
  String get totalLines => 'Líneas eliminadas';

  @override
  String get bestCombo => 'Mejor combo';

  @override
  String get statsSaveFailed => 'No se pudieron guardar las estadísticas.';

  @override
  String get enableMusic => 'Activar la música';

  @override
  String get disableMusic => 'Desactivar la música';

  @override
  String get resetBest => 'Restablecer récord';

  @override
  String get resetBestTitle => '¿Restablecer el récord?';

  @override
  String get resetBestBody =>
      'Tu mejor puntuación se borrará de forma permanente. Los ajustes no cambiarán.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get reset => 'Restablecer';

  @override
  String get sectionAbout => 'Acerca de';

  @override
  String versionLabel(String version) {
    return 'Versión $version';
  }

  @override
  String get sectionSound => 'Sonido';

  @override
  String get settingsSfx => 'Efectos de sonido';

  @override
  String get settingsSfxVolume => 'Volumen de efectos';

  @override
  String get settingsMusic => 'Música';

  @override
  String get settingsMusicVolume => 'Volumen de música';

  @override
  String volumePercent(int value) {
    return '$value%';
  }

  @override
  String get sectionCustomSounds => 'Sonidos personalizados';

  @override
  String get soundPlace => 'Colocación de bloque';

  @override
  String get soundClear => 'Limpieza de línea';

  @override
  String get soundLose => 'Fin del juego';

  @override
  String get soundStandard => 'Estándar';

  @override
  String get previewSound => 'Escuchar';

  @override
  String get chooseSound => 'Elegir archivo';

  @override
  String get resetSound => 'Restablecer al estándar';

  @override
  String get customSoundError =>
      'No se pudo reproducir el sonido. Inténtalo de nuevo.';

  @override
  String get audioTooLargeError =>
      'El archivo de audio es demasiado grande (máx. 5 MB).';

  @override
  String get audioUnsupportedError =>
      'Archivo de audio no compatible o dañado. Usa MP3, WAV, OGG o M4A.';

  @override
  String get sectionAppearance => 'Apariencia';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeGradient => 'Degradado';

  @override
  String get backgroundPreview => 'Vista previa del fondo';

  @override
  String get backgroundCustom => 'Fondo personalizado';

  @override
  String get backgroundStandard => 'Fondo del tema integrado';

  @override
  String get chooseBackground => 'Elegir fondo';

  @override
  String get removeBackground => 'Quitar fondo personalizado';

  @override
  String get backgroundTooLargeError =>
      'Elige una imagen de hasta 10 MB y 40 megapíxeles.';

  @override
  String get backgroundInvalidError =>
      'No se pudo leer la imagen. Usa JPG, PNG o WebP.';

  @override
  String get resume => 'Continuar';

  @override
  String get runSummaryTitle => 'Resumen de la partida';

  @override
  String summaryLines(int count) {
    return 'Líneas eliminadas: $count';
  }

  @override
  String summaryMaxCombo(int count) {
    return 'Combo máximo: ×$count';
  }

  @override
  String summaryTime(String time) {
    return 'Tiempo: $time';
  }

  @override
  String summaryPieces(int count) {
    return 'Piezas colocadas: $count';
  }

  @override
  String get sectionDifficulty => 'Dificultad';

  @override
  String get difficultyHint =>
      'Los dos primeros grupos no incluyen piezas difíciles. La adaptación ajusta la frecuencia durante la partida. Sin ella, las probabilidades base son del 50 % para las fáciles, 35 % para las medias y 15 % para las difíciles.';

  @override
  String get difficultyOff => 'Desactivada';

  @override
  String get difficultyWeak => 'Suave';

  @override
  String get difficultyMedium => 'Media';

  @override
  String get difficultyStrong => 'Fuerte';
}
