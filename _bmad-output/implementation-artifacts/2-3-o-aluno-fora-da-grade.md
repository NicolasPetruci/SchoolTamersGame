---
baseline_commit: 267603382e0cb7b2c51fbdd8e3baf3a2eccfa613
---

# Story 2.3: O aluno fora da grade

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want ver o aluno no combate sem que ele seja alvo,
so that ele aja como suporte.

## Acceptance Criteria

1. **Fora da grade (FR16).** No combate solo, o aluno do jogador (`GameState.player.student`) entra na luta **sem virar `CombatUnit`**: não ocupa célula, não entra em `state.units` nem em `turn_order`, nunca aparece em `unit_at`, `area_targets`, mira do jogador ou escolha de alvo da IA, e **nunca cai** (nenhum caminho de dano chega nele; a Vida dele não muda na luta). O resultado da luta (`battle_outcome`) continua olhando só as criaturas: todas caídas = derrota, mesmo com o aluno de pé.
2. **Ação da rodada no estado.** `CombatState` guarda o aluno da luta (`student: StudentData`, null quando não há) e a ação dele em `student_action_available: Dictionary` (lado → bool, como pede a arquitetura P1), preenchida só para o lado que tem aluno.
3. **A gema acende a cada rodada.** O controlador emite `CombatEvents.round_started({round})` no começo de **toda** rodada, inclusive a 1ª, e antes disso renova `student_action_available` para `true` do lado com aluno. A rodada 1 não ganha linha nova no log (o hash das fumaças não muda).
4. **Painel do aluno (UX-DR7).** No canto inferior direito, acima da barra de ação, um painel `night-700` mostra: retrato (placeholder 16×16 na cor da aparência escolhida, escalado), nome, barras de **Vida**, **Vigor** e **Energia** da classe (rótulo pelo `energy_resource_key`, número `atual/máx` e a cor do DESIGN.md), a **gema de ação** (`reaction` `#7fe3ff` acesa / `night-500` `#3a4466` apagada, com texto ou tooltip que não dependa só da cor) e o botão **Intervir** com o rótulo da tecla ("Intervir (R / Y)"; os glifos por dispositivo vêm na Story 9.8). O botão fica habilitado só com a ação disponível; apertar (botão ou ação `student_intervene`) só emite `intervene_requested` — o menu é da Story 2.4.
5. **Sem aluno, sem painel.** Sem aluno (save antigo, fumaças, combate de debug sem aluno) e em host/cliente coop, a luta roda como hoje e o painel não aparece (o aluno em rede é do Epic 8). Nada quebra com `student == null`.
6. **Recursos de save antigo.** Aluno carregado com `vida.max_value == 0` (save da 2.1) recebe os recursos da classe ao carregar (`StudentProgression.apply_class_resources`), para o painel não mostrar 0/0 (item adiado da 2.2).
7. **Textos e input.** Textos novos por `tr()` no `ui.csv` (PT-BR). Ação `student_intervene` no Input Map com teclado **R** e controle **Y** (joypad button 3).
8. **Testes.** gdUnit4: aluno fora de `units`/`turn_order`/`area_targets`/`unit_at`; IA nunca o escolhe; derrota com todas as criaturas caídas mesmo com aluno; Vida do aluno igual antes e depois de uma luta inteira com dano; `round_started` na rodada 1 e nas seguintes; ação renovada a cada rodada (falsa → nova rodada → verdadeira); sem aluno, `student_action_available` vazio e nada quebra; painel: valores das barras, gema acesa/apagada, Intervir habilitado/desabilitado, sinal `intervene_requested`; carga com recursos 0 recebe os da classe. Fumaças com o mesmo hash.

## Tasks / Subtasks

