---
name: School Tamers
description: 'Identidade visual de menus e HUD de um RPG de criação de monstros com combate tático d20: clareza de Pokémon e ousadia de Persona, sobre um caderno de aluno numa escola voadora à noite.'
status: final
created: 2026-11-29
updated: 2026-11-29
sources:
  - ../../gdds/gdd-school-tamers-2026-11-28/gdd.md
  - ../../narrative-design.md
  - ../../game-architecture.md
colors:
  night-900: '#141a2e'
  night-700: '#222b47'
  night-500: '#3a4466'
  paper: '#efe4c8'
  paper-shade: '#d9caa3'
  ink: '#2b2118'
  ink-soft: '#5a4a3a'
  text-light: '#f2ecdd'
  muted: '#9aa3bf'
  star-gold: '#f2c14e'
  star-gold-deep: '#c8952a'
  serpent-red: '#c8343e'
  health: '#5fbf5a'
  health-low: '#e0574f'
  vigor: '#e8a33d'
  energy: '#5b8def'
  reaction: '#7fe3ff'
  crit-success: '#ffe066'
  crit-fail: '#8b5cf6'
typography:
  body:
    fontFamily: 'Fonte pixel com Latin Extended (acentos PT/IT) [ASSUMPTION: escolher fonte com licença comercial]'
    fontSize: 11px
    lineHeight: 14px
  label:
    fontFamily: '{typography.body.fontFamily}'
    fontSize: 9px
    lineHeight: 12px
  title:
    fontFamily: 'Fonte pixel display (cortes diagonais, estilo Persona) [ASSUMPTION]'
    fontSize: 16px
    lineHeight: 20px
  numeric:
    fontFamily: 'Fonte pixel monoespaçada (dígitos de largura fixa) [ASSUMPTION]'
    fontSize: 11px
    lineHeight: 14px
  dice:
    fontFamily: '{typography.numeric.fontFamily}'
    fontSize: 24px
    lineHeight: 24px
rounded:
  none: 0px
  sm: 2px
  DEFAULT: 2px
spacing:
  '1': 2px
  '2': 4px
  '3': 8px
  '4': 12px
  '5': 16px
  safe-margin: 16px
components:
  notebook-page:
    background: '{colors.paper}'
    text: '{colors.ink}'
    edge: '{colors.paper-shade}'
  notebook-tab:
    background: '{colors.paper-shade}'
    active: '{colors.star-gold}'
    text: '{colors.ink}'
  panel-night:
    background: '{colors.night-700}'
    border: '{colors.night-500}'
    text: '{colors.text-light}'
    radius: '{rounded.sm}'
  button:
    background: '{colors.night-700}'
    focus: '{colors.star-gold}'
    text: '{colors.text-light}'
    minHeight: 20px
  creature-panel:
    background: '{colors.night-700}'
    hp: '{colors.health}'
    hpLow: '{colors.health-low}'
    vigor: '{colors.vigor}'
    energy: '{colors.energy}'
  student-panel:
    background: '{colors.night-700}'
    actionReady: '{colors.reaction}'
    actionSpent: '{colors.night-500}'
  reaction-prompt:
    background: '{colors.night-900}'
    glow: '{colors.reaction}'
    timer: '{colors.star-gold}'
  dice-popup:
    background: '{colors.night-900}'
    number: '{colors.text-light}'
    natural20: '{colors.crit-success}'
    natural1: '{colors.crit-fail}'
  calendar-strip:
    background: '{colors.night-900}'
    accent: '{colors.star-gold}'
    text: '{colors.text-light}'
  initiative-bar:
    background: '{colors.night-700}'
    current: '{colors.star-gold}'
  dialogue-box:
    background: '{colors.paper}'
    text: '{colors.ink}'
    nameplate: '{colors.star-gold}'
  villain-accent:
    color: '{colors.serpent-red}'
---

# DESIGN.md — School Tamers

## Brand & Style

