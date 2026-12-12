# PARADIGM iOS (SwiftUI)

iOS-версия PARADIGM: интерактивная временная ось для принципов, правил, идей,
задач и заметок. Отдельный нативный проект на SwiftUI, без внешних зависимостей.

Исходники Android-версии и готовый APK лежат в соседней папке `PARADIGM`.

## Исправление 1.0.1

В версии 1.0 приложение падало сразу после запуска с `EXC_BREAKPOINT`
(`SIGTRAP`) в `TimelineScreen.yearRangeLabel(_:)`.

Причина: во время первого layout pass таймлайн ещё не инициализирован —
`pixelsPerDay == 0`. Вычисление `(0 - 0) / 0` давало `NaN`, а `Int(NaN)`
аварийно завершает процесс в Swift. Исправление:

- все преобразования координат в индексы дней идут через `TimelineMath`;
- `NaN` и бесконечности отклоняются или заменяются безопасным значением;
- `yearRangeLabel` и обзорная линейка не работают с неинициализированным
  viewport;
- календарные индексы ограничены безопасным диапазоном;
- масштабирование, панорамирование, drag, `fit` и раскладка проверяют
  конечность чисел;
- повреждённые записи нормализуются при загрузке.

Добавлены unit-тесты `PARADIGM-Tests/TimelineSafetyTests.swift`, которые
запускаются в GitHub Actions до сборки IPA.


## Что реализовано

- Тёмный таймлайн с капсулами; левый край — начало, правый — окончание.
- Горизонтальный pinch-zoom и панорамирование; бесконечные годы и строки.
- Три уровня времени: годы → месяцы → дни, с плавным переходом.
- Создание и редактирование записей: название, описание, дополнительное поле,
  категория, цвет, диапазон дат, уровень строки (авто или номер).
- Перетаскивание капсул по времени и по строкам.
- Палитры капсул, акцентные цвета, плотность, сетка.
- Архив: автоматическое завершение по дате, возврат на ось, удаление.
- Локальные уведомления за ~24 часа до окончания с действиями «В архив» /
  «Оставить».
- Тройное подтверждение удаления: Да/Нет → свайп → «Да — подтверждаю».
- PIN-защита входа в приложение (4 цифры, соль + SHA-256, хранится в
  UserDefaults). Блокировка при уходе приложения в фон.
- Локальное хранение записей в JSON (`Application Support`).
- Настройки, автор AND1XX, Telegram Leonard0_A.

## Сборка IPA без Mac

Проект рассчитан на GitHub Actions с macOS-раннером. Сборка даёт
**неподписанную** IPA — её нужно подписать на iPhone через Sideloadly,
AltStore или сертификатом Apple Developer.

1. Создайте пустой репозиторий на GitHub.
2. Загрузите **содержимое папки `PARADIGM-iOS` в корень репозитория**
   (`project.yml`, `PARADIGM/`, `.github/` должны лежать в корне).
3. Откройте **Actions → Build unsigned PARADIGM IPA → Run workflow**.
4. Дождитесь зелёной сборки и скачайте артефакт `PARADIGM-unsigned-ipa`.
5. Внутри архива — `PARADIGM-unsigned.ipa`.

Установка на iPhone:

- **Sideloadly / AltStore** — подпись вашим Apple ID. Бесплатный Apple ID:
  приложение работает 7 дней, затем нужно переподписать.
- **Apple Developer** — обычная подпись и срок действия сертификата.

### Загрузка через git

```bash
cd PARADIGM-iOS
git init
git add .
git commit -m "PARADIGM iOS"
git branch -M main
git remote add origin https://github.com/ВАШ_ЛОГИН/paradigm-ios.git
git push -u origin main
```

## Сборка на Mac

```bash
brew install xcodegen
xcodegen generate
open PARADIGM.xcodeproj
```

Из терминала:

```bash
xcodebuild -project PARADIGM.xcodeproj -scheme PARADIGM \
  -sdk iphoneos -configuration Release -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build

mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/PARADIGM.app Payload/
zip -r PARADIGM-unsigned.ipa Payload
```

Для установки через Xcode выберите свою команду разработчика в
**Signing & Capabilities** и запустите на подключённом iPhone.

## Структура

```text
project.yml                     XcodeGen-описание проекта
PARADIGM/
  ParadigmApp.swift             точка входа, блокировка при уходе в фон
  RootView.swift                переходы между экранами
  Models.swift                  модели, даты, палитры, форматирование
  TaskStore.swift               хранение и операции с записями
  TimelineState.swift           масштаб, сдвиг, раскладка капсул
  TimelineScreen.swift          главный экран и тулбар
  TimelineRulerView.swift       линейка лет/месяцев/дней и обзор
  TaskCapsuleView.swift         отрисовка капсулы
  TaskEditorView.swift          создание и редактирование
  TaskDetailView.swift          карточка записи
  ArchiveView.swift             архив
  SettingsView.swift            настройки и защита
  LockView.swift                PIN-вход и установка PIN
  TripleDeleteView.swift        тройное подтверждение удаления
  Notifications.swift           локальные уведомления
  LockManager.swift             хранение и проверка PIN
  Components.swift              общие элементы интерфейса
  Assets.xcassets               иконка приложения
.github/workflows/build-ipa.yml сборка неподписанной IPA в GitHub Actions
```

## Ограничения

- Без Apple MDM / Device Owner приложение не может запретить собственное
  удаление или блокировать другие приложения. PIN защищает только вход
  в PARADIGM.
- Уведомления локальные; серверных push-уведомлений нет.
- Исходники собраны и вычитаны на Windows, финальная компиляция выполняется
  в GitHub Actions (macOS + Xcode), поэтому возможные ошибки сборки
  исправляются по логу Actions.
