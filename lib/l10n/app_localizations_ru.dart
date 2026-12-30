// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get firstMoveHint => 'Перетащите фигуру на поле';

  @override
  String get summaryNoCombo => 'Без комбо';

  @override
  String get expandWindow => 'Увеличьте окно, чтобы продолжить игру.';

  @override
  String get mediaWriteFailed =>
      'Не удалось сохранить копию на устройстве. Проверьте свободное место и повторите попытку.';

  @override
  String get pieceDoesNotFit => 'Нет места';

  @override
  String get viewBoard => 'Посмотреть поле';

  @override
  String get noMoves => 'На поле нет места ни для одной из оставшихся фигур.';

  @override
  String get saveWarningTitle => 'Сбой сохранения';

  @override
  String get howToPlay => 'Как играть';

  @override
  String get helpDrag =>
      'Перетащите фигуру на пустые клетки. Чтобы отменить ход, отпустите палец в центре лотка. Поставьте все три фигуры, чтобы получить новые.';

  @override
  String get helpLines =>
      'Заполните ряд или столбец, чтобы очистить его. Каждая поставленная клетка даёт 1 очко.';

  @override
  String get helpCombo =>
      'Одна линия даёт ещё 10 очков, две за ход — 30. Очищайте линии несколько ходов подряд, чтобы увеличить бонус до ×5.';

  @override
  String get helpEnd =>
      'Для тусклых фигур пока нет места. Партия заканчивается, когда ни одну из оставшихся фигур поставить нельзя.';

  @override
  String get loadFailed =>
      'Не удалось загрузить данные игры с устройства. Попробуйте ещё раз.';

  @override
  String get settingsSaveFailed => 'Не удалось сохранить настройки.';

  @override
  String get newRecord => 'Новый рекорд!';

  @override
  String get bestSaveFailed => 'Не удалось сохранить рекорд.';

  @override
  String get bestResetFailed => 'Не удалось сбросить рекорд.';

  @override
  String get saveFailed =>
      'Сбой сохранения. При выходе можно потерять прогресс.';

  @override
  String get retrySave => 'Повторить';

  @override
  String get newGame => 'Новая игра';

  @override
  String get newGameTitle => 'Начать новую игру?';

  @override
  String get newGameWarning =>
      'Текущая партия будет потеряна. Рекорд сохранится.';

  @override
  String get appTitle => 'Сетка блоков';

  @override
  String get play => 'Играть';

  @override
  String get score => 'Счёт';

  @override
  String get best => 'Рекорд';

  @override
  String get restart => 'Заново';

  @override
  String get supportAuthor => 'Поддержать автора';

  @override
  String get supportError => 'Не удалось открыть страницу поддержки';

  @override
  String get gameOver => 'Игра окончена';

  @override
  String get playAgain => 'Играть снова';

  @override
  String get backToMenu => 'В меню';

  @override
  String scoreValue(int score) {
    return 'Счёт: $score';
  }

  @override
  String bestValue(int best) {
    return 'Рекорд: $best';
  }

  @override
  String comboLabel(int count) {
    return 'Комбо ×$count';
  }

  @override
  String get settings => 'Настройки';

  @override
  String get sectionGameFeel => 'Игровые ощущения';

  @override
  String get settingsHaptics => 'Вибрация';

  @override
  String get settingsAnimations => 'Анимации';

  @override
  String get settingsPreviewLines => 'Подсветка линий';

  @override
  String get sectionLanguage => 'Язык';

  @override
  String get languageSystem => 'Системный';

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
  String get sectionData => 'Данные';

  @override
  String get statistics => 'Статистика';

  @override
  String get finishedGames => 'Завершено партий';

  @override
  String get playTime => 'Время в игре';

  @override
  String get totalLines => 'Очищено линий';

  @override
  String get bestCombo => 'Лучшее комбо';

  @override
  String get statsSaveFailed => 'Не удалось сохранить статистику.';

  @override
  String get enableMusic => 'Включить музыку';

  @override
  String get disableMusic => 'Выключить музыку';

  @override
  String get resetBest => 'Сбросить рекорд';

  @override
  String get resetBestTitle => 'Сбросить рекорд?';

  @override
  String get resetBestBody =>
      'Текущий рекорд будет удалён без возможности восстановления. Настройки останутся без изменений.';

  @override
  String get cancel => 'Отмена';

  @override
  String get reset => 'Сбросить';

  @override
  String get sectionAbout => 'О приложении';

  @override
  String versionLabel(String version) {
    return 'Версия $version';
  }

  @override
  String get sectionSound => 'Звук';

  @override
  String get settingsSfx => 'Звуковые эффекты';

  @override
  String get settingsSfxVolume => 'Громкость эффектов';

  @override
  String get settingsMusic => 'Музыка';

  @override
  String get settingsMusicVolume => 'Громкость музыки';

  @override
  String volumePercent(int value) {
    return '$value%';
  }

  @override
  String get sectionCustomSounds => 'Свои звуки';

  @override
  String get soundPlace => 'Установка блока';

  @override
  String get soundClear => 'Очистка линии';

  @override
  String get soundLose => 'Конец игры';

  @override
  String get soundStandard => 'Стандартный';

  @override
  String get previewSound => 'Прослушать';

  @override
  String get chooseSound => 'Выбрать файл';

  @override
  String get resetSound => 'Сбросить к стандартному';

  @override
  String get customSoundError =>
      'Не удалось воспроизвести звук. Попробуйте ещё раз.';

  @override
  String get audioTooLargeError => 'Аудиофайл слишком большой (максимум 5 МБ).';

  @override
  String get audioUnsupportedError =>
      'Неподдерживаемый или повреждённый аудиофайл. Используйте MP3, WAV, OGG или M4A.';

  @override
  String get sectionAppearance => 'Оформление';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeGradient => 'Градиент';

  @override
  String get backgroundPreview => 'Предпросмотр фона';

  @override
  String get backgroundCustom => 'Свой фон';

  @override
  String get backgroundStandard => 'Фон встроенной темы';

  @override
  String get chooseBackground => 'Выбрать фон';

  @override
  String get removeBackground => 'Убрать свой фон';

  @override
  String get backgroundTooLargeError =>
      'Выберите изображение до 10 МБ и не более 40 мегапикселей.';

  @override
  String get backgroundInvalidError =>
      'Не удалось прочитать изображение. Используйте JPG, PNG или WebP.';

  @override
  String get resume => 'Продолжить';

  @override
  String get runSummaryTitle => 'Итоги забега';

  @override
  String summaryLines(int count) {
    return 'Очищено линий: $count';
  }

  @override
  String summaryMaxCombo(int count) {
    return 'Макс. комбо: ×$count';
  }

  @override
  String summaryTime(String time) {
    return 'Время: $time';
  }

  @override
  String summaryPieces(int count) {
    return 'Поставлено фигур: $count';
  }

  @override
  String get sectionDifficulty => 'Сложность';

  @override
  String get difficultyHint =>
      'В первых двух тройках нет сложных фигур. Затем адаптация меняет шансы по ходу партии. Без неё базовые шансы составляют 50% для простых, 35% для средних и 15% для сложных фигур.';

  @override
  String get difficultyOff => 'Выкл.';

  @override
  String get difficultyWeak => 'Слабая';

  @override
  String get difficultyMedium => 'Средняя';

  @override
  String get difficultyStrong => 'Сильная';
}
