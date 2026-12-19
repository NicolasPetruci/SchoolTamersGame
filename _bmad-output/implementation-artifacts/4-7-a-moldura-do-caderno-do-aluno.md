---
baseline_commit: b2b4d05
---

# Story 4.7: A moldura do Caderno do Aluno

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want um caderno que seja o meu menu,
so that tudo fique a um botão.

## Acceptance Criteria

1. **Abrir (UX-DR4, UX-DR16).** No hub ou na região, no solo, Start/Tab abre o Caderno. Só abre com o mapa livre: sem combate, diálogo, transição, banner de semana, bolsa, estação, slots, aula ou escolha de criatura na tela, e sem viagem em andamento.
2. **As 8 abas, nesta ordem:** Calendário, Bolsa, Criaturas, Bestiário, Amizades, Missões, Biblioteca, Opções. LB/RB ou Q/E ciclam (dando a volta), e o direcional nas abas e o clique também trocam de aba.
3. **Lembrar.** O Caderno reabre na última aba usada, também depois de trocar de mapa (hub ↔ região). Cada aba guarda a posição do cursor, para as abas com conteúdo das próximas stories usarem. Nada disso vai para o save.
4. **Estado vazio.** Toda aba mostra o título da aba e "Nenhuma anotação ainda.", porque o conteúdo vem das próximas stories.
5. **Visual (DESIGN.md).** O mundo escurece 60%. A página dupla de papel fica centralizada e as abas, na lateral direita. A aba ativa é `star-gold`, com marca no texto (não só cor). A página tem número no rodapé, e uma linha de dica mostra os controles.
6. **Sem modal empilhado.** Com o Caderno aberto, a bolsa (Espaço), os lugares (E, clique) e as teclas de debug não abrem nada. A fila de avisos do hub espera o Caderno fechar.
7. **Fechar.** Start/Tab, B/Esc ou clique direito fecham o Caderno e devolvem o foco.
8. **Pausa.** Na região, com o Caderno aberto, param o avatar, os monstros e o timer de surgimento, e tudo volta ao fechar. Na escola o tempo já só passa por ação.
9. **Multiplayer.** O Caderno não abre.
10. **Base modal (retro do Epic 3, item 2).** Fica pronta uma base comum de tela modal com as regras de "tela por cima de outra" e do guia de foco. O Caderno herda dela. As telas que já existem não migram nesta story.
11. Testes gdUnit4 da base e do Caderno. Suíte inteira verde e fumaças com o hash `6dbc93124bba5bb80fe9ffd2192308f3`.

## Tasks / Subtasks

Cada tarefa começa pelo teste vermelho, com a falha no Debug Log.

- [x] **T1. Ações de input** (AC: 1, 2, 7)
  - [x] `project.godot`: `open_notebook` (Tab físico + botão Start do controle, `button_index` 6), `notebook_tab_prev` (Q + LB, 9), `notebook_tab_next` (E + RB, 10). Copiar o formato das ações que já existem (`interact`, `student_intervene`).
  - [x] E já é `interact` e Tab já é `ui_focus_next` do Godot: com o Caderno aberto ele lê as três no `_input` e consome. Fora dele, nada muda.

- [x] **T2. Base modal** (AC: 10)
  - [x] `scenes/common/modal_screen.gd` (`ModalScreen`, extends CanvasLayer, entra por `preload`). O que ela dá:
    - `open()` e `close()` com guarda de dupla chamada; `is_open()`; sinais `opened` e `closed`.
    - Fundo `Control` em tela cheia com `MOUSE_FILTER_STOP` e escurecimento configurável (`dim_alpha`).
    - Ao abrir: guarda o foco anterior, `gui_release_focus()` e entra no grupo `blocks_player_movement`. Ao fechar: sai do grupo e devolve o foco só se o controle ainda for válido, estiver na árvore, visível, fora da fila de liberação e com `focus_mode` diferente de NONE.
    - `ui_cancel` lido no `_input`, com `set_input_as_handled()`, chama o virtual `_on_cancel()`, que por padrão fecha. Clique direito no fundo faz o mesmo. A roda do mouse não fecha.
    - Helpers: `make_button(text)` (FOCUS_ALL, anel `star-gold` de 2 px, `mouse_entered` → foco) e `link_focus(ring)` (vizinhos e próximo/anterior em anel).
    - Virtual `_build_content()`, chamado uma vez.
  - [x] Testes próprios da base, numa subclasse mínima de teste: abrir e fechar, grupo, STOP, Esc por `push_input`, clique direito no `gui_input`, devolução do foco, anel.

