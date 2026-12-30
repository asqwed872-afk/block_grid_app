// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get firstMoveHint => 'Arraste uma peça para o tabuleiro';

  @override
  String get summaryNoCombo => 'Sem combos';

  @override
  String get expandWindow => 'Aumente a janela para continuar a jogar.';

  @override
  String get mediaWriteFailed =>
      'Não foi possível guardar uma cópia no dispositivo. Verifica o espaço livre e tenta novamente.';

  @override
  String get pieceDoesNotFit => 'Não cabe';

  @override
  String get viewBoard => 'Ver tabuleiro final';

  @override
  String get noMoves => 'Nenhuma das peças restantes cabe no tabuleiro.';

  @override
  String get saveWarningTitle => 'Erro ao guardar';

  @override
  String get howToPlay => 'Como jogar';

  @override
  String get helpDrag =>
      'Arrasta as peças para casas vazias. Para cancelar, levanta o dedo no centro da bandeja. Coloca as três peças para receberes outras.';

  @override
  String get helpLines =>
      'Completa uma fila ou coluna para a eliminar. Cada casa que ocupas vale 1 ponto.';

  @override
  String get helpCombo =>
      'Uma linha dá 10 pontos extra e duas de uma vez dão 30. Elimina linhas em jogadas seguidas para multiplicares o bónus até 5 vezes.';

  @override
  String get helpEnd =>
      'As peças esbatidas ainda não cabem. O jogo acaba quando nenhuma das peças restantes cabe.';

  @override
  String get loadFailed =>
      'Não foi possível carregar os dados locais do jogo. Tenta novamente.';

  @override
  String get settingsSaveFailed => 'Não foi possível guardar as definições.';

  @override
  String get newRecord => 'Novo recorde!';

  @override
  String get bestSaveFailed => 'Não foi possível guardar o recorde.';

  @override
  String get bestResetFailed => 'Não foi possível repor o recorde.';

  @override
  String get saveFailed =>
      'Não foi possível guardar. Ao sair, podes perder o progresso.';

  @override
  String get retrySave => 'Tentar de novo';

  @override
  String get newGame => 'Novo jogo';

  @override
  String get newGameTitle => 'Começar um novo jogo?';

  @override
  String get newGameWarning =>
      'O jogo atual será perdido. O teu recorde será mantido.';

  @override
  String get appTitle => 'Grade de Blocos';

  @override
  String get play => 'Jogar';

  @override
  String get score => 'Pontuação';

  @override
  String get best => 'Recorde';

  @override
  String get restart => 'Reiniciar';

  @override
  String get supportAuthor => 'Apoiar o autor';

  @override
  String get supportError => 'Não foi possível abrir a página de apoio';

  @override
  String get gameOver => 'Fim de jogo';

  @override
  String get playAgain => 'Jogar novamente';

  @override
  String get backToMenu => 'Menu';

  @override
  String scoreValue(int score) {
    return 'Pontuação: $score';
  }

  @override
  String bestValue(int best) {
    return 'Recorde: $best';
  }

  @override
  String comboLabel(int count) {
    return 'Combo ×$count';
  }

  @override
  String get settings => 'Configurações';

  @override
  String get sectionGameFeel => 'Sensação de jogo';

  @override
  String get settingsHaptics => 'Vibração';

  @override
  String get settingsAnimations => 'Animações';

  @override
  String get settingsPreviewLines => 'Destaque de linhas';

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
  String get sectionData => 'Dados';

  @override
  String get statistics => 'Estatísticas';

  @override
  String get finishedGames => 'Partidas terminadas';

  @override
  String get playTime => 'Tempo de jogo';

  @override
  String get totalLines => 'Linhas eliminadas';

  @override
  String get bestCombo => 'Melhor combo';

  @override
  String get statsSaveFailed => 'Não foi possível guardar as estatísticas.';

  @override
  String get enableMusic => 'Ativar música';

  @override
  String get disableMusic => 'Desativar música';

  @override
  String get resetBest => 'Redefinir recorde';

  @override
  String get resetBestTitle => 'Redefinir recorde?';

  @override
  String get resetBestBody =>
      'Sua melhor pontuação será apagada permanentemente. As configurações não serão alteradas.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get reset => 'Redefinir';

  @override
  String get sectionAbout => 'Sobre';

  @override
  String versionLabel(String version) {
    return 'Versão $version';
  }

  @override
  String get sectionSound => 'Som';

  @override
  String get settingsSfx => 'Efeitos sonoros';

  @override
  String get settingsSfxVolume => 'Volume dos efeitos';

  @override
  String get settingsMusic => 'Música';

  @override
  String get settingsMusicVolume => 'Volume da música';

  @override
  String volumePercent(int value) {
    return '$value%';
  }

  @override
  String get sectionCustomSounds => 'Sons personalizados';

  @override
  String get soundPlace => 'Colocar bloco';

  @override
  String get soundClear => 'Limpar linha';

  @override
  String get soundLose => 'Fim de jogo';

  @override
  String get soundStandard => 'Padrão';

  @override
  String get previewSound => 'Ouvir';

  @override
  String get chooseSound => 'Escolher arquivo';

  @override
  String get resetSound => 'Restaurar padrão';

  @override
  String get customSoundError =>
      'Não foi possível reproduzir o som. Tenta novamente.';

  @override
  String get audioTooLargeError =>
      'O arquivo de áudio é muito grande (máx. 5 MB).';

  @override
  String get audioUnsupportedError =>
      'Arquivo de áudio não suportado ou danificado. Use MP3, WAV, OGG ou M4A.';

  @override
  String get sectionAppearance => 'Aparência';

  @override
  String get themeDark => 'Escuro';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeGradient => 'Gradiente';

  @override
  String get backgroundPreview => 'Prévia do fundo';

  @override
  String get backgroundCustom => 'Fundo personalizado';

  @override
  String get backgroundStandard => 'Fundo do tema integrado';

  @override
  String get chooseBackground => 'Escolher fundo';

  @override
  String get removeBackground => 'Remover fundo personalizado';

  @override
  String get backgroundTooLargeError =>
      'Escolhe uma imagem até 10 MB e 40 megapíxeis.';

  @override
  String get backgroundInvalidError =>
      'Não foi possível ler a imagem. Use JPG, PNG ou WebP.';

  @override
  String get resume => 'Continuar';

  @override
  String get runSummaryTitle => 'Resumo da partida';

  @override
  String summaryLines(int count) {
    return 'Linhas eliminadas: $count';
  }

  @override
  String summaryMaxCombo(int count) {
    return 'Combo máximo: ×$count';
  }

  @override
  String summaryTime(String time) {
    return 'Tempo: $time';
  }

  @override
  String summaryPieces(int count) {
    return 'Peças colocadas: $count';
  }

  @override
  String get sectionDifficulty => 'Dificuldade';

  @override
  String get difficultyHint =>
      'Os dois primeiros conjuntos não têm peças difíceis. A adaptação ajusta a frequência durante a partida. Sem ela, as probabilidades de base são de 50% para peças fáceis, 35% para médias e 15% para difíceis.';

  @override
  String get difficultyOff => 'Desligada';

  @override
  String get difficultyWeak => 'Fraca';

  @override
  String get difficultyMedium => 'Média';

  @override
  String get difficultyStrong => 'Forte';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class AppLocalizationsPtBr extends AppLocalizationsPt {
  AppLocalizationsPtBr() : super('pt_BR');

  @override
  String get firstMoveHint => 'Arraste uma peça para o tabuleiro';

  @override
  String get summaryNoCombo => 'Sem combos';

  @override
  String get expandWindow => 'Aumente a janela para continuar jogando.';

  @override
  String get mediaWriteFailed =>
      'Não foi possível salvar uma cópia no dispositivo. Verifique o espaço livre e tente novamente.';

  @override
  String get pieceDoesNotFit => 'Não cabe';

  @override
  String get viewBoard => 'Ver tabuleiro final';

  @override
  String get noMoves => 'Nenhuma das peças restantes cabe no tabuleiro.';

  @override
  String get saveWarningTitle => 'Erro ao salvar';

  @override
  String get howToPlay => 'Como jogar';

  @override
  String get helpDrag =>
      'Arraste as peças para casas vazias. Para cancelar, levante o dedo no centro da bandeja. Coloque as três peças para receber outras.';

  @override
  String get helpLines =>
      'Complete uma linha ou coluna para eliminá-la. Cada casa preenchida vale 1 ponto.';

  @override
  String get helpCombo =>
      'Uma linha vale 10 pontos extras e duas de uma vez valem 30. Elimine linhas em jogadas seguidas para multiplicar o bônus em até 5 vezes.';

  @override
  String get helpEnd =>
      'As peças apagadas ainda não cabem. A partida termina quando nenhuma das peças restantes cabe.';

  @override
  String get loadFailed =>
      'Não foi possível carregar os dados locais do jogo. Tente novamente.';

  @override
  String get settingsSaveFailed => 'Não foi possível salvar as configurações.';

  @override
  String get newRecord => 'Novo recorde!';

  @override
  String get bestSaveFailed => 'Não foi possível salvar o recorde.';

  @override
  String get bestResetFailed => 'Não foi possível zerar o recorde.';

  @override
  String get saveFailed =>
      'Não foi possível salvar. Ao sair, você pode perder o progresso.';

  @override
  String get retrySave => 'Tentar de novo';

  @override
  String get newGame => 'Nova partida';

  @override
  String get newGameTitle => 'Começar uma nova partida?';

  @override
  String get newGameWarning =>
      'Você perderá a partida atual. Seu recorde será mantido.';

  @override
  String get appTitle => 'Grade de Blocos';

  @override
  String get play => 'Jogar';

  @override
  String get score => 'Pontuação';

  @override
  String get best => 'Recorde';

  @override
  String get restart => 'Reiniciar';

  @override
  String get supportAuthor => 'Apoiar o autor';

  @override
  String get supportError => 'Não foi possível abrir a página de apoio';

  @override
  String get gameOver => 'Fim de jogo';

  @override
  String get playAgain => 'Jogar novamente';

  @override
  String get backToMenu => 'Menu';

  @override
  String scoreValue(int score) {
    return 'Pontuação: $score';
  }

  @override
  String bestValue(int best) {
    return 'Recorde: $best';
  }

  @override
  String comboLabel(int count) {
    return 'Combo ×$count';
  }

  @override
  String get settings => 'Configurações';

  @override
  String get sectionGameFeel => 'Sensação de jogo';

  @override
  String get settingsHaptics => 'Vibração';

  @override
  String get settingsAnimations => 'Animações';

  @override
  String get settingsPreviewLines => 'Destaque de linhas';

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
  String get sectionData => 'Dados';

  @override
  String get statistics => 'Estatísticas';

  @override
  String get finishedGames => 'Partidas concluídas';

  @override
  String get playTime => 'Tempo de jogo';

  @override
  String get totalLines => 'Linhas eliminadas';

  @override
  String get bestCombo => 'Melhor combo';

  @override
  String get statsSaveFailed => 'Não foi possível salvar as estatísticas.';

  @override
  String get enableMusic => 'Ativar música';

  @override
  String get disableMusic => 'Desativar música';

  @override
  String get resetBest => 'Redefinir recorde';

  @override
  String get resetBestTitle => 'Redefinir recorde?';

  @override
  String get resetBestBody =>
      'Sua melhor pontuação será apagada permanentemente. As configurações não serão alteradas.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get reset => 'Redefinir';

  @override
  String get sectionAbout => 'Sobre';

  @override
  String versionLabel(String version) {
    return 'Versão $version';
  }

  @override
  String get sectionSound => 'Som';

  @override
  String get settingsSfx => 'Efeitos sonoros';

  @override
  String get settingsSfxVolume => 'Volume dos efeitos';

  @override
  String get settingsMusic => 'Música';

  @override
  String get settingsMusicVolume => 'Volume da música';

  @override
  String volumePercent(int value) {
    return '$value%';
  }

  @override
  String get sectionCustomSounds => 'Sons personalizados';

  @override
  String get soundPlace => 'Colocar bloco';

  @override
  String get soundClear => 'Limpar linha';

  @override
  String get soundLose => 'Fim de jogo';

  @override
  String get soundStandard => 'Padrão';

  @override
  String get previewSound => 'Ouvir';

  @override
  String get chooseSound => 'Escolher arquivo';

  @override
  String get resetSound => 'Restaurar padrão';

  @override
  String get customSoundError =>
      'Não foi possível reproduzir o som. Tente novamente.';

  @override
  String get audioTooLargeError =>
      'O arquivo de áudio é muito grande (máx. 5 MB).';

  @override
  String get audioUnsupportedError =>
      'Arquivo de áudio não suportado ou danificado. Use MP3, WAV, OGG ou M4A.';

  @override
  String get sectionAppearance => 'Aparência';

  @override
  String get themeDark => 'Escuro';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeGradient => 'Gradiente';

  @override
  String get backgroundPreview => 'Prévia do fundo';

  @override
  String get backgroundCustom => 'Fundo personalizado';

  @override
  String get backgroundStandard => 'Fundo do tema integrado';

  @override
  String get chooseBackground => 'Escolher fundo';

  @override
  String get removeBackground => 'Remover fundo personalizado';

  @override
  String get backgroundTooLargeError =>
      'Escolha uma imagem de até 10 MB e 40 megapixels.';

  @override
  String get backgroundInvalidError =>
      'Não foi possível ler a imagem. Use JPG, PNG ou WebP.';

  @override
  String get resume => 'Continuar';

  @override
  String get runSummaryTitle => 'Resumo da partida';

  @override
  String summaryLines(int count) {
    return 'Linhas eliminadas: $count';
  }

  @override
  String summaryMaxCombo(int count) {
    return 'Combo máximo: ×$count';
  }

  @override
  String summaryTime(String time) {
    return 'Tempo: $time';
  }

  @override
  String summaryPieces(int count) {
    return 'Peças colocadas: $count';
  }

  @override
  String get sectionDifficulty => 'Dificuldade';

  @override
  String get difficultyHint =>
      'Os dois primeiros grupos não têm peças difíceis. A adaptação ajusta a frequência durante a partida. Sem ela, as chances básicas são de 50% para peças fáceis, 35% para médias e 15% para difíceis.';

  @override
  String get difficultyOff => 'Desligada';

  @override
  String get difficultyWeak => 'Fraca';

  @override
  String get difficultyMedium => 'Média';

  @override
  String get difficultyStrong => 'Forte';
}
