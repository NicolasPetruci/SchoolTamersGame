---
baseline_commit: 09b55c2b88c3edf67c2636965dbcd49ccce6768f
---

# Story 1.7: Arena procedural e terreno no novo módulo

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want arenas variadas com altura, árvores, buracos e escuridão,
so that o posicionamento importe.

## Acceptance Criteria

1. **Arena (FR1).** Num combate solo, a arena tem 7–20 × 5–20 células (`BalanceConfig.arena_min/max_width/height`), cantos cortados de 0–4 (`arena_max_corner_cut`) e ~14% de buracos (`arena_hole_ratio`), com conectividade garantida entre todas as células da arena. Em rede, continua o retângulo 8×6 sem terreno (como hoje).
2. **Terreno (FR9).**
   - **Pedra:** altura +1 (`rock_height`) e pisável.
   - **Árvore:** bloqueia; 1–5 HP (`tree_min_hp`/`tree_max_hp`); só o ataque básico a atinge, com acerto garantido, tirando 1 HP por golpe; ao cair, ocupa a célula da queda, causa 1d6 (`tree_fall_damage_dice`) em quem estiver lá e empurra.
   - **Buraco:** intransponível (fora da arena).
   - **Escuridão:** a tocha dá visão de 4 células (`CombatUnit.vision_range`), com as faixas de penumbra de hoje.
3. **Módulo novo.** A geração da arena e do terreno, a queda da árvore e a consulta de visão saem do `combat.gd` para `systems/combat/` (regra pura sobre o `CombatState`); o ataque à árvore vira handler do `CombatController` (último handler de transição que sobra no `combat.gd` passa a ser só **fugir**, da Story 1.10).
4. **Mesmo jogo.** Mesma ordem de `Dice.*`: o hash da fumaça (`862de3af90f42fcbcaab8ce288d92e2c`, 14 turnos, arena 20×10) continua igual; `smoke_attack.gd` e `smoke_bump.gd` terminam iguais.
5. **Testes.** 100 arenas geradas com seeds diferentes têm todas as células da arena conectadas, tamanho e cortes dentro dos limites e buracos até a fração pedida; mais testes de terreno (spawn fora de obstáculo, HP e altura nos limites, golpe na árvore, queda com dano e empurrão, tronco bloqueando, buraco bloqueando) e de visão.

## Tasks / Subtasks

- [x] **T1. `CombatArena` (regra pura)** (AC: 1, 2, 3)
  - [x] `systems/combat/combat_arena.gd`, `class_name CombatArena`, só `static func` sobre `CombatState` e `BalanceConfig` (rolando por `Dice`, na mesma ordem de hoje):
    - `generate_shape(state)` — `_generate_arena_shape` + `_is_corner_cut` + `_carve_arena_holes` (com `Dice.shuffle`);
    - `is_connected(valid_cells) -> bool` — `_is_arena_connected` (4 direções);
    - `default_rectangle(state)` — `_use_default_rectangular_arena` (8×6, rede);
    - `spawn_positions(state, column, count) -> Array[Vector2i]` — `_find_spawn_positions`;
    - `generate_terrain(state, excluded)` — `_generate_terrain` (pedra/árvore, 50%, HP, altura);
    - `fall_direction(attacker_pos, tree_pos) -> Vector2i` e `direction_name(dir) -> String` (o texto continua sem acento até a Story 4.11);
    - `vision_factor(state, pos) -> float` — `_vision_darkness_factor`, com as constantes `VISION_DIM_BAND` (2), `VISION_DARK_BAND` (1) e os fatores (0,68 / 0,42 / 0,22) movidas para cá.
  - [x] No `CombatState`: `is_valid_cell(pos)` (dentro do retângulo; hoje `_is_valid_cell`) e `is_standing_tree(pos)`.
- [x] **T2. Árvore no controlador** (AC: 2, 3)
  - [x] Handler `attack_tree` no `CombatController` com a lógica de `_attack_tree` + `_fell_tree` + `_knock_unit_out_of` (mesmos textos de log e mesma ordem): só célula adjacente com árvore em pé (senão recusa sem encerrar o turno — hoje encerrava; ver Dev Notes), 1 HP por golpe, queda no sentido oposto ao atacante, tronco na célula de pouso se estiver livre, `Dice.roll(tree_fall_damage_dice)` em quem estiver lá via `deal_damage`, empurrão (obrigatório se o tronco bloquear; senão só se a célula seguinte estiver livre), `end_turn`.
  - [x] Emitir `hit_landed` para o dano da queda (`kind: &"tree_fall"`, `attacker` = quem derrubou) e `state_changed`.
  - [x] O host já recusa `attack_tree` vindo do cliente (rede sem terreno): manter.
