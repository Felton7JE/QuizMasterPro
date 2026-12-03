# MeuQuiz+ Design System (`Neo-Brutalismo Editorial Tátil`)

Direção visual oficial para o app Flutter **MeuQuiz+**, projetada para eliminar o visual genérico de dashboard/IA (Tailwind Slate + Indigo) e entregar identidade tátil de jogo de cartas / game show com **Modo Noturno** e **Modo Claro**.

## 1. Tokens de Cor

### Acentos de Marca (Compartilhados)
- **Primary CTA (`accentPink`)**: `#FF3B7F` (texto `#FFFFFF`)
- **Primary Soft (`accentPinkSoft`)**: `#FF4D8D`
- **Gold / Recompensa (`accentGold`)**: `#FFBE0B` (texto `#141418`)
- **Success / Acerto (`accentMint`)**: `#4ADE80` (texto `#141418`)
- **Study Lime (`accentLime`)**: `#65D01E` (texto `#141418`)
- **Info / Salas (`accentSky`)**: `#38BDF8` (texto `#141418`)
- **Error / Erro (`accentCoral`)**: `#FB7185` (texto `#141418`)

### Modo Noturno (`NeoBrutalTheme.dark`)
- `background`: `#121217` (carvão aveludado neutro)
- `gridLine`: `#F4F1EA` @ `4.5%`
- `surface`: `#1E1E26`
- `surfaceAlt`: `#282833`
- `heroBg`: `#231E15`
- `ink`: `#F5F2EB`
- `mutedInk`: `#A4A1AE`
- `border`: `#DDD7CB`
- `shadow`: `#524F5E`
- `divider`: `#2E2E3A`
- `pillPink`: `#3B1B29`, `pillGold`: `#332915`, `pillBlue`: `#162B3A`, `pillGreen`: `#142C1F`

### Modo Claro (`NeoBrutalTheme.light`)
- `background`: `#FAF8F5` (creme editorial)
- `gridLine`: `#18181B` @ `4%`
- `surface`: `#FFFFFF`
- `surfaceAlt`: `#F4F4F5`
- `heroBg`: `#FFF8E1`
- `ink`: `#18181B`
- `mutedInk`: `#52525B`
- `border`: `#18181B`
- `shadow`: `#18181B`
- `divider`: `#E4E4E7`
- `pillPink`: `#FFE4EE`, `pillGold`: `#FFF3C4`, `pillBlue`: `#E0F2FE`, `pillGreen`: `#DCFCE7`

## 2. Regras de Geometria & Física Tátil
- **Sem sombras borradas em UI**: usar sombras sólidas deslocadas (`blurRadius: 0`), `Offset(3, 4)` para cards e `Offset(0, 4)` para botões.
- **Estado pressionado**: ao tocar em `NeoButton`, `NeoCard(onTap: ...)` ou `NeoAnswerOption`, o widget translada `(0, 3)` e a sombra reduz para `Offset(0, 1)` com `HapticFeedback`.
- **Contraste em acentos claros**: sempre usar `#141418` sobre `#FFBE0B`, `#4ADE80`, `#38BDF8`, `#FB7185` e `#FFFFFF` sobre `#FF3B7F`.
- **Números tabulares**: contadores de tempo, pontos e XP usam `FontFeature.tabularFigures()`.

## 3. Componentização (`lib/widgets/neo/`)
- `NeoScaffold` / `NeoAppBar` / `NeoGridBackground`
- `NeoCard` / `NeoStatRow`
- `NeoButton` / `NeoIconTile` / `NeoPill`
- `NeoSegmentedControl` / `NeoAnswerOption` / `NeoInputField`
- `AppSnackBar` (`lib/utils/snackbar_utils.dart`): cartões adesivo flutuantes sem títulos burocráticos, com shake de erro.