- [x] **T3. Caderno** (AC: 2, 3, 4, 5, 7)
  - [x] `scenes/notebook/notebook_ui.gd` (`NotebookUi`, extends a base, camada 12, `dim_alpha` 0,6).
  - [x] Visual:
    - Página dupla `paper` (#efe4c8) com borda `paper-shade` (#d9caa3), texto `ink` (#2b2118) e secundário `ink-soft` (#5a4a3a), sombra dura de 1 px.
    - Abas na lateral direita: fundo `paper-shade`; a ativa `star-gold` (#f2c14e), mais larga e com "▸ " no texto.
    - Página esquerda: título da aba. Página direita: estado vazio. Rodapé: número da página.
    - Dica embaixo, em `text-light` sobre o escuro: "Q/E: abas · Esc: fechar".
    - Tamanho calculado pela viewport a cada abertura, nunca fixo (`stretch` é `canvas_items`/`expand`).
  - [x] As abas são botões (`make_button`) em anel vertical. Focar uma aba mostra a aba; Q/E e LB/RB trocam e dão a volta. Clique numa aba também troca.
  - [x] Memória sem save: `GameState.notebook_tab: int` e `GameState.notebook_cursors: Dictionary` (aba → índice), campos de execução como `pending_week_banner`. API: `current_tab()`, `select_tab(i)`, `remember_cursor(tab, index)`, `cursor_of(tab)`.
  - [x] `open_notebook` lido no `_input` fecha o Caderno.
  - [x] Textos: `NOTEBOOK.TAB_0` a `NOTEBOOK.TAB_7` ("Calendário", "Bolsa", "Criaturas", "Bestiário", "Amizades", "Missões", "Biblioteca", "Opções"), `NOTEBOOK.EMPTY` "Nenhuma anotação ainda.", `NOTEBOOK.PAGE` "{n}" e `NOTEBOOK.HINT`. Todos no fim do `ui.csv`.

- [x] **T4. Ligar no hub e na região** (AC: 1, 6, 8, 9)
  - [x] `scenes/school/school_hub.gd`: instancia o Caderno no `_ready` e trata `open_notebook` no `_unhandled_input`. Guarda de abrir: a mesma do `_can_toggle_bag` e, além dela, a bolsa fechada. A bolsa não abre com o Caderno aberto; ela já não abre com o grupo `blocks_player_movement`, mas confirmar com teste. `_overlay_blocked` já espera o grupo.
  - [x] `scenes/main/main.gd`: o mesmo, só no solo (`_is_multiplayer_active()` falso) e fora de combate. Ao abrir, para o avatar, os monstros (`set_physics_process(false)`) e o `wild_spawn_timer`, sem mexer na luz nem na faixa. Ao fechar, restaura. Se um combate começar por outro caminho, o Caderno fecha antes.
  - [x] Os dois mapas usam um helper comum em `OverworldUi` para a guarda (`notebook_allowed(tree)` ou parecido), para não duplicar.

- [x] **T5. Testes** (AC: 11)
  - [x] `tests/scenes/test_notebook_ui.gd`: 8 abas na ordem; Q/E e LB/RB por `push_input`, dando a volta; foco inicial na aba lembrada; estado vazio em todas; aba ativa com "▸"; Tab, Esc e clique direito fecham; devolução do foco; tamanho dentro da viewport em 1152×648 e 640×360.
  - [x] No hub e na região, com a cena na árvore: Tab abre; não abre com diálogo, banner, bolsa, estação ou escolha de criatura; Espaço e E não fazem nada com ele aberto; a aba lembrada sobrevive à troca de mapa; na região, monstros e timer param e voltam; no multiplayer não abre; a fila de avisos do hub espera.

- [x] **T6. Fechamento** (AC: 11)
  - [x] Suíte inteira verde, 0 órfãos; fumaças com o mesmo hash; `school_hub.tscn` e `main.tscn` com `--quit-after 300` sem `SCRIPT ERROR`.
  - [x] Olhar o Caderno numa janela de verdade, em dois tamanhos.
  - [x] LF, `.uid` versionados, nenhum Tab no meio de linha. File List, Completion Notes e uma nota no `project-context.md`: a base modal existe e telas novas herdam dela.

## Dev Notes

### Decisões do Project Lead (2026-12-18)

- Só a moldura: as 8 abas com estado vazio. A Bolsa por Espaço continua como está até a 4.8.
- Base modal nova, usada só pelo Caderno. As telas existentes migram quando forem mexidas.
- Na região, o Caderno aberto para avatar, monstros e timer.
- Só no solo.

### Suposições

- Abrir o Caderno com a bolsa aberta não faz nada (não troca uma pela outra).
- O clique fora da página não fecha; fecha o clique direito (o "Voltar" do mouse na tabela de controles).
- O cursor por aba fica guardado já agora, mesmo sem conteúdo, para a 4.8 só usar.
- A primeira dica "Start abre o Caderno" do fluxo da Lia fica para a 4.11 (voz do caderno).

### Estado atual do código

- **Bolsa:** `scenes/bag_ui/bag_ui.gd` é a bolsa (camada 10), que abre com `toggle_bag` (Espaço) em `school_hub.gd._unhandled_input` e `main.gd._unhandled_input`. A guarda é `OverworldUi.bag_toggle_allowed`: sem diálogo, sem transição e sem `blocks_player_movement`. A bolsa não entra no grupo.
- **Hub:** `_overlay_blocked` já conta `blocks_player_movement`, então os avisos, beats e eventos esperam o Caderno. `_can_open_place` não confere o grupo, mas os lugares abrem por clique (o fundo STOP segura) e por `interact` no `_unhandled_input` das estações (o Caderno consome o E no `_input`). Confirmar com teste.
- **Região:** `main.gd` congela o mundo ao entrar em combate (`player.set_physics_process(false)`, monstros, `wild_spawn_timer.paused`). O Caderno faz o mesmo, sem tochas, faixa nem diálogos. `_is_multiplayer_active()` separa o solo.
- **Telas modelo:** `scenes/school/creature_choice_ui.gd` (4.6) e `scenes/lessons/quiz_ui.gd` (4.5) já seguem as regras: fundo STOP, teclas no `_input`, anel de foco e altura remedida. A base sai delas.
- **Camadas:** a tabela do `project-context.md` reserva 12 para o Caderno, a mesma camada das telas do mapa (incubadora, estábulo e escolha da criatura). Elas não abrem juntas.
- **Input:** existem só `toggle_bag` (Espaço), `interact` (E, botão 2), `student_intervene` (R, botão 3) e as teclas de debug. Tab é `ui_focus_next` no mapa padrão do Godot.

### Arquitetura e padrões

- UI construída em código, `.tscn` só com o nó raiz se precisar. Classes novas entram por `preload`, não por `class_name` global, nas cenas.
- `scenes/` não guarda estado de jogo. A memória do Caderno é estado de execução em `GameState`, como `travel_arrival`.
- Ver a tabela de camadas e os guias "Foco e entrada em tela/menu novo" e "Tela por cima de outra" no `project-context.md`.

### Desvios previstos

- Conteúdo das abas: Calendário e Bolsa na 4.8, a carta dos pais na Biblioteca na 4.10, Amizades e Missões nos épicos seguintes, e Opções na story de opções.
- A aba Bolsa não substitui a bolsa por Espaço nesta story.

### Teste manual (lista do fim do Epic 4)

1. Tab e Start abrem e fecham, no hub e na região.
2. Q/E, LB/RB, o direcional e o mouse nas abas.
3. Na região, com um monstro perto: ele para com o Caderno aberto.
4. A aba lembrada depois de ir e voltar da região.

### Project Context Rules

- GDScript tipado, Tab só na indentação, UTF-8, LF; `##` em pt-BR com o porquê; handlers `_on_<emissor>_<evento>`.
- Textos por `tr()` com as chaves no fim do `ui.csv` e reimport. Testes com literais pt-BR e locale fixado e restaurado.
- Todo controle novo é ação no Input Map, com teclado e controle.
- Implementação por `dev-simples` e depois `dev-medio`; o Opus planeja e revisa.
- Branch `feat/4-7-moldura-caderno`, criada do `main` depois do merge da 4.6. Commit e PR só a pedido.
- Comandos: os mesmos da [4.4](4-4-agendador-de-beats-da-historia.md).

### Previous Story Intelligence (4.6)

- Diálogos abertos por `call_deferred` sem guarda empilharam sobre outros. Tudo que abre por cima passa pela fila do hub ou confere `_overlay_blocked`.
- O teste verde não viu o painel do quiz esticado: olhar toda tela nova numa janela de verdade.
- `push_input` de teclado funciona nos testes; o clique de mouse real não (o headless não faz picking).
- O agente que para no meio por limite de uso perde o registro do vermelho: guardar a falha num arquivo do scratchpad logo que aparecer.

### References

- [Source: epics.md#Story 4.7]; UX-DR4, UX-DR16
- [Source: EXPERIENCE.md#Information Architecture, #Component Patterns (Aba do caderno), #Interaction Primitives]
- [Source: DESIGN.md#Layout & Spacing, #Elevation & Depth, #Components (Página do caderno), components.notebook-page/notebook-tab]
- Mockup: `ux-designs/ux-school-tamers-2026-11-29/mockups/key-notebook.html` (os documentos vencem o mockup)
- [Source: epic-3-retro-2026-12-06.md, item 2 (base modal)]

## Review

### Review Findings

Code review (2026-12-18), três camadas (sem contexto, casos de borda, spec). 12 correções aplicadas, 2 decisões do Project Lead e 3 itens adiados.

- [x] [Review][Patch] Tab física não abria com um controle focado (a GUI a come como `ui_focus_next`): os mapas abrem no `_input`.
- [x] [Review][Patch] `interact` e `student_intervene` (X/Y do controle) passavam para o mapa: o Caderno os consome.
- [x] [Review][Patch] Clique direito numa aba não fechava: `make_button` encaminha o clique direito a `_on_cancel()`.
- [x] [Review][Patch] Passar o mouse trocava de aba e apagava a lembrada: nas abas o mouse troca só com o clique (`hover_focus` falso).
- [x] [Review][Patch] Redimensionar com o Caderno aberto deixava o layout velho: relayout no `size_changed`.
- [x] [Review][Patch] Janela pequena (altura abaixo de uns 300 px) jogava as abas para fora: limites mínimos e coluna pela largura real da aba ativa (testado até 400×240).
- [x] [Review][Patch] A aba lembrada passava de um jogo para outro: `register_player` zera quando o jogador muda.
- [x] [Review][Patch] Dica só de teclado: "Q/E ou LB/RB: abas · Esc ou B: fechar".
- [x] [Review][Patch] Sombra com desfoque: `ColorRect` sólido deslocado 1 px (DESIGN.md vence o mockup).
- [x] [Review][Patch] Caderno abria antes de um aviso na fila do hub: `_can_open_notebook` recusa com fila pendente.
- [x] [Review][Patch] Três testes não provavam o que diziam (Esc fechado, eco, `interact` nos lugares): reescritos.
- [x] [Review][Patch] Tipos pelo nome global da classe: os mapas e os testes tipam pela constante do `preload`.
- [x] [Review][Decision] Anel de foco das abas fica `ink`, porque o dourado some na aba ativa (PL: manter).
- [x] [Review][Decision] Rodapé com dois números, um por página (PL: manter).
- [x] [Review][Defer] O congelamento só para o `_physics_process`, e as animações continuam (mesmo padrão do combate).
- [x] [Review][Defer] Shift+Tab e Ctrl+E também acionam as ações (sem modificador exato).
- [x] [Review][Defer] `smoke_bump` às vezes passa dos 6000 quadros com dados sem semente (anterior à 4.7).

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (planejamento e revisão); dev-medio (sonnet) em T1 a T5.

### Debug Log References

- T2: vermelho `Could not resolve super class path "res://scenes/common/modal_screen.gd"` (scratchpad/red_t2.txt).
- T3: vermelho `Preload file "res://scenes/notebook/notebook_ui.gd" does not exist` (scratchpad/red_t3.txt).
- T4: vermelho `Static function "notebook_allowed()" not found in base "OverworldUi"` (scratchpad/red_t4.txt).
- Suíte final depois da revisão: 1526 casos, 0 falhas, 0 órfãos; fumaças OK. Antes da revisão: 1511 casos, 0 falhas, 0 órfãos (eram 1434). `school_hub.tscn` e `main.tscn` com `--quit-after 300` sem erro.
- Fumaças: uma rodada falhou no `smoke_bump` ("não chegou em 'encontro terminou'"): o encontro com dados sem semente passou dos 6000 quadros da fumaça. Três rodadas seguidas passaram com o hash. O Caderno fechado não muda nada no combate.
- Janela de verdade em 1152×648 e 640×360: página dupla, 8 abas na lateral direita sem sair da tela, aba ativa dourada com "▸" (o glifo existe na fonte), dica embaixo. Capturas em scratchpad/n_*.png.

### Completion Notes List

- `ModalScreen` (base nova): open/close com guarda, fundo STOP que escurece (`dim_alpha`), grupo `blocks_player_movement`, foco guardado e devolvido, `ui_cancel` e clique direito em `_on_cancel()`, ganchos `_build_content`, `_on_opened`, `_on_closed`, `_first_focus`, `_handle_input`, helpers `make_button` e `link_focus`. Nota no `project-context.md`.
- `NotebookUi` (camada 12): 8 abas em anel vertical, Q/E e LB/RB dando a volta, Tab/Start e Esc fecham. Memória de execução em `GameState.notebook_tab` e `notebook_cursors`. Estado vazio em todas as abas.
- Hub e região: Tab abre com o mapa livre (guarda comum `OverworldUi.notebook_allowed` mais as condições de cada mapa). Na região o mundo congela e volta. Um combate que começa com o Caderno aberto o fecha antes. No multiplayer o Caderno nem é criado.
- Reforços: `_can_open_place` (hub) e `_can_open_return_point` (região) recusam com o Caderno aberto.
- Desvio: o rodapé tem um número por página (dois números).
- Desvio: o anel de foco das abas é `ink`, porque o dourado sumiria na aba ativa.
- Limite dos testes: o espião de vazamento com `push_input` não chega ao `_unhandled_input`. Os testes dos mapas usam `push_unhandled_input`.

### File List

- project.godot
- common/game_state.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- scenes/common/modal_screen.gd (novo, com .uid)
- scenes/common/overworld_ui.gd
- scenes/notebook/notebook_ui.gd (novo, com .uid)
- scenes/main/main.gd
- scenes/school/school_hub.gd
- tests/scenes/test_modal_screen.gd (novo, com .uid)
- tests/scenes/test_notebook_ui.gd (novo, com .uid)
- tests/scenes/test_notebook_maps.gd (novo, com .uid)
- _bmad-output/project-context.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-18: Story criada. Status → ready-for-dev.
- 2026-12-18: T1 a T6 concluídas. Status → review.
- 2026-12-18: Code review com 12 correções aplicadas. Status → done.
