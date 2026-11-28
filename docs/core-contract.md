# Core Contract - Calendarium App

Este documento define o contrato formal entre a camada Core/Backend local (`lib/core/`) e a camada de UI/Frontend (`lib/ui/`). Toda comunicacao passa pela fachada `CalendariumCore`.

## 1. Principios de Fronteira

- **Fluxo unidirecional**: a UI consome `Stream`s reativos para leitura e chama metodos que retornam `Future<Result<T, CoreFailure>>` para comandos.
- **Isolamento de infraestrutura**: `lib/ui/` nunca importa `drift`, `http`, `flutter_local_notifications`, `open_filex`, `url_launcher` ou tipos de banco de dados.
- **Sem excecoes nao tratadas na fronteira**: erros previsiveis sao convertidos em `CoreFailure`. Excecoes inesperadas de sistema sao capturadas, registradas em log e devolvidas como falha tipada.
- **Datas civis locais**: datas de calendario e lembretes usam `LocalDate` (`YYYY-MM-DD`) sem fuso horario. O fuso local do dispositivo so entra no agendamento da notificacao.

---

## 2. Tipos Base e Result

```dart
sealed class Result<T, E> {
  const Result();
}

final class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);
  final T value;
}

final class Err<T, E> extends Result<T, E> {
  const Err(this.failure);
  final E failure;
}
```

### Value Objects

| Tipo | Campos | Invariantes | Serializacao |
| :--- | :--- | :--- | :--- |
| `LocalDate` | `year: int`, `month: int`, `day: int` | `year` em `1900..2199`, `month` em `1..12`, `day` valido para o mes/ano (considerando bissextos) | `YYYY-MM-DD` (ex: `2026-11-27`) |
| `LocalTime` | `hour: int`, `minute: int` | `hour` em `0..23`, `minute` em `0..59` | `HH:mm` (ex: `09:00`) |

---

## 3. Enums de Dominio

| Enum | Valores | Uso |
| :--- | :--- | :--- |
| `RecurrenceRule` | `none`, `daily`, `weekly`, `monthly`, `yearly` | Regra de repeticao de um lembrete |
| `ReminderColorToken` | `coral`, `amber`, `sage`, `sky`, `indigo`, `plum`, `slate` | Token semantico de cor mapeado pela UI em `lib/ui/theme/` |
| `AppThemeMode` | `system`, `light`, `dark` | Preferencia de tema persistida em `AppSettings` |
| `AutoDateCategory` | `nationalHoliday`, `optionalPoint`, `commemorative` | Classificacao das datas automaticas do Brasil |
| `TimelineItemKind` | `userReminder`, `autoBrazilDate` | Origem do item exibido na lista unificada |
| `UpdateChannel` | `androidApk`, `iosSideStore` | Estrategia de entrega de atualizacao por plataforma |
| `UpdateStatus` | `idle`, `checking`, `upToDate`, `updateAvailable`, `downloading`, `readyToInstall`, `requiresExternalStore`, `failed` | Estado da maquina de atualizacao |

---

## 4. Modelos de Dados

### 4.1 `Reminder` (Entidade Persistida)

| Campo | Tipo | Obrigatorio | Regra / Invariante |
| :--- | :--- | :--- | :--- |
| `id` | `String` | Sim | UUIDv4 gerado pelo Core |
| `title` | `String` | Sim | `trim()`, comprimento `1..120` |
| `notes` | `String?` | Nao | `trim()`, `null` se vazio, maximo `500` chars |
| `date` | `LocalDate` | Sim | Data civil ancora do lembrete |
| `time` | `LocalTime?` | Nao | `null` = dia inteiro (usa `AppSettings.defaultAllDayNotifyTime`) |
| `recurrence` | `RecurrenceRule` | Sim | Padrao `RecurrenceRule.none` |
| `color` | `ReminderColorToken` | Sim | Padrao `ReminderColorToken.sky` |
| `notificationsEnabled` | `bool` | Sim | Padrao `true` |
| `isCompleted` | `bool` | Sim | Usado apenas quando `recurrence == none` |
| `lastCompletedOccurrenceDate` | `LocalDate?` | Nao | Ultima ocorrencia concluida para lembretes recorrentes |
| `createdAtUtc` | `DateTime` | Sim | UTC imutavel na criacao |
| `updatedAtUtc` | `DateTime` | Sim | UTC atualizado em toda mutacao |