- [x] **T3. `combat.gd` usa o módulo** (AC: 1, 3, 4)
  - [x] `start_combat`: `CombatArena.generate_shape(state)` / `default_rectangle(state)`, `spawn_positions`, `generate_terrain` — na mesma ordem de hoje (forma → UI → spawns → … → terreno → iniciativa).
  - [x] Apagar `_generate_arena_shape`, `_carve_arena_holes`, `_is_arena_connected`, `_is_corner_cut`, `_use_default_rectangular_arena`, `_find_spawn_positions`, `_generate_terrain`, `_attack_tree`, `_fell_tree`, `_knock_unit_out_of`, `_direction_name`, `_vision_darkness_factor` e o registro do handler de transição `attack_tree`. `_is_valid_cell` e `_is_standing_tree` delegam ao `state` (a view e a IA usam).
  - [x] A grade (`_refresh_grid_ui`) usa `CombatArena.vision_factor`. A IA (`_find_attackable_tree_towards`, Story 1.9) continua na cena, usando `state.is_standing_tree`.
- [x] **T4. Testes** (AC: 5)
  - [x] `tests/systems/combat/test_combat_arena.gd`:
    - 100 seeds (`Dice.begin_combat(s)` para `s` em 1..100): `CombatArena.generate_shape` → `is_connected` verdadeiro; `grid_size` dentro de 7–20 × 5–20; nenhuma célula cortada fora do padrão de canto (nenhum canto com mais de 4 de profundidade); buracos ≤ `int(células depois dos cantos × arena_hole_ratio)`;
    - `spawn_positions` devolve células da arena, distintas;
    - `generate_terrain` não põe obstáculo em célula excluída nem fora da arena; árvores com HP em 1–5; pedras com altura `rock_height`;
    - `is_connected` falso para duas ilhas (caso montado à mão);
    - mesmo seed → mesma arena (já coberto em `test_combat_seed.gd`; manter e migrar para o módulo novo).
  - [x] `tests/systems/combat/test_combat_terrain.gd` (controlador): golpe tira 1 HP sem rolar d20; árvore com 1 HP cai no sentido oposto, deixa tronco, quem está no pouso leva 1d6 (`Dice.set_seed`) e é empurrado; sem espaço, fica preso (log); árvore caída e buraco bloqueiam movimento; `attack_tree` em célula sem árvore é recusado.
  - [x] `vision_factor`: 1,0 até 4 células, 0,68 na 5ª–6ª, 0,42 na 7ª, 0,22 além (com uma unidade do jogador).
  - [x] Atualizar `tests/scenes/combat/test_combat_seed.gd` (hoje chama as funções da cena) para o `CombatArena`.
  - [x] Suíte inteira verde.
- [x] **T5. Regressão** (AC: 4)
  - [x] As três fumaças (hash igual, arena 20×10 no `smoke_seed.gd`).
  - [x] Pedir ao usuário: tecla C algumas vezes (arenas diferentes), cortar uma árvore até cair em cima de alguém, subir numa pedra, conferir a escuridão nas bordas.

### Review Findings

- [x] [Review][Patch] O tronco da árvore caída pode "cair" num buraco ou canto cortado: `is_valid_cell` só olha o retângulo, então o tronco é gravado numa célula que não existe e o log diz que bloqueou a vizinha (já era assim no protótipo); usar `valid_cells` [systems/combat/combat_controller.gd:fell_tree]
- [x] [Review][Patch] Registrar nos desvios: o dano da queda agora tem fonte (`unit_fell.by` = quem derrubou, inclusive fogo amigo) e emite `hit_landed` com `kind: &"tree_fall"`; e o teste de seed da cena foi apagado (migrado para o módulo) [story]
- [x] [Review][Patch] Testes que faltam: empurrão opcional (pouso já ocupado por obstáculo, sem tronco); movimento recusado pelo controlador por tronco e por buraco; buracos com limite de baixo (alguma arena com buraco quando a fração permite); profundidade máxima de canto > 0 no BalanceConfig [tests/systems/combat/]
- [x] [Review][Patch] Comentários velhos: `combat_unit.gd:11-12` (`VISION_*` e `_vision_darkness_factor` na cena), cabeçalho do `CombatState` ("fugir e árvore"), `combat.gd` ("Stories 1.7 e 1.10"), bloco "Visao/tocha" sem constantes, comentário da arena dizendo que não precisa checar alcance; linhas em branco sobrando [systems/combat/, scenes/combat/combat.gd]
- [x] [Review][Defer] `hit_landed` informa o dano rolado mesmo quando Sobrevida, Ressurreição ou Portal do Fim impedem o dano (igual nos outros golpes) [systems/combat/combat_controller.gd] — deferred, revisar com os efeitos (Story 1.8)

## Dev Notes

### Escopo