- [x] **T1. Estado e eventos** (AC: 1, 2, 3)
  - [x] `CombatState`: `var student: StudentData = null` e `var student_action_available: Dictionary = {}`; helper `has_student() -> bool` e `student_action_ready(side) -> bool`. Comentário `##` explicando que o aluno **não** é `CombatUnit` de propósito (FR16).
  - [x] `CombatEvents`: `signal round_started(ctx: Dictionary)` com `{round}` (comentário no padrão dos outros sinais).
  - [x] `CombatController`: `_renew_student_action()` (põe `true` no lado do aluno, se houver); `start_new_round()` chama e emite `round_started` **depois** do log atual; novo `begin_first_round()` (sem log) que renova e emite para a rodada 1. Não mudar a ordem nem o texto dos logs existentes.
- [x] **T2. Ligação na cena** (AC: 1, 3, 5)
  - [x] `combat.gd`: `var student: StudentData` setado por quem monta a luta **antes** de `start_combat` (mesmo padrão de `network_mode`/`forced_seed`). Em `start_combat`, só no modo `local`: `state.student = student`; fora do local fica null.
  - [x] Depois de `round_number = 1` e antes de `controller.start_next_turn()`, chamar `controller.begin_first_round()`.
  - [x] `main.gd`: no encontro solo (`_on_wild_monster_bumped`, ramo solo) e no combate de debug (`_start_debug_combat`), passar `GameState.player.student` quando existir (tratando `GameState.player == null`). Coop não passa.
- [x] **T3. Painel do aluno** (AC: 4, 5, 7)
  - [x] `scenes/combat/student_panel.gd` (`class_name StudentPanel extends PanelContainer`, UI por código em `_build_ui()`, carregado por `preload` no `combat.gd`): `bind(student)`, `refresh(action_available: bool)`, sinal `intervene_requested`. API de teste: `is_action_lit()`, `bar_values(&"vida"|&"vigor"|&"energia") -> Vector2i` (atual, máx), `intervene_button()`.
  - [x] Retrato: `ColorRect` 16×16 escalado (×3) com a cor de `APPEARANCE_COLORS[student.appearance_index]`. Mover `APPEARANCE_COLORS` de `character_creation.gd` para um lugar que os dois usem (ex.: `const` em `scenes/common/student_look.gd`, carregado por `preload`), sem mudar as cores.
  - [x] Barras: `ProgressBar` + `Label` numérico por recurso, cores `health #5fbf5a`, `vigor #e8a33d`, `energy #5b8def`; rótulos `tr("RESOURCE.VIDA")`, `tr("RESOURCE.VIGOR")`, `tr(student.energy_resource_key)`.
  - [x] Gema: `Panel` pequeno com `StyleBoxFlat` (`#7fe3ff` / `#3a4466`) e `tooltip_text` + rótulo curto `COMBAT.STUDENT_ACTION_READY` / `COMBAT.STUDENT_ACTION_SPENT`.
  - [x] Botão Intervir: texto `tr("COMBAT.INTERVENE")`, `disabled = not action_available`, foco com `star-gold`. `combat.gd` também escuta a ação `student_intervene` em `_unhandled_input` (só no solo, com painel) e repassa para o mesmo sinal. Nada conectado ao sinal na 2.3 (a 2.4 conecta).
  - [x] Posição: âncora inferior direita, acima de `ACTION_BAR_HEIGHT`, com margem; não cobrir o log (alto à direita) nem o `inspect_label` (inferior esquerdo). Usar o tamanho do viewport, nunca pixel fixo de tela.
  - [x] `combat.gd`: criar o painel em `_build_ui()` só se `state.student != null`; atualizar em `round_started` e em `_refresh_grid_ui()` (barato: só lê 3 `Stat` e um bool).
