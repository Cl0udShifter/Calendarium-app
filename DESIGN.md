---
name: Calendarium App - Ritmo Tatil
description: Sistema visual tatil, calmo e fisico para calendario, lembretes e datas do Brasil em Flutter (Android/iOS 1:1 a 120Hz).
colors:
  primary-light: "#0b6e8a"
  primary-pressed-light: "#08576e"
  on-primary-light: "#ffffff"
  bg-light: "#ffffff"
  surface-light: "#f3f5f8"
  surface-elevated-light: "#e8edf3"
  ink-light: "#14181f"
  muted-light: "#596375"
  faint-light: "#8b95a7"
  border-light: "#e4e8ee"
  holiday-light: "#d9383e"
  holiday-bg-light: "#fff1f1"
  optional-point-light: "#b4690e"
  optional-point-bg-light: "#fff8eb"
  commemorative-light: "#1e7a56"
  commemorative-bg-light: "#edf8f3"
  primary-dark: "#38a3c2"
  primary-pressed-dark: "#54b5d1"
  on-primary-dark: "#081318"
  bg-dark: "#111317"
  surface-dark: "#1a1e24"
  surface-elevated-dark: "#232931"
  ink-dark: "#f4f6f8"
  muted-dark: "#9aa6b8"
  faint-dark: "#667285"
  border-dark: "#262d37"
  holiday-dark: "#f87171"
  holiday-bg-dark: "#2b1719"
  optional-point-dark: "#f5b041"
  optional-point-bg-dark: "#2b2214"
  commemorative-dark: "#4ade80"
  commemorative-bg-dark: "#13291e"
  token-coral-light: "#e5484d"
  token-amber-light: "#d98212"
  token-sage-light: "#238a5e"
  token-sky-light: "#0b6e8a"
  token-indigo-light: "#4a56c8"
  token-plum-light: "#8e44b8"
  token-slate-light: "#596375"
  token-coral-dark: "#f87171"
  token-amber-dark: "#fbbf24"
  token-sage-dark: "#34d399"
  token-sky-dark: "#38bdf8"
  token-indigo-dark: "#818cf8"
  token-plum-dark: "#c084fc"
  token-slate-dark: "#94a3b8"
  status-success-light: "#1e7a56"
  status-warning-light: "#b4690e"
  status-error-light: "#c92a2a"
  status-success-dark: "#34d399"
  status-warning-dark: "#fbbf24"
  status-error-dark: "#f87171"
typography:
  display:
    fontFamily: "Albert Sans, system-ui, sans-serif"
    fontSize: "28px"
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: "-0.025em"
  headline:
    fontFamily: "Albert Sans, system-ui, sans-serif"
    fontSize: "22px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.02em"
  title:
    fontFamily: "Albert Sans, system-ui, sans-serif"
    fontSize: "16px"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "-0.01em"
  body:
    fontFamily: "Albert Sans, system-ui, sans-serif"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.45
    letterSpacing: "0em"
  body-medium:
    fontFamily: "Albert Sans, system-ui, sans-serif"
    fontSize: "15px"
    fontWeight: 500
    lineHeight: 1.4
    letterSpacing: "-0.005em"
  label:
    fontFamily: "Albert Sans, system-ui, sans-serif"
    fontSize: "13px"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "0em"
  caption:
    fontFamily: "Albert Sans, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 500
    lineHeight: 1.35
    letterSpacing: "0.005em"
  day-number:
    fontFamily: "Albert Sans, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 600
    lineHeight: 1
    letterSpacing: "0em"
    fontFeature: "tnum"
rounded:
  xs: "6px"
  sm: "10px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  full: "9999px"
spacing:
  xxs: "4px"
  xs: "8px"
  sm: "12px"
  md: "16px"
  lg: "20px"
  xl: "24px"
  xxl: "32px"