### 4.2 `AutoBrazilDate` (Calculada em Memoria pelo Core)

Datas brasileiras nao dependem de rede nem de tabela estatica anual; sao geradas deterministicamente para qualquer ano `1900..2199`.

| Campo | Tipo | Obrigatorio | Regra |
| :--- | :--- | :--- | :--- |
| `id` | `String` | Sim | Chave deterministica `br:<year>:<slug>` (ex: `br:2026:carnaval`) |
| `title` | `String` | Sim | Nome oficial/popular em pt-BR |
| `date` | `LocalDate` | Sim | Data civil calculada para o ano |
| `category` | `AutoDateCategory` | Sim | `nationalHoliday`, `optionalPoint` ou `commemorative` |
| `isMovable` | `bool` | Sim | `true` para datas derivadas de Pascoa ou n-esimo domingo |
| `description` | `String?` | Nao | Descricao curta opcional |

### 4.3 `AppSettings` (Entidade Persistida - Singleton `id = 1`)

| Campo | Tipo | Padrao | Descricao |
| :--- | :--- | :--- | :--- |
| `defaultAllDayNotifyTime` | `LocalTime` | `09:00` | Horario padrao para lembretes sem hora definida |
| `weekStartsOnMonday` | `bool` | `false` | `false` = domingo primeiro (padrao BR) |
| `showNationalHolidays` | `bool` | `true` | Exibir feriados nacionais BR |
| `showOptionalPoints` | `bool` | `true` | Exibir pontos facultativos principais (Carnaval, Cinzas, Corpus Christi) |
| `showCommemorativeDates` | `bool` | `true` | Exibir datas comemorativas BR |
| `notifyOnBrazilHolidays` | `bool` | `false` | Opt-in para notificar feriados nacionais as `defaultAllDayNotifyTime` |
| `autoCheckUpdatesOnLaunch` | `bool` | `true` | Verificar GitHub Releases ao abrir o app |
| `skippedReleaseTag` | `String?` | `null` | Ultima tag ignorada pelo usuario (ex: `v0.2.0`) |
| `themeMode` | `AppThemeMode` | `system` | Tema escolhido pelo usuario (`system`, `light`, `dark`) |

### 4.4 Modelos de Leitura para a UI (Projections)

**`CalendarDayMarker`** (marcador individual de lembrete na grade mensal):
- `color: ReminderColorToken`
- `isCompleted: bool`

**`CalendarDaySummary`** (otimizado para grade mensal em 120Hz):
- `date: LocalDate`
- `reminderColors: List<ReminderColorToken>` (maximo 3 cores distintas para marcadores visuais)
- `reminderMarkers: List<CalendarDayMarker>` (maximo 3 marcadores ordenados com pendentes primeiro e concluidos depois, preservando estado `isCompleted` por ocorrencia)
- `reminderCount: int`
- `pendingReminderCount: int`
- `completedReminderCount: int`
- `hasNationalHoliday: bool`
- `hasOptionalPoint: bool`
- `hasCommemorativeDate: bool`

**`CalendarMonthData`**:
- `year: int`
- `month: int`
- `days: Map<LocalDate, CalendarDaySummary>`

**`TimelineOccurrence`** (item unificado para a tela de Lembretes/Datas e detalhe do dia):
- `occurrenceId: String` (`rem:<reminderId>:<YYYY-MM-DD>` ou `br:<year>:<slug>`)
- `kind: TimelineItemKind`
- `date: LocalDate`
- `time: LocalTime?`
- `title: String`
- `subtitle: String?`
- `color: ReminderColorToken?`
- `autoCategory: AutoDateCategory?`
- `isCompleted: bool`
- `isRecurring: bool`
- `sourceReminderId: String?` (`null` para datas automaticas)