- [x] **T4. Save antigo** (AC: 6): ao carregar em `player.gd` (ramo `pending_load_data`), se `data.student != null and data.student.vida.max_value == 0`, aplicar `StudentProgression.apply_class_resources(student, ContentDB.student_class(student.student_class_id))` (classe nula = só `Log.warn`). Remover o item de `deferred-work.md`.
- [x] **T5. Textos e input** (AC: 7): `ui.csv`: `COMBAT.INTERVENE` ("Intervir (R / Y)"), `COMBAT.STUDENT_ACTION_READY` ("Ação pronta"), `COMBAT.STUDENT_ACTION_SPENT` ("Ação gasta"), `COMBAT.STUDENT_PANEL` se precisar de título; reimportar a tradução. `project.godot`: ação `student_intervene` (R + joypad button 3) pelo editor ou por texto no mesmo formato das existentes.
- [x] **T6. Testes** (AC: 8)
  - [x] `tests/systems/combat/test_combat_student.gd` (estado/controlador sem cena, no padrão do `test_combat_controller.gd`): aluno fora de `units`/`turn_order`/`unit_at`/`area_targets`; `CombatAI` com aluno no estado só devolve alvos `CombatUnit` inimigos; `battle_outcome() == &"defeat"` com criaturas caídas e aluno com Vida cheia; luta inteira com seed (passando e atacando até acabar) e Vida/Vigor/Energia do aluno iguais no fim; `round_started` emitido na rodada 1 (`begin_first_round`) e em cada `start_new_round` com `round` certo; `student_action_available[TEAM_PLAYER]` falso → nova rodada → verdadeiro; sem aluno, dicionário vazio e sem erro.
  - [x] `tests/scenes/combat/test_student_panel.gd`: `bind` com aluno de `StudentFactory` mostra valores da classe; `refresh(true/false)` muda gema e botão; clicar o botão emite `intervene_requested`; botão desabilitado não emite.
  - [x] Teste da carga de save antigo (aluno com `Stat` 0 recebe os da classe) em `test_student_factory.gd` ou arquivo novo, chamando a mesma função que o `player.gd` usa (extrair para `StudentProgression.ensure_resources(student)` se ficar mais testável).
  - [x] Cada teste novo falharia sem o código. Suíte toda verde.
- [x] **T7. Regressão** (AC: 3, 5): `tools/smoke/run_smokes.ps1` com o hash `6dbc93124bba5bb80fe9ffd2192308f3` **sem mudança** (as fumaças rodam sem aluno). `--headless --editor --quit` depois de `class_name` novo e do CSV. Pedir ao usuário: Novo Jogo → esbarrar num monstro → ver o painel (retrato, barras com os valores da classe, gema acesa, Intervir habilitado sem efeito) → derrota com o aluno intacto; carregar um save antigo e ver os recursos certos; tecla C e coop sem painel e sem erro.

### Review Findings

- [x] [Review][Patch] Intervir (botão, R/Y) disponível com a troca obrigatória aberta e depois do fim da luta; a 2.4 herdaria isso. Turno inimigo continua valendo (GDD: "a qualquer momento") [scenes/combat/combat.gd:_unhandled_input, _refresh_student_panel]
- [x] [Review][Patch] Painel (`PanelContainer`, mouse STOP) bloqueia clique, mira, zoom e arrasto nas células embaixo dele; soltar um arrasto sobre ele pode mover para célula escondida [scenes/combat/student_panel.gd:_build_ui]
- [x] [Review][Patch] Botão Intervir fica com o foco depois do clique: Espaço (`ui_accept`) aciona de novo e não chega ao `toggle_bag`; `release_focus` sem destino deixa o controle sem foco [scenes/combat/student_panel.gd:_build_ui, refresh]
- [x] [Review][Patch] Testes do painel comparam `tr(chave)` com `tr(chave)`: passam mesmo sem a tradução [tests/scenes/combat/test_student_panel.gd]
- [x] [Review][Patch] Testes de "fora da grade" passariam sem o código novo (só compilam por causa de `state.student`); faltam: teste de cena (painel com aluno no solo, sem painel sem aluno e no host, gema acesa na rodada 1, nenhuma unidade extra), `unit_at` em célula vazia, sem chave do lado inimigo, decisão completa da IA (`next_command`), botão desabilitado pelo próprio botão [tests/systems/combat/test_combat_student.gd, tests/scenes/combat/test_student_panel.gd]
- [x] [Review][Patch] `ensure_resources` só olha `vida`: aluno com Vigor ou Energia 0/0 continua zerado; sem guarda para `Stat` nulo [systems/progression/student_progression.gd:ensure_resources]
- [x] [Review][Patch] Classe desconhecida no save dá `Log.error` do `ContentDB` e depois o `Log.warn`: erro no console num caminho que só deveria avisar [systems/progression/student_progression.gd:ensure_resources]
- [x] [Review][Patch] `APPEARANCE_COLORS` não está amarrado a `StudentData.APPEARANCE_COUNT`: um preset novo cai na cor 0 em silêncio [scenes/common/student_look.gd]
- [x] [Review][Defer] Botão Intervir e textos do painel fora do DESIGN.md (estilos normal/hover/pressed `night-700`, deslocamento de 1px no foco, fonte 9px/11px mono) — o resto da HUD de combate também não segue; HUD final é a Story 9.5 [scenes/combat/student_panel.gd] — deferred