components:
  button-primary:
    backgroundColor: "{colors.primary-light}"
    textColor: "{colors.on-primary-light}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    padding: "12px 20px"
    height: "48px"
  button-primary-pressed:
    backgroundColor: "{colors.primary-pressed-light}"
    textColor: "{colors.on-primary-light}"
  button-secondary:
    backgroundColor: "{colors.surface-light}"
    textColor: "{colors.ink-light}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    padding: "12px 16px"
    height: "44px"
  button-today-pill:
    backgroundColor: "{colors.surface-light}"
    textColor: "{colors.primary-light}"
    typography: "{typography.label}"
    rounded: "{rounded.full}"
    padding: "6px 14px"
    height: "32px"
  fab-quick-add:
    backgroundColor: "{colors.primary-light}"
    textColor: "{colors.on-primary-light}"
    rounded: "{rounded.full}"
    width: "56px"
    height: "56px"
  card-occurrence:
    backgroundColor: "{colors.surface-light}"
    textColor: "{colors.ink-light}"
    rounded: "{rounded.lg}"
    padding: "14px 16px"
  card-brazil-holiday:
    backgroundColor: "{colors.holiday-bg-light}"
    textColor: "{colors.holiday-light}"
    rounded: "{rounded.lg}"
    padding: "14px 16px"
  input-field:
    backgroundColor: "{colors.surface-light}"
    textColor: "{colors.ink-light}"
    typography: "{typography.body}"
    rounded: "{rounded.md}"
    padding: "12px 14px"
    height: "48px"
  chip-filter:
    backgroundColor: "{colors.surface-light}"
    textColor: "{colors.muted-light}"
    typography: "{typography.caption}"
    rounded: "{rounded.full}"
    padding: "8px 14px"
    height: "34px"
  chip-filter-selected:
    backgroundColor: "{colors.primary-light}"
    textColor: "{colors.on-primary-light}"
  bottom-nav:
    backgroundColor: "{colors.bg-light}"
    textColor: "{colors.muted-light}"
    typography: "{typography.caption}"
    height: "64px"
---

# Design System: Calendarium App (Ritmo Tatil)

## Overview

**Creative North Star: "Ritmo Tatil"**

Calendarium App e um instrumento diario de tempo, lembretes e datas brasileiras com paridade visual 1:1 entre Android e iOS sobre Flutter/Impeller a 120Hz. A estetica **Ritmo Tatil** une a clareza silenciosa de lista do Things 3, a leitura espacial imediata por densidade do Moleskine Timepage e a fluidez fisica do Superlist. O cromo da interface desaparece em fundos limpos e superficies tonais sem bordas pesadas, deixando a cor trabalhar apenas onde ha informacao real: o dia selecionado, a ocupacao de cada data no mes, os 7 tokens de cor dos lembretes e a distincao instantanea de feriados nacionais, pontos facultativos e datas comemorativas do Brasil.

Em vez de decorar telas com sombras fortes, gradientes ou caixas dentro de caixas, a hierarquia nasce de tres decisoes firmes: separacao por degrau tonal suave (`#FFFFFF` para `#F3F5F8` no Light; `#111317` para `#1A1E24` no Dark), tipografia geometrica humanista unica com numerais tabulares rigorosos (`Albert Sans`) e feedback fisico imediato em 120Hz (molas curtas ao selecionar um dia, concluir um lembrete ou abrir a folha de criacao rapida). O aplicativo rejeita explicitamente esteticas genericas de templates: sem gradientes decorativos, sem efeitos de brilho (glow), sem icones dentro de quadrados coloridos, sem preto OLED puro (`#000000`) e sem modais lentos de varias etapas para criar um lembrete simples.

**Key Characteristics:**
- Paridade completa Light e Dark desde o primeiro dia, seguindo o tema do sistema com opcao de alternancia ou override futuro sem perda de contraste WCAG AA.
- Grade mensal com **heatmap tonal sutil** proporcional a `CalendarDaySummary.reminderCount`, permitindo ler o ritmo do mes em menos de um segundo.
- Cromo silencioso e cor concentrada nos dados: Azul Petroleo (`#0B6E8A` / `#38A3C2`) para acao e foco; Coral-Vermelho (`#D9383E` / `#F87171`) reservado a feriados nacionais.
- Criacao de lembrete em menos de 3 segundos via FAB circular + folha compacta flutuante sobre o teclado.
- Isolamento estrito de arquitetura: `lib/ui/theme/` concentra todos os tokens via `ThemeExtension`, sem nunca importar `drift`, `http` ou plugins nativos.

---

## Colors

A paleta segue estrategia **Restrained** (neutros limpos + um acento principal de comando + sinalizacao semantica de dados), calibrada simultaneamente para Light (canvas branco puro com cartoes frios suaves) e Dark (carvao profundo com camadas elevadas por luminosidade).

### Primary
- **Azul Petroleo (Light)** (`#0B6E8A`) / **Petroleo Claro (Dark)** (`#38A3C2`): cor exclusiva de acao primaria, FAB de criacao rapida, dia selecionado na grade mensal, aba ativa na navegacao inferior, chips ativos e links de acao ("Hoje", "Atualizar"). Contraste superior a 5.7:1 no Light com texto branco (`#FFFFFF`) e 6.9:1 no Dark com texto escuro (`#081318`).
- **Petroleo Pressionado (Light)** (`#08576E`) / **Petroleo Pressionado (Dark)** (`#54B5D1`): estado de toque (`pressed`) de botoes primarios e FAB.