- Mover a arena e o terreno para o módulo de sistemas e o ataque à árvore para o controlador, **sem mudar regra nem ordem de rolagens**.
- **Fora:** a IA (`_find_attackable_tree_towards`, `_find_height_advantage_move`, BFS de rota — Story 1.9); sincronizar terreno em rede (Epic 8); visão bloqueando alvo da IA (a IA "visível mais próximo" é da 1.9); visual da escuridão (Epic 9).

### Estado atual (lido no código)

- `combat.gd`: `_generate_arena_shape` (~295: largura, altura, 4 cortes de canto por `Dice.range_i`, depois `_carve_arena_holes`), `_carve_arena_holes` (~319: alvo = `int(células × 0,14)`, candidatas embaralhadas por `Dice.shuffle`, remove só se `_is_arena_connected` continuar verdadeiro), `_is_corner_cut` (~356), `_use_default_rectangular_arena` (~370), `_find_spawn_positions` (~383), `_generate_terrain` (~972: N obstáculos entre `min_obstacles` e `max_obstacles`, posição aleatória, 50% pedra/árvore, HP da árvore), `_attack_tree` (~1078), `_fell_tree` (~1099), `_knock_unit_out_of` (~1138), `_vision_darkness_factor` (~1685).
- `start_combat` chama, em ordem: `_generate_arena_shape` (solo) ou `_use_default_rectangular_arena` (rede) → `_build_ui` → `_find_spawn_positions` (jogador na coluna 0, inimigo na última) → … → `_generate_terrain(spawns)` (só solo) → `_roll_initiative`.
- Ataque à árvore hoje: célula sem árvore em pé → `_end_action()` (encerra o turno sem fazer nada). Pela regra de comandos da 1.4, um comando inválido é recusado sem encerrar o turno; a UI e a IA só mandam `attack_tree` para árvore em pé adjacente, então isso não muda o jogo — registrar como desvio.
- Conectividade: só o formato (`valid_cells`) é garantido conectado; árvores bloqueiam mas podem ser derrubadas, então não entram na conta (o AC fala de "áreas jogáveis").

### Regra de ouro: mesmo jogo

- `generate_shape` e `generate_terrain` precisam chamar `Dice` **na mesma ordem** de hoje (largura, altura, 4 cortes, shuffle; contagem, depois por tentativa: x, y, `chance(0.5)`, HP). O hash `862de3af…` com arena 20×10 confere.

### Arquivos

- **NEW:** `systems/combat/combat_arena.gd`, `tests/systems/combat/test_combat_arena.gd`, `tests/systems/combat/test_combat_terrain.gd`.
- **UPDATE:** `systems/combat/combat_state.gd`, `systems/combat/combat_controller.gd`, `systems/combat/combat_events.gd` (só a doc do `kind`), `scenes/combat/combat.gd`, `tests/scenes/combat/test_combat_seed.gd`.

### Testing standards

- gdUnit4; `Dice.begin_combat(seed)` por arena; montar `CombatState` à mão para os casos de terreno (`valid_cells`, `terrain_obstacles`, `trees`, `terrain_heights`).
- `--headless --editor --quit` depois de `class_name` novo; apagar `reports/`.

### Previous Story Intelligence (Stories 1.4–1.6)

- Toda ação é comando; o handler encerra com `end_turn()`; recusa = `Log.warn` e o `turn_ready(unit, false)` refaz o menu do jogador.
- `CombatState` já tem `is_movement_blocked`, `unit_at`, `grid_distance`, `height_at`, `has_height_advantage`, `area_targets`, `player_unit`.
- Rolagens visíveis: a árvore tem acerto garantido e não rola d20 (sem `roll_made`); o dano da queda é rolagem de dano (fora do popup, como na 1.6).
- Scripts Python de edição gravados em arquivo; `PYTHONIOENCODING=utf-8` ao imprimir texto com acento/símbolo (o console do Windows quebra em `cp1252`).
- Fumaças em `scratchpad/smoke/` (sem `class_name` no topo).

### Git intelligence

- `bc394c5` revisão 1.6, `3cfd8d1` Story 1.6, `c432fef` criação da 1.6.

### Project Context Rules