## Dev Notes

### Escopo

- Aluno presente na luta como suporte visível, fora da grade; ação da rodada no estado e renovada a cada rodada; painel do aluno.
- **Fora:** menu e execução do Intervir, gastar a ação, acerto do aluno (Story 2.4); janela de reação, `ReactionSystem`, escurecer a HUD (2.5); repertório 10/4 (2.6); glifos por dispositivo (9.8); HUD final em pixel art (9.5); aluno em rede (Epic 8); recuperação de recursos (Epic 4/itens 2.4).

### Pontos em aberto (sem decisão; seguir a proposta e registrar)

- **Coop sem painel.** A regra do projeto manda desabilitar fora do solo o que não está sincronizado em vez de dessincronizar. O AC diz "um combate"; a proposta é solo agora e rede no Epic 8.
- **Intervir sem efeito na 2.3.** O botão existe e segue a gema, mas só emite o sinal. Alternativa: desabilitado sempre até a 2.4. A proposta segue o AC (mostrar o botão) e deixa claro no teste manual.
- **Retrato placeholder.** Não há arte do aluno; a cor da aparência (os 4 presets da 2.1) faz o papel até o Epic 9.

### Estado atual (lido no código)

- `systems/combat/combat_state.gd`: `units`, `turn_order`, `turn_index`, `round_number`, `current_unit`, `player_bench`, `creatures_out`, `network_mode`; `unit_at`, `area_targets`, `battle_outcome` (olha só `units` + banco), `player_unit`. O aluno não existe aqui.
- `systems/combat/combat_events.gd`: `turn_started`, `attack_missed`, `hit_landed`, `technique_used`, `unit_fell`, `message_logged`, `state_changed`, `command_resolved`, `item_consumed`, `roll_made`. Não há `round_started`.
- `systems/combat/combat_controller.gd`: `start_next_turn()` (laço; `wrapped` → `start_new_round()`), `start_new_round()` (soma `round_number`, renova esquivas, loga "--- Rodada N ---"). A rodada 1 **não** passa por `start_new_round`: o `combat.gd` faz `round_number = 1` e `turn_index = -1` antes de `controller.start_next_turn()`. Por isso o `begin_first_round()` sem log.
- `scenes/combat/combat.gd` (overlay CanvasLayer 20, UI por código): `start_combat(player_creatures, enemy_creatures)` monta tudo; `_build_ui()` cria fundo, Lit, grade, `turn_label`/`hp_bar` (topo esquerdo), `inspect_label` (inferior esquerdo), `log_label` (topo direito), barra de ação (`ACTION_BAR_HEIGHT = 64`, rodapé). `_connect_controller()` liga eventos uma vez por luta. `_refresh_grid_ui()` é chamado por evento (`state_changed`) e no host transmite o estado: não chamar a mais por causa do painel. Textos antigos sem acento e sem `tr()` ([ATUAL]); texto novo vai por `tr()`.
- `scenes/main/main.gd`: solo em `_on_wild_monster_bumped` (time = `GameState.player.inventory.tamed_creatures`), debug em `_start_debug_combat` (tecla C), coop host em `_on_wild_monster_bumped` e cliente em `rpc_start_coop_combat`. Quem monta seta campos antes de `start_combat`.
- `resources/student/student_data.gd`: `student_name`, `appearance_index`, `race_id`, `student_class_id`, `attributes`, `known_skills`, `level`, `vida`/`vigor`/`energia: Stat`, `energy_resource_key` (`RESOURCE.MANA`/`RESOURCE.KI`), `pending_attribute_points`.
- `scenes/player/player.gd`: no `_ready`, carrega `pending_load_data.player_data` ou usa `GameState.pending_student`; registra `GameState.player`. `PlayerData.student` pode ser null (save antigo, coop, fumaças) — item adiado da 2.1.
- `scenes/character_creation/character_creation.gd`: `APPEARANCE_COLORS` (4 cores) — sem `class_name`.
- `project.godot` [input]: só `toggle_bag` (Espaço) e `debug_combat` (C). R está livre.