### Secondary (Datas Automaticas do Brasil - `AutoDateCategory`)
Cada categoria gerada pelo motor `BrazilDatesEngine` possui identidade cromatica propria, sempre em par "superficie tintada suave + tinta de alto contraste":
- **Feriado Nacional (`AutoDateCategory.nationalHoliday`)**:
  - Light: tinta Vermelho Feriado (`#D9383E`) sobre fundo Nevoa Coral (`#FFF1F1`).
  - Dark: tinta Coral Luminoso (`#F87171`) sobre fundo Rubi Escuro (`#2B1719`).
  - Uso: cartao de feriado no topo do dia, numero do dia na grade mensal e badge "Feriado".
- **Ponto Facultativo (`AutoDateCategory.optionalPoint`)**:
  - Light: tinta Ambar Queimado (`#B4690E`) sobre fundo Mel Suave (`#FFF8EB`).
  - Dark: tinta Ambar Claro (`#F5B041`) sobre fundo Ocre Escuro (`#2B2214`).
  - Uso: Carnaval, Quarta-feira de Cinzas e Corpus Christi.
- **Data Comemorativa (`AutoDateCategory.commemorative`)**:
  - Light: tinta Verde Folha (`#1E7A56`) sobre fundo Menta Suave (`#EDF8F3`).
  - Dark: tinta Menta Clara (`#4ADE80`) sobre fundo Floresta Escura (`#13291E`).
  - Uso: Dia das Maes, Dia dos Namorados, Dia dos Pais, Dia das Criancas, etc.

### Neutral
- **Canvas Principal**: Branco Puro (`#FFFFFF`) no Light; Carvao Profundo (`#111317`) no Dark. Evita `#000000` absoluto para eliminar halacao de texto branco em telas OLED a 120Hz.
- **Superficie de Cartao (Nivel 1)**: Cinza Nevoa (`#F3F5F8`) no Light; Carvao Elevado (`#1A1E24`) no Dark. Usada em linhas de lembrete, inputs, chips inativos, secoes de ajustes e botoes secundarios.
- **Superficie de Destaque / Hover / Pressed (Nivel 2)**: Cinza Pedra (`#E8EDF3`) no Light; Ardosia Escura (`#232931`) no Dark. Usada em estados pressionados, track de controles segmentados e selecao de linha.
- **Tinta Principal**: Grafite Profundo (`#14181F`) no Light; Gelo Suave (`#F4F6F8`) no Dark.
- **Tinta Secundaria**: Ardosia Media (`#596375`) no Light; Cinza Prata (`#9AA6B8`) no Dark. Usada em horarios, notas, metadados e legendas (contraste >= 5.3:1 sobre superficies Nivel 1).
- **Tinta Suave / Desabilitada**: Cinza Neblina (`#8B95A7`) no Light; Cinza Fosco (`#667285`) no Dark. Restrita a dias fora do mes atual, placeholders e itens concluidos.
- **Divisor Sutil**: Borda Fina (`#E4E8EE`) no Light; Borda Carvao (`#262D37`) no Dark. Aplicada apenas na borda superior da barra de navegacao inferior, borda de sheets e separadores internos de ajustes.

### Mapa dos 7 `ReminderColorToken` (Contrato do Core)
Mapeamento obrigatorio em `lib/ui/theme/calendarium_colors.dart` para todos os valores de `ReminderColorToken`:

| Token (`ReminderColorToken`) | Light Hex | Dark Hex | Uso Principal |
| :--- | :--- | :--- | :--- |
| `coral` | `#E5484D` | `#F87171` | Ponto da grade, anel do checkbox, ponto de selecao |
| `amber` | `#D98212` | `#FBBF24` | Ponto da grade, anel do checkbox, ponto de selecao |
| `sage` | `#238A5E` | `#34D399` | Ponto da grade, anel do checkbox, ponto de selecao |
| `sky` (padrao do Core) | `#0B6E8A` | `#38BDF8` | Ponto da grade, anel do checkbox, ponto de selecao |
| `indigo` | `#4A56C8` | `#818CF8` | Ponto da grade, anel do checkbox, ponto de selecao |
| `plum` | `#8E44B8` | `#C084FC` | Ponto da grade, anel do checkbox, ponto de selecao |
| `slate` | `#596375` | `#94A3B8` | Ponto da grade, anel do checkbox, ponto de selecao |

