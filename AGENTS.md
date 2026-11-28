# AGENTS.md - Calendarium App

## Stack
- Mobile: Flutter (Dart >= 3.6, Impeller), paridade 1:1 Android/iOS, alvo 120Hz.
- Persistencia: SQLite local via Drift (`drift` + `drift_flutter`) + backup JSON local.
- Core -> UI: contrato unico em `docs/core-contract.md` (Streams reativos + `Result<T, CoreFailure>`).
- Updates: GitHub Releases (`Cl0udShifter/Calendarium-app`) via APK in-app (Android) e source JSON SideStore/AltStore (iOS).

## Ambiente Windows e Comandos Exatos
- JDK 17 (Zulu 11 vem antes no PATH): `$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot"`
- Android SDK: `C:\Users\Daniel\AppData\Local\Android\Sdk` (`adb` disponivel no PATH).
- Bootstrap Flutter (se ainda nao instalado): `winget install Google.Flutter` e depois `flutter create . --platforms=android,ios --org com.cl0udshifter --project-name calendarium_app`
- Dependencias + codegen Drift: `flutter pub get; dart run build_runner build --delete-conflicting-outputs`
- Format + Lint: `dart format --output=none --set-exit-if-changed .; flutter analyze`
- Testes: `flutter test`
- Build Android APK: `$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot"; flutter build apk --release`
- Build iOS (.ipa sem assinatura): GitHub Actions `macos-latest` (`flutter build ipa --release --no-codesign`).

## Mapa de Pastas
- `docs/core-contract.md` : modelos, erros tratados, regras de borda e interface Core <-> UI.
- `lib/core/domain/`      : entidades, `LocalDate`/`LocalTime`, motor de feriados BR, recorrencia.
- `lib/core/data/`        : tabelas/DAOs Drift (SQLite) e codec de backup JSON.
- `lib/core/services/`    : agendador de notificacoes locais e updater GitHub Releases.
- `lib/ui/theme/`         : tokens visuais, cores, tipografia e curvas de animacao.
- `lib/ui/calendar/`      : visualizacao de calendario mensal.
- `lib/ui/reminders/`     : lista de lembretes/datas e fluxo rapido de criacao.
- `lib/ui/updates/`       : aviso e fluxo de atualizacao (Android APK / iOS SideStore).
- `test/core/`            : testes unitarios obrigatorios (feriados, dia 31, fuso, backup).
- `test/ui/`              : testes de widget.
- `.github/workflows/`    : pipelines de teste, build Android APK, iOS IPA e source JSON.

## Regras de Contrato
- A camada `lib/ui/` nunca importa `drift`, `http` ou plugins de notificacao/instalacao diretamente.
- Toda mudanca em modelo, erro ou metodo publico do Core exige atualizar `docs/core-contract.md` antes.
