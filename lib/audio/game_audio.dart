import '../game/settings_store.dart';

enum GameSoundAction { place, clear, lose }

abstract class GameAudio {
  Future<void> applySettings(AppSettings settings);
  Future<void> playPlace();
  Future<void> playClear();
  Future<void> playCombo(int multiplier);
  Future<void> playLose();
  Future<void> playClick();
  Future<bool> previewAction(GameSoundAction action);
  Future<bool> previewFile(String path, {double? volume});
  Future<void> stopPreview();
  Future<void> pauseMusic();
  Future<void> resumeMusic();
  Future<void> dispose();
}

class NoopGameAudio implements GameAudio {
  const NoopGameAudio();

  @override
  Future<void> applySettings(AppSettings settings) async {}

  @override
  Future<void> playPlace() async {}

  @override
  Future<void> playClear() async {}

  @override
  Future<void> playCombo(int multiplier) async {}

  @override
  Future<void> playLose() async {}

  @override
  Future<void> playClick() async {}

  @override
  Future<bool> previewAction(GameSoundAction action) async => true;

  @override
  Future<bool> previewFile(String path, {double? volume}) async => true;

  @override
  Future<void> stopPreview() async {}

  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> resumeMusic() async {}

  @override
  Future<void> dispose() async {}
}