- GDScript tipado; `class_name` em inglês; comentários `##` em português.
- Regra nova em `systems/`, pura e testável; `systems/` não importa `scenes/`.
- Dados só via `Dice` (proibido `Array.shuffle()`/`pick_random()`); números de balanceamento no `BalanceConfig`.
- Ao mudar combate, considerar solo, host e cliente (rede: arena retangular sem terreno).
- Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.7] (FR1, FR9)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md#Terrain and Environmental Effects]
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Combat Architecture (D2)]
- [Source: _bmad-output/implementation-artifacts/1-6-rolagens-visiveis-com-a-conta.md#Dev Agent Record]

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- `CombatArena.is_connected` colidia com o método `Object.is_connected` dos sinais (um `RefCounted` herda dele): renomeado para `is_arena_connected`.
- O primeiro teste de cantos supunha que a célula a 4 passos de um canto nunca é cortada; numa arena estreita o canto vizinho corta. O teste passou a medir cada canto sozinho (a regra do jogo não mudou).
- `smoke_seed.gd` duas vezes: **hash `862de3af90f42fcbcaab8ce288d92e2c`, 14 turnos, arena 20×10 — igual**. `smoke_attack.gd` (debug e `-- bump`) e `smoke_bump.gd` terminam sem erro.

### Completion Notes List

- **`CombatArena`** (`systems/combat/combat_arena.gd`, estático): `generate_shape` (tamanho, 4 cortes, buracos com `Dice.shuffle`), `is_corner_cut`, `carve_holes`, `is_arena_connected` (4 direções), `default_rectangle` (rede, 8×6), `spawn_positions`, `generate_terrain`, `fall_direction`, `direction_name` e `vision_factor` com as constantes de escuridão. Mesma ordem de `Dice` do protótipo.
- **`CombatState`**: `is_valid_cell` e `is_standing_tree`.
- **`CombatController`**: handler `attack_tree` (adjacente, árvore em pé, 1 HP sem d20, `end_turn`) e `fell_tree`/`_knock_unit_out_of` com os mesmos textos; o dano da queda passa por `deal_damage` com a fonte e emite `hit_landed` com `kind: &"tree_fall"`.
- **`combat.gd`**: apagadas as 12 funções de arena, terreno, árvore, direção e visão e as constantes `VISION_*`; `start_combat` chama o `CombatArena` na mesma ordem; `_is_valid_cell` e `_is_standing_tree` delegam ao estado; a grade usa `CombatArena.vision_factor`. O handler de transição `attack_tree` saiu: sobrou só **fugir** (Story 1.10).
- **Desvios:** o dano da queda agora tem fonte (`deal_damage(..., attacker)`, então `unit_fell.by` = quem derrubou a árvore, inclusive quando cai num aliado) e emite `hit_landed` com `kind: &"tree_fall"`; o teste de seed da cena (`tests/scenes/combat/test_combat_seed.gd`) foi apagado e migrado para `test_combat_arena.gd` (chama o `CombatArena` direto; a ordem do `start_combat` fica coberta pelo hash da fumaça); `is_arena_connected` no lugar de `is_connected` (colisão com `Object`); atacar célula sem árvore em pé (ou longe) agora é recusado sem encerrar o turno (o protótipo encerrava à toa) — a UI e a IA só mandam árvore em pé adjacente, então o jogo não muda.
- **Testes:** `test_combat_arena.gd` (11: mesmo seed / seeds diferentes — o teste da Story 1.2 migrado de `tests/scenes/combat/test_combat_seed.gd`, que foi apagado —, 100 arenas conectadas e dentro dos limites, corte de canto até a profundidade máxima, buracos até a fração, ilhas detectadas, retângulo da rede, spawns, terreno fora dos spawns com HP/altura nos limites, buraco e tronco bloqueando, faixas da tocha) e `test_combat_terrain.gd` (5: golpe sem dado, queda com tronco e direção, dano 1d6 e empurrão, preso sem espaço, recusas). Suíte: 181 casos, 0 falhas.
- **Pendente do usuário:** tecla C algumas vezes (arenas diferentes), derrubar uma árvore em cima de alguém, subir numa pedra, olhar a escuridão nas bordas.

### File List

- `systems/combat/combat_arena.gd` (novo)
- `systems/combat/combat_state.gd` (modificado)
- `systems/combat/combat_controller.gd` (modificado)
- `systems/combat/combat_events.gd` (modificado, só comentário)
- `scenes/combat/combat.gd` (modificado)
- `tests/systems/combat/test_combat_arena.gd` (novo)
- `tests/systems/combat/test_combat_terrain.gd` (novo)
- `tests/scenes/combat/test_combat_seed.gd` (apagado; migrado para `test_combat_arena.gd`)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (modificado)
- `systems/combat/combat_unit.gd` (comentário, revisão)
- `_bmad-output/implementation-artifacts/deferred-work.md` (modificado, revisão)

## Change Log

- 2026-11-29: Implementação da Story 1.7. Arena, terreno, queda de árvore e visão em `CombatArena`; ataque à árvore como handler do `CombatController`; mesma ordem de rolagens (mesmo hash). 16 testes novos (o de seed da 1.2 migrado).
- 2026-11-29: Ajustes da revisão de código. Tronco da árvore só se estende para célula da arena (não mais para buraco/canto cortado, como no protótipo); desvios registrados (fonte do dano da queda, teste de seed migrado); testes de empurrão opcional, tronco sem buraco, movimento recusado por tronco/buraco, buracos perto da fração pedida e profundidade de canto 4; comentários atualizados. 184 testes passam; hash da fumaça igual. 1 item adiado.