O RPG de mesa dentro do caderno de um bolsista. Junta duas referências:
- **Pokémon:** clareza na HUD de combate, com painéis limpos e barras legíveis num relance.
- **Persona:** ousadia na apresentação, com cortes diagonais, transições com atitude e uma tela de
  calendário marcante.

A superfície "de dentro" do mundo é o **papel creme do Caderno do Aluno**, escrito a tinta. A superfície
"de fora" (HUD, combate, PvP) é o **azul-noite** da ilha depois do toque de recolher. O destaque é o
**dourado-estelar**, porque os professores têm nomes de estrelas e o observatório é o coração da escola.
O tom é íntimo e épico: a noite pesa, as estrelas guiam.

## Colors

| Papel | Token | Hex | Uso |
|---|---|---|---|
| Fundo noturno | `night-900` | `#141a2e` | Telas cheias, faixa do calendário, prompt de reação, popup do dado |
| Painel noturno | `night-700` | `#222b47` | Painéis de combate, botões, barra de iniciativa |
| Borda noturna | `night-500` | `#3a4466` | Bordas e divisórias; ação do aluno já gasta |
| Papel | `paper` | `#efe4c8` | Páginas do caderno, caixa de diálogo, livros e pergaminhos |
| Sombra do papel | `paper-shade` | `#d9caa3` | Abas do caderno, bordas de página |
| Tinta | `ink` | `#2b2118` | Texto sobre papel |
| Tinta suave | `ink-soft` | `#5a4a3a` | Anotações secundárias no caderno |
| Texto claro | `text-light` | `#f2ecdd` | Texto sobre a noite |
| Apagado | `muted` | `#9aa3bf` | Dicas, valores secundários |
| **Dourado-estelar** | `star-gold` | `#f2c14e` | **Assinatura**: foco, seleção, turno atual, período atual |
| Dourado profundo | `star-gold-deep` | `#c8952a` | Foco pressionado |
| **Vermelho-serpente** | `serpent-red` | `#c8343e` | **Só** para o vilão, Ofídia, o roubo de ovos e o confronto. Nunca para erro comum |
| Vida | `health` | `#5fbf5a` | Barra de Vida (verde) |
| Vida baixa | `health-low` | `#e0574f` | Vida abaixo de 25% |
| Vigor | `vigor` | `#e8a33d` | Barra de Vigor |
| Energia | `energy` | `#5b8def` | Barra de Energia (Mana, Ki, Usarias etc.) |
| Reação | `reaction` | `#7fe3ff` | Ação do aluno disponível; brilho da janela de reação |
| Crítico | `crit-success` | `#ffe066` | 20 natural |
| Falha crítica | `crit-fail` | `#8b5cf6` | 1 natural |

**Contraste:**
- `text-light` sobre `night-900` ≈ 15:1; `ink` sobre `paper` ≈ 12:1; `star-gold` sobre `night-900` ≈ 10:1
  [ASSUMPTION: valores a conferir com ferramenta].
- As barras nunca dependem só da cor: cada uma tem ícone, posição fixa e número.
- O `serpent-red` é raro de propósito, para que a sua chegada assuste.

## Typography

Fonte pixel nítida, com acentos de PT-BR e IT [ASSUMPTION: escolher fonte com licença comercial e Latin
Extended]. Os tamanhos são dados na resolução base de 640×360, com escala inteira.

| Papel | Tamanho | Uso |
|---|---|---|
| Título | 16px | Títulos de tela, abas, banners de Persona |
| Corpo | 11px | Diálogo, menus, descrições |
| Rótulo | 9px | Rótulos de barra, dicas |
| Numérico | 11px, mono | Vida, moedas, dano, rolagens no log |
| Dado | 24px, mono | O número do d20 no popup |

Todos os números usam a fonte monoespaçada, para não "tremer" quando o valor muda.

## Layout & Spacing

Grade de 4px na resolução base de 640×360, com escala inteira até a janela. Margem segura de 16px em
todas as bordas. Âncoras fixas, para criar memória muscular:
- **Overworld:** faixa do calendário no canto superior direito; moedas logo abaixo; prompt de interação
  perto do personagem.