### Escala do Heatmap Mensal (`CalendarDaySummary.reminderCount`)
Na grade mensal, celulas nao selecionadas e sem feriado nacional recebem preenchimento tonal progressivo derivado da cor primaria:
- `0 lembretes`: transparente.
- `1 lembrete`: Light `primary-light` a `6%` de opacidade / Dark `primary-dark` a `11%`.
- `2 lembretes`: Light `primary-light` a `11%` de opacidade / Dark `primary-dark` a `18%`.
- `3 ou mais lembretes`: Light `primary-light` a `17%` de opacidade / Dark `primary-dark` a `26%`.
- Dias com `hasNationalHoliday == true` (quando nao selecionados): usam `holiday-bg-light` / `holiday-bg-dark` no lugar do heatmap azul para garantir que feriados nacionais nunca se confundam com ocupacao comum.

### Named Rules
**The Data-Carries-Color Rule.** No minimo 90% da tela permanece em neutros (branco/cinza ou carvao). Cor saturada aparece exclusivamente em dados (pontos de lembrete, checkboxes, feriados BR) e no ponto unico de acao primaria (FAB, botao confirmar, dia selecionado).

**The No-Pure-Black Rule.** Nunca usar `#000000` como fundo de tela ou cartao no modo Dark. O chao mais escuro do sistema e `#111317`.

---

## Typography

**Display & UI Font:** **Albert Sans** (Google Fonts / SIL OFL, empacotada localmente em `assets/fonts/` para funcionamento 100% offline e zero flicker na inicializacao). Fallback de seguranca: `SF Pro Text` (iOS) / `Roboto` (Android).

**Character:** Uma unica familia geometrica humanista com abertura generosa, otimo suporte a diacriticos do portugues brasileiro (`ç`, `ã`, `é`, `ô`) e contraste nitido entre pesos (`400`, `500`, `600`, `700`). A escolha por familia unica elimina ruido tipografico em telas de uso frequente e garante paridade exata de metricas entre Android e iOS.

### Hierarchy
- **Display** (`700`, `28px`, line-height `1.15`, tracking `-0.025em`): titulo do mes no modo expandido ou cabecalho de ano na tela de Datas BR.
- **Headline** (`700`, `22px`, line-height `1.2`, tracking `-0.02em`): titulo principal de tela no AppBar (`Novembro`, `Lembretes`, `Ajustes`, `Datas do Brasil`).
- **Title** (`600`, `16px`, line-height `1.3`, tracking `-0.01em`): cabecalho do dia selecionado (`Sex, 27 nov`), titulo de bottom sheet e titulos de secao em Ajustes.
- **Body Medium** (`500`, `15px`, line-height `1.4`, tracking `-0.005em`): titulo de cada ocorrencia de lembrete ou feriado na lista.
- **Body** (`400`, `15px`, line-height `1.45`, tracking `0em`): texto de notas (`Reminder.notes`), descricoes de `AutoBrazilDate.description`, textos de dialogo e campos de entrada.
- **Label** (`600`, `13px`, line-height `1.3`, tracking `0em`): rotulos de botoes, pill "Hoje", badges de categoria (`Feriado`, `Facultativo`, `Comemorativa`) e subtitulos de data na Agenda.
- **Caption** (`500`, `12px`, line-height `1.35`, tracking `0.005em`): horarios (`14:30`, `Dia inteiro`), rotulos da barra inferior, indicadores de recorrencia e metadados de versao.
- **Day Number** (`600`, `14px`, line-height `1.0`, `FontFeature.tabularFigures()`): numeros de `1` a `31` nas celulas da grade mensal.

### Named Rules
**The Tabular Numerals Rule.** Todo numero de dia na grade, horario (`HH:mm`), contagem regressiva de feriados, barra de progresso de download e versao SemVer (`v0.2.0`) DEVE usar `fontFeatures: [FontFeature.tabularFigures()]` para alinhamento vertical perfeito e zero trepidacao durante animacoes.

**The Floor-At-12px Rule.** Nenhum texto legivel da interface pode ficar abaixo de `12px` (unica excecao: sigla de 1 letra do dia da semana no topo da grade pode usar `11px` em peso `600`). Todo texto respeita `MediaQuery.textScalerOf(context)` com limite controlado (`clamp(0.85, 1.35)`) para evitar quebra de celulas na grade mensal.

---

## Layout

