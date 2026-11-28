# Calendarium App

Aplicativo mobile (Android e iOS) focado em calendario simples, lembretes rapidos e datas automaticas do Brasil (feriados nacionais, pontos facultativos e datas comemorativas).

## Arquitetura

- Stack: Flutter (Dart + Impeller) para 120Hz e paridade 1:1 entre Android e iOS.
- Persistencia: SQLite local via Drift + suporte a exportacao/importacao em JSON.
- Notificacoes: 100% locais e offline (`flutter_local_notifications`).
- Atualizacoes: GitHub Releases (download e instalacao de APK in-app no Android; source JSON para SideStore/AltStore no iOS).
- Contrato Core <-> UI: [docs/core-contract.md](docs/core-contract.md).

## Proximo passo de ambiente local (Windows)

1. Instale o Flutter SDK (`winget install Google.Flutter`) e reinicie o terminal.
2. Gere os wrappers nativos `android/` e `ios/` na raiz do projeto:
   ```powershell
   flutter create . --platforms=android,ios --org com.cl0udshifter --project-name calendarium_app
   ```
3. Baixe dependencias e gere o codigo do Drift:
   ```powershell
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ```