### Regra de ouro

- O combate não muda para quem não tem aluno: fumaças com hash `6dbc93124bba5bb80fe9ffd2192308f3`. Nenhuma linha de log nova.
- O aluno **não** é `CombatUnit` e não entra em nenhum caminho de dano (`deal_damage`, `CombatRules`). Não "ajeitar" isso criando uma unidade invisível.
- Estado efêmero no `CombatState`, nunca no `StudentData` (a ação da rodada não vai ao save).
- A view só lê o estado; o painel não decide nada.

### Arquivos

- **NEW:** `scenes/combat/student_panel.gd`, `scenes/common/student_look.gd` (ou equivalente para as cores), `tests/systems/combat/test_combat_student.gd`, `tests/scenes/combat/test_student_panel.gd` (+ `.uid` de cada `.gd`).
- **UPDATE:** `systems/combat/{combat_state,combat_events,combat_controller}.gd`, `scenes/combat/combat.gd`, `scenes/main/main.gd`, `scenes/player/player.gd`, `scenes/character_creation/character_creation.gd` (cores), `systems/progression/student_progression.gd` (se extrair `ensure_resources`), `data/localization/ui.csv` (+ `.translation`), `project.godot` (input), `_bmad-output/implementation-artifacts/deferred-work.md`.

### Testing standards

- gdUnit4; teste com dado chama `Dice.begin_combat(n)`/`Dice.set_seed(n)` antes. Estado/controlador sem nó, como `test_combat_controller.gd` (monta `CombatState`, `CombatEvents`, `CombatController` e unidades à mão). Painel: instanciar com `auto_free`, adicionar à árvore se precisar de tema/sinais.
- A UI de combate não tem teste automático de layout; o posicionamento fica para o teste manual.
- CLI: `addons\gdUnit4\runtest.cmd --godot_binary <Godot_v4.7.2-stable_win64_console.exe> --headless --ignoreHeadlessMode -c -a res://tests`.
- Testar o combate nos 3 modos (solo, host, cliente) antes de fechar; dizer o que não foi testado em execução.

### Previous Story Intelligence (2.2)

- Revisão da 2.2: teste que falharia sem o código (não comparar a função com ela mesma); conferir `current_value` além de `max_value`; foco não pode ir para botão desabilitado; símbolos e números também por `tr()` quando são texto de UI; `OptionButton` com ids próprios; tela raiz com `set_anchors_and_offsets_preset`.
- Itens adiados que tocam esta história: aluno nulo (2.1) e recursos 0/0 de save antigo (2.2) — os dois tratados aqui (AC 5 e 6).
- A sessão da 2.2 caiu no meio: deixar o arquivo da story atualizado a cada tarefa ajuda a retomar.