### Grid, Margens e Ritmo Espacial
- **Sistema base de 4px**: todos os espacamentos derivam de multiplos de `4px` (`4, 8, 12, 16, 20, 24, 32`).
- **Margem lateral padrao**: `16px` em telas de `360px` a `430px` de largura; `20px` em telas >= `430px`. Em tablets ou telas largas (`>= 640px`), o conteudo centraliza em uma coluna maxima de `560px` (ou split lateral de duas colunas: grade mensal fixa a esquerda `360px` + lista do dia a direita ocupando o restante).
- **Alvos de toque**: minimo absoluto de `44x44dp` (preferencial `48x48dp`) para todos os botoes, linhas interativas, checkboxes e celulas do calendario.
- **Safe Areas**: respeito rigoroso a `SafeArea` (notch/Dynamic Island no topo, indicador gestual no rodape) em todas as telas e bottom sheets.

### Arquitetura das 4 Superficies Principais

#### 1. Tela de Calendario (`lib/ui/calendar/`)
- **Cabecalho compacto (`60px`) com zoom semantico**: a esquerda, ano discreto (`12px` muted) sobre o nome do mes (`22px` bold). Tocar no mes executa animacao de zoom-out no proprio calendario exibindo os 12 meses do ano (3x4); tocar no ano executa novo zoom-out exibindo blocos de 12 anos (`1900..2199`). A direita, botao pill `Hoje` e icone do **Guia Anual de Datas BR**.
- **Grade Mensal (`PageView` horizontal em 120Hz)**:
  - Cabecalho de 7 colunas respeitando `AppSettings.weekStartsOnMonday` (`D S T Q Q S S` ou `S T Q Q S S D`).
  - Altura adaptativa suave entre 5 e 6 semanas (`180ms easeOutCubic`), com cache de mes em memoria e fundo opaco `bg` para eliminar qualquer piscada escura durante swipe horizontal.
  - Cada celula tem altura fixa de `44px`, `4px` de gutter, suporte a **toque longo (long-press)** para abrir diretamente a folha de criacao rapida naquela data, e marcadores abaixo do numero: ate 3 pontos (`4.5px`, preenchido para pendente e opacidade reduzida para concluido) quando `reminderCount <= 3`, ou 2 pontos + indicador tabular `+N` quando houver 4 ou mais lembretes.
- **Painel do Dia Selecionado (abaixo da grade)**:
  - Cabecalho de secao com data por extenso (`Sex, 27 nov` + badge `Hoje` se aplicavel), botao `Expandir` quando houver 4 ou mais itens (abrindo folha ampla com todos os compromissos do dia) e contador discreto (`3 itens`).
  - Lista rolavel (`ListView.separated`, gap `8px`) exibindo `watchDayOccurrences(selectedDate)` com suporte a **toque longo** e **swipe para a esquerda** para excluir com confirmacao.
  - **Estado vazio do dia**: cartao silencioso em `surface` com texto direto ("Dia livre") e atalho inline "+ Adicionar neste dia" (sem ilustracoes genericas).
  - Padding inferior de `88px` para que o FAB nunca cubra o ultimo item da lista ao rolar ate o fim.

#### 2. Tela de Lembretes / Agenda (`lib/ui/reminders/`)
- **Cabecalho**: titulo `Lembretes` + pilula de periodo (`30 dias`, `Este mes`, `Ano YYYY`) que abre um **bottom sheet arredondado** no mesmo padrao visual do seletor de Repeticao.
- **Busca + Toggle de concluidos**: campo de busca inline (`48px`, fundo `surface`) lado a lado com botao dedicado de olho (`48x48px`) para ocultar/mostrar lembretes concluidos, separando claramente acao binaria de filtro de categoria.
- **Segmented control de 3 partes fixas** (`Tudo | Lembretes | Datas`): ocupa 100% da largura util sem scroll horizontal, com pilula deslizante de `180ms`.
- **Lista cronologica agrupada por data**: cabecalhos agrupados por dia, com toque para editar, toque no circulo para concluir, e **toque longo ou deslize para a esquerda** para excluir com confirmacao.