### 4.5 DTOs de Entrada, Backup e Updater

**`CreateReminderInput`**:
- `title: String`
- `date: LocalDate`
- `time: LocalTime?`
- `notes: String?`
- `recurrence: RecurrenceRule = RecurrenceRule.none`
- `color: ReminderColorToken = ReminderColorToken.sky`
- `notificationsEnabled: bool = true`

**`UpdateReminderInput`**:
- `id: String`
- `title: String`
- `date: LocalDate`
- `time: LocalTime?`
- `notes: String?`
- `recurrence: RecurrenceRule`
- `color: ReminderColorToken`
- `notificationsEnabled: bool`

**`TimelineFilter`**:
- `fromDate: LocalDate`
- `toDate: LocalDate`
- `includeCompleted: bool = true`
- `includeUserReminders: bool = true`
- `includeAutoBrazilDates: bool = true`
- `searchQuery: String?`

**`ReleaseInfo`**:
- `tagName: String` (ex: `v0.2.0`)
- `versionName: String` (ex: `0.2.0`)
- `releaseNotes: String`
- `publishedAtUtc: DateTime`
- `channel: UpdateChannel`
- `downloadUrl: Uri` (APK no Android; URL do source JSON ou release no iOS)
- `assetSizeBytes: int?`
- `sha256: String?`
- `sideStoreSourceUrl: Uri?`

**`UpdateProgress`**:
- `status: UpdateStatus`
- `bytesReceived: int`
- `totalBytes: int?`
- `localFilePath: String?`
- `release: ReleaseInfo?`
- `failure: CoreFailure?`

**`BackupBundle`** (JSON v1):
- `schemaVersion: int` (`1`)
- `exportedAtUtc: DateTime`
- `appVersion: String`
- `settings: AppSettings`
- `reminders: List<Reminder>`

**`ImportBackupReport`**:
- `importedCount: int`
- `skippedCount: int`
- `replacedExisting: bool`

---

## 5. Regras de Dominio e Casos de Borda

1. **Datas Automaticas do Brasil**:
   - **Feriados nacionais fixos**: 01/01 Confraternizacao Universal, 21/04 Tiradentes, 01/05 Dia do Trabalho, 07/09 Independencia do Brasil, 12/10 Nossa Senhora Aparecida, 02/11 Finados, 15/11 Proclamacao da Republica, 20/11 Dia Nacional de Zumbi e da Consciencia Negra, 25/12 Natal.
   - **Moveis baseados na Pascoa** (algoritmo gregoriano de Meeus/Jones/Butcher):
     - Carnaval (Segunda: `Pascoa - 48d`, Terca: `Pascoa - 47d`) [`optionalPoint`]
     - Quarta-feira de Cinzas (`Pascoa - 46d`) [`optionalPoint`]
     - Sexta-feira Santa (`Pascoa - 2d`) [`nationalHoliday`]
     - Pascoa (`Pascoa`) [`commemorative`]
     - Corpus Christi (`Pascoa + 60d`) [`optionalPoint`]
   - **Datas comemorativas BR**: 08/03 Dia Internacional da Mulher, 2o domingo de maio (Dia das Maes), 12/06 Dia dos Namorados, 2o domingo de agosto (Dia dos Pais), 12/10 Dia das Criancas, 31/12 Vespera de Ano Novo.
2. **Recorrencia com Dia 31 e Ano Bissexto**:
   - `monthly` com ancora no dia `D`: no mes alvo `(Y, M)`, ocorre em `min(D, ultimoDiaDoMes(Y, M))`. A data ancora nunca e sobrescrita, evitando perda permanente do dia 31 apos fevereiro.
   - `yearly` com ancora em `29/02`: em anos nao bissextos ocorre em `28/02`, voltando para `29/02` nos anos bissextos.