- **Combate:** barra de iniciativa no alto, centralizada. Painel da criatura do jogador embaixo à
  esquerda, painel inimigo no alto à direita (padrão Pokémon), painel do aluno embaixo à direita. Popup do
  d20 no centro. Log de rolagens recolhível à esquerda.
- **Caderno:** página dupla centralizada, abas na lateral direita.

## Elevation & Depth

São três camadas, sem nenhum modal empilhado:
1. **Mundo:** o mapa isométrico com a luz Lit.
2. **HUD:** os painéis noturnos.
3. **Overlays:** o Caderno, o diálogo, o prompt de reação e o popup do dado.

O Caderno escurece o mundo a 60%. O prompt de reação **não** escurece a grade, porque o jogador precisa
ver o lance. A profundidade é feita por **sombra de 1px dura** (pixel), nunca por desfoque.

## Shapes

- **Pixel art reto:** cantos de 2px ou 0px.
- **Cortes diagonais** no estilo Persona só em banners e transições (início de combate, "Provação!",
  "Nova semana", vitória), nunca em painéis de leitura.
- **O caderno** tem bordas de página levemente irregulares e abas de tecido.

## Components

Referências visuais: [HUD de combate](mockups/key-combat-hud.html) · [Caderno do Aluno](mockups/key-notebook.html). Este documento vence os mockups em qualquer conflito.

- **Página do caderno:** fundo `paper`, texto `ink`, número da página no rodapé, aba ativa em
  `star-gold`.
- **Botão:** painel `night-700`, 20px de altura no mínimo. No foco, borda de 2px `star-gold` e um leve
  deslocamento de 1px.
- **Painel de criatura:** nome e nível no topo, sexo como ícone, barras de Vida, Vigor e Energia com
  rótulo e número. A Vida fica `health-low` abaixo de 25% e pisca devagar.
- **Painel do aluno:** retrato 16×16, Vida, Vigor e Energia da classe, e o **indicador de ação** (uma
  gema): `reaction` aceso quando disponível, `night-500` quando gasto. Abaixo, o botão **Intervir** com o
  ícone do controle.
- **Prompt de reação:** cartão `night-900` com brilho `reaction`. Mostra o nome da skill, o custo e o
  efeito, as opções lado a lado quando há mais de um gatilho, e um timer circular `star-gold` no PvP
  (15 s).
- **Popup do dado:** um d20 em pixel art que gira e assenta. O número aparece em `dice`. Ao lado, a conta
  "d20 + atributo + altura = total vs CE". 20 natural em `crit-success`, 1 natural em `crit-fail`.
- **Faixa do calendário:** data grande, dia da semana, ícone do período (sol nascente, sol, lua), cota
  semanal (●●○○) e um corte diagonal à esquerda.
- **Barra de iniciativa:** ícones das unidades em ordem; o turno atual em `star-gold`, 2px maior.
- **Caixa de diálogo:** papel na parte de baixo, plaqueta com o nome em `star-gold`, retrato à esquerda e
  respostas como linhas do caderno.
- **Itens:** cada um desenhado como objeto (pergaminho enrolado, frasco, sela, espada, varinha), nunca
  como ícone abstrato.

## Do's and Don'ts

- **Faça:** manter as âncoras da HUD sempre no mesmo lugar.
- **Faça:** usar a fonte mono para todo número.
- **Faça:** mostrar sempre a conta da rolagem junto com o número.
- **Faça:** desenhar os itens como objetos reais do mundo.
- **Não:** usar `serpent-red` em erro, aviso ou dano comum; ele é do vilão.
- **Não:** desfocar a sombra; a profundidade é sempre em pixel.
- **Não:** pôr cortes diagonais em texto longo.
- **Não:** empilhar modais; o Caderno substitui a vista.
- **Não:** depender só de cor; toda barra tem ícone e número.