#### 3. Fluxo de Criacao / Edicao Rapida (`lib/ui/reminders/`)
- Acionado pelo FAB circular (`56px`) nas abas Calendario e Lembretes.
- Abre um **Modal Bottom Sheet compacto** (`rounded.xl` no topo, `24px`), que acompanha o teclado (`viewInsets.bottom`) mantendo todos os controles essenciais visiveis sem rolagem:
  1. Campo de titulo com `autofocus: true`, placeholder "Novo lembrete", contador sutil se passar de 100/120 caracteres.
  2. Campo secundario discreto de notas (expansivel ate 3 linhas, limite 500 chars).
  3. **Linha horizontal de chips interativos**:
     - `Data` (pre-preenchida com o dia selecionado no calendario; abre seletor de data).
     - `Horario` (`Dia inteiro` por padrao, exibe `09:00` como referencia de alerta; abre seletor de hora + opcao limpar para dia inteiro).
     - `Repetir` (`Nao repete`, `Diario`, `Semanal`, `Mensal`, `Anual`).
     - `Alerta` (toggle `notificationsEnabled`).
  4. **Seletor de 7 cores (`ReminderColorToken`)**: linha unica de 7 circulos de `28px` (alvo de toque `40px`), o selecionado exibe anel externo de `2px` separado por gap de `2px`.
  5. **Rodape do sheet**: botao primario `Salvar` (largura total ou alinhado a direita) + botao `Excluir` (somente no modo edicao, em vermelho discreto).
- **Erros de validacao (`ValidationFailure`)**: exibidos inline abaixo do campo correspondente em `status-error` (ex: titulo vazio destaca o campo e vibra sutilmente sem fechar o sheet).
- **Aviso de notificacao (`NotificationFailure`)**: se o lembrete for salvo sem permissao de alerta, exibe banner/snackbar informativo com acao direta "Ativar alertas" chamando `requestNotificationPermission()`.

#### 4. Guia Anual de Datas BR, Ajustes e Updates (`lib/ui/updates/` + Ajustes)
- **Guia Anual de Datas BR** (acessivel do cabecalho do Calendario): seletor de ano (`< 2026 >`, faixa `1900..2199`), filtro por categoria (`Feriados`, `Facultativos`, `Comemorativas`), lista com data, dia da semana, contagem regressiva ("em 28 dias" / "passou") e botao discreto "+ Lembrete" para criar lembrete naquela data.
- **Tela de Ajustes** (3a aba da barra inferior): secoes em cartoes agrupados (`surface`, raio `16px`, sem sombra) para:
  - **Aparencia**: seletor segmentado de 3 opcoes (`Sistema`, `Claro`, `Escuro`) persistido em `AppSettings.themeMode`.
  - **Calendario e Datas do Brasil**: inicio da semana (Domingo/Segunda), toggles para `showNationalHolidays`, `showOptionalPoints`, `showCommemorativeDates`.
  - **Notificacoes**: horario padrao de lembretes dia inteiro (`defaultAllDayNotifyTime`), opt-in `notifyOnBrazilHolidays`, status de permissao com botao de solicitar/reagendar (`rescheduleAllNotifications`).
  - **Backup Local (JSON)**: botoes `Exportar backup` e `Importar backup` (escolha explicita entre "Mesclar com existentes" ou "Substituir tudo", exibindo o resumo `ImportBackupReport` ao concluir).
  - **Atualizacoes**: toggle `Verificar ao abrir o app` ("Consultar atualizacoes automaticamente"), botao `Verificar atualizacoes agora` e cartao dedicado de `UpdateProgress`:
    - Quando `updateAvailable`: mostra versao, notas da release, botao `Baixar e instalar` (Android APK) ou `Abrir no SideStore` (iOS), e acao secundaria `Ignorar esta versao` (`skipReleaseTag`).
    - Quando `downloading`: barra de progresso linear fina (`4px`, cor primaria) com bytes/percentual em `tabularFigures` e aviso de validacao SHA-256.
    - Quando `failed`: mensagem amigavel de `UpdateFailure` com botao para tentar novamente ou abrir a pagina da Release no navegador.

---

## Elevation & Depth

O sistema utiliza **camadas tonais planas (Tonal Layering)** como metodo primario de separacao visual. Cartoes em repouso nunca tem sombra projetada.

### Shadow Vocabulary
Sombras existem apenas em **elementos que realmente flutuam acima do conteudo rolavel**:
- **FAB Shadow (Light)**: `BoxShadow(color: Color(0x2E0B6E8A), blurRadius: 16, offset: Offset(0, 6))`
- **FAB Shadow (Dark)**: `BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 6))`
- **Sheet Scrim**: `Color(0x520E1116)` no Light / `Color(0x80000000)` no Dark (sem `BackdropFilter` blur pesado que derrube 120Hz em dispositivos Android intermediarios).
- **Snackbar / Toast Floating Shadow**: `BoxShadow(color: Color(0x1F14181F), blurRadius: 12, offset: Offset(0, 4))`