3. **Lembretes de Dia Inteiro**:
   - `time == null` dispara no horario `AppSettings.defaultAllDayNotifyTime` (padrao `09:00`) no fuso atual do dispositivo.
   - Alterar `defaultAllDayNotifyTime` reagenda automaticamente todas as notificacoes pendentes de dia inteiro.
4. **Ordenacao na Lista Unificada (`TimelineOccurrence`)**:
   - Ordenado por `date` ascendente -> datas automaticas primeiro no topo do dia -> lembretes dia inteiro -> lembretes com horario ascendente -> `title` alfabetico (pt-BR).
5. **Limite de Notificacoes e Reboot**:
   - O agendador mantem uma janela deslizante de no maximo **60 notificacoes pendentes** (margem segura abaixo do limite rigido de 64 do iOS).
   - No Android, o boot receiver (`RECEIVE_BOOT_COMPLETED` / `MY_PACKAGE_REPLACED`) chama `rescheduleAllNotifications()`.
   - Ao retornar ao primeiro plano (`onAppResumed()`), o Core reconcilia notificacoes caso o fuso horario ou a data do sistema tenham mudado.

---

## 6. Erros Tratados (`CoreFailure`)

```dart
sealed class CoreFailure {
  const CoreFailure({required this.code, required this.message});
  final String code;
  final String message;
}
```

| Subtipo | Codigos (`code`) | Acao esperada na UI |
| :--- | :--- | :--- |
| `ValidationFailure(field)` | `EMPTY_TITLE`, `TITLE_TOO_LONG`, `NOTES_TOO_LONG`, `INVALID_DATE`, `INVALID_TIME` | Destacar campo invalido no formulario |
| `NotFoundFailure(entity, id)` | `REMINDER_NOT_FOUND` | Fechar editor/detalhe e atualizar lista |
| `StorageFailure` | `DB_OPEN_FAILED`, `DB_READ_FAILED`, `DB_WRITE_FAILED`, `DB_MIGRATION_FAILED` | Exibir alerta com opcao de tentar novamente |
| `NotificationFailure` | `PERMISSION_DENIED`, `EXACT_ALARM_DENIED`, `SCHEDULE_FAILED` | Informar lembrete salvo sem alerta e oferecer atalho para ajustes |
| `BackupFailure` | `INVALID_JSON`, `UNSUPPORTED_SCHEMA_VERSION`, `BACKUP_IO_ERROR` | Informar motivo do erro sem alterar dados existentes |
| `UpdateFailure` | `NETWORK_UNAVAILABLE`, `GITHUB_RATE_LIMITED`, `ASSET_NOT_FOUND`, `CHECKSUM_MISMATCH`, `INSTALL_PERMISSION_DENIED`, `UNSUPPORTED_PLATFORM` | Exibir mensagem clara e link manual para GitHub Releases |

---

## 7. Interface Publica do Core (`CalendariumCore`)

A UI acessa apenas esta interface (injetada na raiz do app).

```dart
abstract interface class CalendariumCore {
  // Ciclo de vida
  Future<Result<void, CoreFailure>> initialize();
  Future<void> onAppResumed();
  Future<Result<void, CoreFailure>> rescheduleAllNotifications();
  Future<void> dispose();

  // Leituras reativas (Streams)
  Stream<CalendarMonthData> watchMonth(int year, int month);
  Stream<List<TimelineOccurrence>> watchDayOccurrences(LocalDate date);
  Stream<List<TimelineOccurrence>> watchTimeline(TimelineFilter filter);
  Stream<AppSettings> watchSettings();
  Stream<UpdateProgress> watchUpdateProgress();

  // Consultas pontuais
  Future<Result<Reminder, CoreFailure>> getReminderById(String id);
  List<AutoBrazilDate> getBrazilDatesForYear(int year);

  // Comandos de lembretes
  Future<Result<Reminder, CoreFailure>> createReminder(CreateReminderInput input);
  Future<Result<Reminder, CoreFailure>> updateReminder(UpdateReminderInput input);
  Future<Result<void, CoreFailure>> deleteReminder(String id);
  Future<Result<Reminder, CoreFailure>> toggleOccurrenceCompletion({
    required String reminderId,
    required LocalDate occurrenceDate,
  });

  // Configuracoes e permissoes
  Future<Result<AppSettings, CoreFailure>> updateSettings(AppSettings settings);
  Future<Result<bool, CoreFailure>> requestNotificationPermission();

  // Backup local JSON
  Future<Result<String, CoreFailure>> exportBackupJson();
  Future<Result<ImportBackupReport, CoreFailure>> importBackupJson(
    String jsonPayload, {
    bool replaceExisting = false,
  });

  // Atualizacao via GitHub Releases
  Future<Result<ReleaseInfo?, CoreFailure>> checkForUpdate({
    bool ignoreSkippedTag = false,
  });
  Future<Result<void, CoreFailure>> startAndroidUpdate(ReleaseInfo release);
  Future<Result<void, CoreFailure>> openIosSideStoreUpdate(ReleaseInfo release);
  Future<Result<void, CoreFailure>> skipReleaseTag(String tagName);
}
```