### Git intelligence

- `2676033` plano de testes do PR de derrota/troca; `9534a39` revisão da 2.2; `05b5b58` Story 2.2; `581d5e6` criação da 2.2; `218e0cd` tela de criação ocupando a janela.
- Branch atual: `fix/derrota-troca-monstro` (o PR da derrota/troca mexe em `battle_outcome`, troca obrigatória e Portal do Fim — os testes de derrota desta história devem usar o `battle_outcome` atual).

### Project Context Rules

- UI por código em `_build_ui()`; `.tscn` só com o nó raiz. Combate monta tudo em `start_combat`, nunca em `_ready`. Camada do combate 20; o painel é filho do combate (não cria CanvasLayer próprio).
- Classes novas entram por `preload` (o cache de `class_name` atrasa); versionar os `.gd.uid`.
- Sinais em snake_case no passado com parâmetros tipados; `CombatEvents` por combate, não autoload; filho→pai por sinal direto.
- Todo controle novo é ação no Input Map com teclado **e** controle; nunca keycode direto. Combate jogável só com o controle.
- Grade redesenhada por evento, nunca em `_process`; nada de log em caminho quente.
- Layout pela viewport (stretch `canvas_items`/`expand`), sem pixels fixos de tela. Não depender só de cor nem de hover.
- Texto novo por `tr()` (PT-BR agora); números de balanceamento no `BalanceConfig` (esta história não cria nenhum).
- Feature de combate não sincronizada fica desligada fora do solo.
- GDScript tipado, comentários `##` em português com o porquê. Commits só quando o usuário pedir.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.3] (FR16, UX-DR7)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md#M1 — O aluno no combate] (fora da grade, nunca cai; derrota = todas as criaturas)
- [Source: _bmad-output/planning-artifacts/game-architecture.md#P1. Janela de Reação do Aluno] (`student_action_available[side]` renovado a cada rodada; `CombatEvents`)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/DESIGN.md#Components] (painel do aluno, cores, posição embaixo à direita)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/EXPERIENCE.md#Component Patterns] (gema acende no início da rodada; Intervir visível)
- [Source: _bmad-output/implementation-artifacts/2-2-atributos-e-recursos-do-aluno.md] (recursos do aluno, revisão)
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] (aluno nulo; recursos 0/0)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Fumaça temporária (fora do repo) com a luta de debug e um aluno Espadachim: painel criado, dentro da tela e sem cobrir o log, Ki 10/10, gema acesa no começo das rodadas 1–3 mesmo gastando a ação à mão, R dispara `intervene_requested` 1 vez, Vida do aluno 24/24 no fim. O aviso `LitCanvasModulate: multiple instances` já existia.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- T1: `CombatState.student`, `student_action_available` (lado → bool), `has_student()`, `student_action_ready(side)`; `CombatEvents.round_started({round})`; `CombatController.start_new_round()` renova a ação e emite depois do log de sempre; `begin_first_round()` sem log para a rodada 1; `_renew_student_action()`.
- T2: `combat.gd` recebe `student` antes do `start_combat` e só o usa no modo `local`; chama `begin_first_round()` antes do primeiro turno. `main.gd` passa o aluno no esbarrão solo e no combate de debug solo (`_current_student()`, trata jogador nulo); coop não passa.
- T3: `scenes/combat/student_panel.gd` por `preload`, **sem `class_name`** (regra do project-context para classes novas; a story citava `class_name StudentPanel`). Retrato 16×16 ×3 na cor da aparência, barras Vida/Vigor/Energia com cor e número, gema `#7fe3ff`/`#3a4466` com texto "Ação pronta/gasta" (e tooltip), botão "Intervir (R / Y)" habilitado só com a ação livre e foco `star-gold`. Ancorado no canto inferior direito, acima da barra de ação, crescendo para cima/esquerda. Atualiza em `round_started` e em `_refresh_grid_ui()`. `_unhandled_input` repassa `student_intervene` ao painel; o sinal não é ligado a nada (Story 2.4). As cores da aparência foram para `scenes/common/student_look.gd`, usadas também pela criação do aluno.
- T4: `StudentProgression.ensure_resources(student)` (classe desconhecida: `Log.warn`, nada muda), chamado no `player.gd` ao carregar um save. Item da 2.2 removido do `deferred-work.md`; o da 2.1 (aluno nulo) ganhou a nota de que o combate trata o nulo.
- T5: chaves `COMBAT.INTERVENE`, `COMBAT.STUDENT_ACTION_READY`, `COMBAT.STUDENT_ACTION_SPENT`, `COMBAT.STUDENT_BAR` ("{label} {current}/{max}", para o número também passar por `tr()`) e `RESOURCE.ENERGY` (rótulo se o aluno não tiver tipo de energia). `COMBAT.STUDENT_PANEL` não foi preciso. Ação `student_intervene`: R + joypad button 3 (Y).
- T6: `test_combat_student.gd` (9), `test_student_panel.gd` (7), `test_student_progression.gd` (+3). 358 testes passam.
- T7: `run_smokes.ps1` OK, hash `6dbc93124bba5bb80fe9ffd2192308f3` sem mudança. **Não testado em execução:** host e cliente coop (o código só não passa o aluno fora do solo) e a carga de um save real da 2.1. Teste manual pedido ao usuário.