### Motion & 120Hz Impeller Grammar
- **Duracoes curtas de operacao**: transicoes de estado (`140ms` a `220ms`), abertura de sheet (`240ms`), nenhuma animacao decorativa de entrada ao abrir telas.
- **Curvas**:
  - `Curves.easeOutCubic` (`180ms`): selecao de celula na grade, troca de chips e filtros.
  - `SpringSimulation(mass: 1, stiffness: 420, damping: 28)`: animacao de conclusao do checkbox circular e retorno elastico do FAB.
  - `Curves.easeOutQuart` (`240ms`): entrada do bottom sheet de criacao rapida.
- **Acessibilidade**: respeitar `MediaQuery.disableAnimationsOf(context)`, reduzindo deslocamentos para fade simples de `100ms` quando reducao de movimento estiver ativa.

### Named Rules
**The Flat-At-Rest Rule.** Cartoes de lembrete, grade mensal, blocos de feriado e grupos de ajustes nunca usam sombra. Profundidade em repouso e criada exclusivamente pelo contraste entre `bg` e `surface`.

**The No-Blur-Over-Scroll Rule.** Evitar `BackdropFilter` sobre listas rolaveis para manter 120Hz estaveis (frame budget de `8.3ms`) em todos os aparelhos Android e iOS.

---

## Shapes

A linguagem de forma e **suave e tatil**, sem cantos retos rigidos nem arredondamentos infantis excessivos:
- **Celulas do calendario**: retangulos arredondados de `12px` (`rounded.md`), criando ritmo de mosaico limpo quando o heatmap esta ativo.
- **Cartoes de ocorrencia e feriados**: raio consistente de `16px` (`rounded.lg`), sem borda no Light e no Dark (separados pelo degrau tonal).
- **Campos de entrada e botoes padrao**: `12px` (`rounded.md`).
- **Chips, pill "Hoje" e indicadores de ponto**: totalmente redondos (`rounded.full`).
- **Checkboxes de lembrete**: circulo de `20px` de diametro com traco de `2px` na cor do `ReminderColorToken` (preenche completamente com icone de check branco/escuro ao concluir).
- **Bottom Sheets**: cantos superiores de `24px` (`rounded.xl`), com alca central discreta (`36x4px`, cor `border`, margem superior `10px`).
- **FAB de criacao rapida**: circulo perfeito de `56x56px` (`rounded.full`).

---

## Components

### Buttons
- **Primary Button**: preenchimento `primary`, texto `on-primary`, altura `48px`, raio `12px`, sem sombra. Estado pressionado escurece/clareia para `primary-pressed` com escala suave `0.98` (`100ms`).
- **Secondary Button**: fundo `surface`, texto `ink`, altura `44px`, raio `12px`, sem borda.
- **Today Pill**: fundo `surface`, texto `primary`, altura `32px`, raio `full`, padding `6px 14px`. Aparece com transicao curta de opacidade e escala apenas quando o usuario nao esta no dia atual.
- **FAB Quick Add**: circulo `56px`, fundo `primary`, icone `+` de `24px` com traco `2.2px`. Fixado a `16px` da borda direita e `16px` acima da barra inferior. Recolhe suavemente (escala `0.85` + translateY ou fade discreto) durante rolagem rapida para baixo, reaparecendo ao parar ou rolar para cima.

### Calendar Day Cell (Componente Assinatura)
- Dimensao flexivel em 7 colunas com altura `44px`, raio `12px`, margem interna `2px`.
- **Estados**:
  - *Padrao*: fundo transparente, numero em `ink` (`14px` semibold `tnum`).
  - *Heatmap (1, 2, 3+ lembretes)*: fundo `primary` em `6% / 11% / 17%` (Light) ou `11% / 18% / 26%` (Dark).
  - *Feriado Nacional*: fundo `holiday-bg`, numero em `holiday`.
  - *Hoje (nao selecionado)*: anel interno fino de `1.5px` em `primary` e numero em `primary` (`700`).
  - *Selecionado*: fundo solido `primary`, numero em `on-primary` (`700`), pontos de marcacao convertidos para `on-primary` a `85%` de opacidade.
  - *Fora do mes*: numero em `faint` (`40%` opacidade), sem heatmap.
- **Marcadores inferiores**: linha centralizada com ate 3 circulos de `4px` (espacamento `3px`) mapeados de `CalendarDaySummary.reminderColors`.