---

## 8. Contrato de Persistencia SQLite (Drift)

### Tabela `reminders`
- `id TEXT PRIMARY KEY`
- `title TEXT NOT NULL`
- `notes TEXT NULL`
- `date_iso TEXT NOT NULL` (`YYYY-MM-DD`)
- `time_iso TEXT NULL` (`HH:mm`)
- `recurrence TEXT NOT NULL` (`none|daily|weekly|monthly|yearly`)
- `color_token TEXT NOT NULL`
- `notifications_enabled INTEGER NOT NULL DEFAULT 1`
- `is_completed INTEGER NOT NULL DEFAULT 0`
- `last_completed_date_iso TEXT NULL`
- `created_at_utc INTEGER NOT NULL` (epoch ms UTC)
- `updated_at_utc INTEGER NOT NULL` (epoch ms UTC)
- Indices: `idx_reminders_date_iso`, `idx_reminders_recurrence`.

### Tabela `app_settings`
- `id INTEGER PRIMARY KEY CHECK (id = 1)`
- `default_all_day_time_iso TEXT NOT NULL DEFAULT '09:00'`
- `week_starts_on_monday INTEGER NOT NULL DEFAULT 0`
- `show_national_holidays INTEGER NOT NULL DEFAULT 1`
- `show_optional_points INTEGER NOT NULL DEFAULT 1`
- `show_commemorative_dates INTEGER NOT NULL DEFAULT 1`
- `notify_on_brazil_holidays INTEGER NOT NULL DEFAULT 0`
- `auto_check_updates_on_launch INTEGER NOT NULL DEFAULT 1`
- `skipped_release_tag TEXT NULL`
- `theme_mode TEXT NOT NULL DEFAULT 'system'` (`system|light|dark`; migracao v1 -> v2)

---

## 9. Contrato do Sistema de Atualizacao (GitHub Releases)

- **Endpoint**: `GET https://api.github.com/repos/Cl0udShifter/Calendarium-app/releases/latest`
- **Convencao de tag**: SemVer com prefixo `v` (`vMAJOR.MINOR.PATCH`). Comparacao estrita por SemVer contra `PackageInfo.version`.
- **Assets esperados em cada Release**:
  - `calendarium-android-vX.Y.Z.apk`
  - `calendarium-ios-vX.Y.Z-unsigned.ipa`
  - `checksums.sha256` (validacao SHA-256 obrigatoria antes de disparar o instalador no Android)
- **Android**: `startAndroidUpdate` baixa o `.apk` para o diretorio temporario do app emitindo `UpdateProgress`, valida o SHA-256 e invoca `open_filex` para abrir o instalador nativo.
- **iOS**: `openIosSideStoreUpdate` abre o link do source JSON do repositorio (`sidestore://source?url=https://raw.githubusercontent.com/Cl0udShifter/Calendarium-app/main/docs/sidestore-source.json`) com fallback para a pagina da Release no navegador.
