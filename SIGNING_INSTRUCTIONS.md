# Подпись release APK — инструкция владельцу

## Где лежат файлы

- **Keystore:** `android/app/keystore/block_grid_upload.keystore`
  - alias: `block_grid_key`
  - алгоритм: RSA 2048, срок действия 10000 дней.
- **Пароли и настройки подписи:** `key.properties` в корне проекта (или `android/key.properties`).
  - Шаблон: `android/key.properties.template`.
  - Пароли хранятся только в этом файле. Никому их не отправляйте и не публикуйте.
- Keystore, `key.properties`, `android/local.properties`, `.env*` и готовые APK/AAB исключены в `.gitignore` и не должны попадать в Git/GitHub.

## Как пересобрать подписанный APK

Из корня проекта:

```bash
flutter build apk --release
```

Готовый APK: `build/app/outputs/flutter-apk/app-release.apk`.

Проверка подписи (нужен `apksigner` из Android SDK build-tools):

```bash
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

В Windows `apksigner` находится в `%ANDROID_HOME%\build-tools\<версия>\apksigner.bat`.

## Важно про сохранность ключа

- Сделайте резервную копию `android/app/keystore/block_grid_upload.keystore` и файла `key.properties` в надёжное место (например, защищённый архив или менеджер паролей).
- Если потерять keystore или пароли, выпустить обновление под тем же пакетом `com.example.blockgrid.block_grid_app` будет невозможно.
- В этом случае придётся удалить старую версию приложения с телефона и установить новую заново — данные приложения (включая рекорд) будут потеряны.
- Не кладите keystore и `key.properties` в GitHub, облачные репозитории или чаты.