### Occurrence Card (`TimelineOccurrence`)
- **Variante `userReminder`**: container `surface`, raio `16px`, padding `14px 16px`, sem borda.
  - Esquerda: checkbox circular de `20px` (area de toque expandida para `44px`) com borda de `2px` no `ReminderColorToken`.
  - Centro: titulo (`Body Medium`, max 2 linhas com elipse), linha de metadados (`Caption`, `muted`) mostrando horario (`14:30` ou `Dia inteiro`), icone de recorrencia (`13px`) se `isRecurring == true` e indicador discreto de nota caso exista `subtitle`.
  - Estado concluido (`isCompleted == true`): checkbox preenchido na cor do token, titulo riscado com opacidade `50%`, sem remover abruptamente o item da tela.
- **Variante `autoBrazilDate`**: container tintado conforme `AutoDateCategory` (`holiday-bg`, `optional-point-bg` ou `commemorative-bg`), raio `16px`, padding `14px 16px`.
  - Esquerda: titulo em `Body Medium` na cor da categoria + `subtitle`/`description` em `Caption` (`muted`).
  - Direita: pill compacto (`bg` sobre superficie tintada) com rotulo curto (`Feriado`, `Facultativo` ou `Comemorativa`).

### Chips & Filters
- Altura `34px`, raio `full`, padding horizontal `14px`.
- Inativo: fundo `surface`, texto `muted`.
- Ativo: fundo `primary`, texto `on-primary`.
- Chips do editor de lembrete exibem icone `15px` + valor atual (ex: icone de relogio + `14:30` ou `Dia inteiro`) e mudam para fundo `surface-elevated` com texto `ink` quando um valor customizado esta ativo.

### Inputs / Fields
- Sem borda em repouso: fundo `surface`, raio `12px`, altura minima `48px`, padding `12px 14px`.
- Estado focado: borda interna de `1.5px` em `primary`.
- Estado de erro (`ValidationFailure`): borda de `1.5px` em `status-error` + mensagem de erro em `Caption` (`status-error`) logo abaixo do campo.

### Navigation (Bottom Bar)
- Barra fixa ancorada no rodape (`64px` + `SafeArea.bottom`), fundo `bg` com divisor superior `1px` em `border`.
- **3 destinos fixos**:
  1. `Calendario` (icone de calendario)
  2. `Lembretes` (icone de lista com check)
  3. `Ajustes` (icone de engrenagem; exibe ponto de `6px` em `primary` quando `UpdateStatus.updateAvailable` ou `readyToInstall` estiver ativo)
- Estado ativo: icone e rotulo em `primary` (icone preenchido ou traco mais forte `2.0px`), sem caixa pesada atras. Estado inativo em `muted`.

### Update Banner (Discreto e Nao Intrusivo)
- Quando `checkForUpdate` detecta nova versao no lancamento, exibe um banner compacto no topo da tela (ou cartao no topo de Ajustes) em `surface` com ponto `primary`, titulo curto ("Nova versao vX.Y.Z disponivel") e acao `Ver`, dispensavel sem bloquear o uso do calendario.

---

## Do's and Don'ts

### Do:
- **Do** usar `ThemeExtension` em `lib/ui/theme/` para expor todos os tokens de cor, espacamento, raios e curvas, garantindo alternancia instantanea entre Light e Dark sem rebuilds quebrados.
- **Do** aplicar `FontFeature.tabularFigures()` em todos os numeros da grade mensal, horarios, contadores de dias e progresso de download.
- **Do** manter a ordem de `TimelineOccurrence` definida no Core (datas automaticas BR no topo do dia -> lembretes dia inteiro -> lembretes com horario).
- **Do** oferecer feedback haptico sutil (`HapticFeedback.selectionClick` ao trocar dia, `HapticFeedback.lightImpact` ao concluir lembrete) mantendo paridade de sensacao tatil em Android e iOS.
- **Do** tratar explicitamente cada `CoreFailure` na UI com acao de recuperacao (destacar campo em `ValidationFailure`, oferecer botao de ajustes em `NotificationFailure`, oferecer link manual em `UpdateFailure`).

### Don't:
- **Don't** usar sombras em cartoes em repouso, gradientes de fundo, efeitos de glow ou icones decorativos dentro de quadrados coloridos.
- **Don't** usar preto absoluto (`#000000`) como fundo do tema Dark; usar sempre `#111317`.
- **Don't** sobrepor o heatmap azul sobre um dia de Feriado Nacional; feriados nacionais sempre preservam o fundo `holiday-bg` e texto `holiday` quando nao selecionados.
- **Don't** colocar formularios longos de tela cheia como unico caminho para criar um lembrete; a criacao padrao acontece no bottom sheet rapido sobre o teclado.
- **Don't** importar `drift`, `http`, `flutter_local_notifications`, `open_filex` ou `url_launcher` em nenhum arquivo dentro de `lib/ui/`.