### File List

- scenes/combat/student_panel.gd (NEW, + .uid)
- scenes/common/student_look.gd (NEW, + .uid)
- tests/systems/combat/test_combat_student.gd (NEW, + .uid)
- tests/scenes/combat/test_student_panel.gd (NEW, + .uid)
- tests/scenes/combat/test_combat_student_scene.gd (NEW, + .uid)
- systems/combat/combat_state.gd, systems/combat/combat_events.gd, systems/combat/combat_controller.gd (UPDATE)
- scenes/combat/combat.gd, scenes/main/main.gd, scenes/player/player.gd, scenes/character_creation/character_creation.gd (UPDATE)
- systems/progression/student_progression.gd, tests/systems/progression/test_student_progression.gd (UPDATE)
- data/localization/ui.csv, data/localization/ui.pt_BR.translation, project.godot (UPDATE)
- _bmad-output/implementation-artifacts/deferred-work.md, _bmad-output/implementation-artifacts/sprint-status.yaml, _bmad-output/implementation-artifacts/2-3-o-aluno-fora-da-grade.md (UPDATE)

## Change Log

- 2026-12-03: Implementação da Story 2.3. Aluno na luta solo fora da grade (no `CombatState`, não como `CombatUnit`), ação da rodada renovada a cada rodada com `round_started`, painel do aluno (retrato, recursos, gema, Intervir só avisando), ação `student_intervene`, recursos da classe para aluno de save antigo. 19 testes novos; 358 passam; fumaças com o mesmo hash.
- 2026-12-03: Ajustes da revisão de código (8 correções, 1 adiado para a 9.5, 8 descartados). Intervir fechado com a troca obrigatória aberta e depois do fim da luta (turno inimigo continua valendo); painel não segura o mouse (só o botão) e o botão não pega foco (Y/R é o caminho no controle); `ensure_resources` repõe se faltar qualquer um dos três recursos (inclusive nulo) e classe desconhecida só avisa; teste das cores por preset; testes com textos literais, teste de cena (painel no solo, sem painel sem aluno e no host, gema na rodada 1, troca obrigatória), `unit_at` vazio, chave só do lado do aluno e decisão completa da IA. Os testes de `fora da grade` do estado são guardas de regressão (passariam sem o código novo por construção); a prova de comportamento novo está no teste de cena. 369 testes passam; fumaças com o mesmo hash.
