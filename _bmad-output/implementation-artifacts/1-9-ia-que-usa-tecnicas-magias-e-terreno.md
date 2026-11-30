---
baseline_commit: 92ae1b79dd2f325d761abb0d9b1d082adedaabaf
---

# Story 1.9: IA que usa Técnicas, Magias e terreno

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want inimigos que joguem de verdade,
so that o combate desafie.

## Acceptance Criteria

1. **Técnicas e Magias (FR11).** No turno de um inimigo com Técnicas/Magias, ele usa uma delas quando o **dano esperado** dela é **maior** que o do ataque básico, o alvo está no alcance e há recurso. Dano esperado = média do dado (`(damage_dice + 1) / 2`) + atributo (`CombatRules.technique_damage`), passado pela conta de tipos de hoje (`CombatRules.resolve_damage` com `controller.damage_context`: tipo arcano, Defesas, matriz de tipos, altura, fúria). Ataque básico = `CombatRules.basic_damage(basic_attack_attribute_value)` pela mesma conta. Empate fica com o básico. Ataque em área conta a soma do dano esperado nos inimigos dentro do raio (`state.area_targets`); com ninguém no raio, não é escolhido.
2. **Sem Técnica quando não pode.** Silenciado (`CombatController.is_silenced`: Mudez, Inutilização), sem recurso (`has_enough_resource`) ou sem alvo no alcance → a IA não escolhe Técnica/Magia e segue com o ataque básico como hoje.
3. **Alcance muda a perseguição.** Se uma Técnica/Magia que venceria o básico já alcança o alvo de onde a IA está, ela ataca sem se aproximar. Senão, persegue como hoje e reavalia ao chegar.
4. **Alvo (FR11).** Prioriza quem a provocou (Provocar); senão, o inimigo visível mais próximo (sem Invisibilidade; pula quem é imune a ela pela matriz de tipos; todos imunes → defende), como hoje.
5. **Terreno (FR11).** Busca terreno mais alto colado ao alvo quando alcançável neste turno, e ataca a árvore no caminho quando o desvio é grande, como hoje.
6. **Mesmo `submit()`.** A decisão sai num módulo novo `CombatAI` em `systems/combat/`, que só devolve comandos; a cena só chama `controller.submit(...)` com eles. Nada de chamar handler direto.
7. **Movimento da IA no orçamento.** O `move` com `ai_reason` passa a respeitar o orçamento de movimento (`effective_movement - movement_used_this_turn`) como o do jogador; `ai_reason` só escolhe o texto do log. (Item adiado das revisões 1.4/1.5.)
8. **Testes.** gdUnit4: Técnica escolhida quando vence o básico; básico quando empata ou perde; recusa por silêncio, por recurso e por alcance; área com soma e sem ninguém no raio; modificador de tipo (imunidade/vantagem) mudando a escolha; ataque de longe sem perseguir; Provocar; inimigo invisível ignorado; terreno alto; árvore no caminho; IA passa quando o comando final é recusado; movimento da IA fora do orçamento recusado. Fumaças rodando até o fim; o hash novo da fumaça fica registrado.

## Tasks / Subtasks

- [x] **T1. `CombatAI`** (AC: 4, 5, 6)
  - [x] `systems/combat/combat_ai.gd`, `class_name CombatAI extends RefCounted`, uma instância por luta (dona: a cena; ou `controller.ai`, se ficar mais simples — sem ciclo de referência forte, ver o `WeakRef` do `CombatEffects`).
  - [x] Mover do `combat.gd`, **sem mudar regra nem texto**: `AI_DETOUR_ALLOWANCE`, `_run_ai_turn` (vira `next_command(unit) -> Dictionary`, guardando `stage`/`target` na instância), `_get_forced_taunt_target`, `_closest_enemy_of`, `_bfs_path_to_adjacent`, `_bfs_path_to_exact_cell`, `_find_height_advantage_move`, `_find_attackable_tree_towards`. Usar `state` (`is_valid_cell`, `is_movement_blocked`, `unit_at`, `height_at`, `is_standing_tree`, `grid_distance`).
  - [x] Os dois logs da IA ("nao consegue ferir nenhum inimigo e se defende", "desiste de rodear e ataca a arvore no caminho") saem por `events.message_logged`, antes do comando, como hoje.
  - [x] `begin_turn()` zera `stage`/`target` (hoje `_on_turn_ready` com `first == true`).
  - [x] Na cena, `_run_ai_turn()` vira `controller.submit(ai.next_command(current_unit))`; `_is_ai_controlled` fica na cena (é regra de rede). O uso de `_closest_enemy_of` na fuga (`combat.gd` ~1860, contra-ataque garantido) passa a chamar o `CombatAI` (ou um helper estático dele).
- [x] **T2. Escolha da Técnica/Magia** (AC: 1, 2, 3)
  - [x] `expected_basic_damage(attacker, target)` e `expected_attack_damage(attacker, attack, target)`: média inteira arredondada (`roundi`) do dado + atributo → `CombatRules.resolve_damage(controller.damage_context(attacker, target, attack, base, false))["damage"]`. **Não** usar `controller.resolve_damage` (aplica a fúria do Rei do Fim como efeito colateral).
  - [x] `best_attack(attacker, target) -> int` (índice em `creature.attacks`, ou `-1` para o básico): ignora tudo se `is_silenced`; para cada ataque com recurso: área → soma em `state.area_targets(attacker, range)` (pula se vazio); alvo único → só se `grid_distance <= range_squares`. Vence o maior estritamente maior que o básico (o básico só conta se adjacente; se não estiver colado, compara com 0); empate entre Técnicas fica com o menor índice.
  - [x] Na etapa de perseguição: se `best_attack` já der uma Técnica de onde está, pula a perseguição. Na etapa final: Técnica → `&"technique"` com `{"attack_index", "cell": target.grid_pos}`; área → `&"area_attack"` com `{"attack_index"}`; senão o básico/passar de hoje.
  - [x] Sem `Dice.*` na decisão (a IA não rola nada; a ordem de rolagens do resto do combate continua a mesma).
- [x] **T3. Movimento da IA** (AC: 7)
  - [x] `_handle_move` (controlador): aplicar a checagem de orçamento antes do `match ai_reason` e somar `movement_used_this_turn` também no movimento da IA; `ai_reason` só troca o texto ("busca uma posicao elevada...", "se aproxima.").
  - [x] Conferir que a IA nunca pede mais que `effective_movement` (o caminho de perseguição já corta em `steps`; o de altura já exige `path.size() <= effective_movement`). O orçamento compara a distância em grade, e a distância do destino é ≤ o tamanho do caminho, então a IA atual não é recusada.
  - [x] Atualizar o item correspondente no `deferred-work.md` (resolvido nesta história).
- [x] **T4. Testes** (AC: 8)
  - [x] `tests/systems/combat/test_combat_ai.gd` (estado montado à mão como em `test_combat_actions.gd`/`test_combat_effects.gd`; arena pequena com `valid_cells`; ataques com `AttackData.new()`):
    - Técnica 1d10 + Magia contra básico de Combate baixo → escolhe a Técnica; Técnica pior ou igual → básico;
    - silenciado (Mudez) → básico; sem recurso (vigor/mana 0) → básico; fora do alcance e colado → básico;
    - área: dois inimigos no raio somam e vencem; ninguém no raio → não escolhe;
    - tipo: alvo imune ao tipo da Técnica (dano 0) → básico; vantagem de tipo faz uma Técnica fraca vencer;
    - alcance 3 com o alvo a 3 células → `technique` sem `move`;
    - Provocar escolhe quem provocou mesmo mais longe; inimigo com Invisibilidade é ignorado; todos imunes → `defend`;
    - IA abaixo do alvo com célula alta alcançável → `move` com `ai_reason = height`; caminho bloqueado com árvore → `attack_tree`;
    - comando final recusado → próximo `next_command` é `pass`.
  - [x] Em `test_combat_actions.gd`: `move` com `ai_reason` acima do orçamento é recusado; dentro do orçamento passa e soma `movement_used_this_turn` (o `test_ai_move_also_validates_cell` atual afirma `movement_used_this_turn == 0` — "IA não gasta o orçamento"; passa a ser 2).
  - [x] Suíte inteira verde.
- [x] **T5. Regressão** (AC: 8)
  - [x] Fumaças (`smoke_seed` duas vezes, `smoke_attack`, `smoke_attack -- bump`, `smoke_bump`, `smoke_rolls`, `smoke_popup_end`) terminam. O hash de `smoke_seed` **pode mudar** (o inimigo de debug agora usa Técnicas): rodar duas vezes, conferir que é igual entre as duas, e registrar o novo hash no Dev Agent Record como oráculo daqui pra frente. Se o inimigo de debug não tiver Técnica, o hash deve ficar `862de3af90f42fcbcaab8ce288d92e2c`.
  - [x] Pedir ao usuário: tecla C, ver o inimigo usar uma Técnica/Magia (log), subir numa pedra quando der, e atacar de longe com Técnica de alcance.

### Review Findings

- [x] [Review][Decision] Técnica no alcance ignorada quando o alvo não está colado — **Decidido: recurso na etapa final.** `best_attack` compara sempre com o básico (desvio da T2, que mandava comparar com 0 longe do alvo). Se a perseguição não chega a colar (orçamento, Lentidão, desvio, sem caminho), a etapa final passa a vez mesmo com uma Técnica no alcance que causaria dano. Implementado: a perseguição continua decidida contra o básico; na etapa final, sem ter colado, `best_attack(unit, target, false)` escolhe a melhor Técnica/Magia no alcance que cause dano.
- [x] [Review][Patch] Área ignora Provocar: com o provocador fora do raio, a soma nos outros inimigos vence e a IA conjura sem atingir quem a provocou [systems/combat/combat_ai.gd:148]
- [x] [Review][Patch] `damage_dice <= 0` dá média 1 (`roundi(0.5)`) [systems/combat/combat_ai.gd:120]
- [x] [Review][Patch] Etapa 1 não confere se o alvo ainda está vivo (persegue a célula de quem caiu) [systems/combat/combat_ai.gd:66]
- [x] [Review][Patch] Comentário do `_handle_move` ainda diz que a IA não gasta o orçamento; comentário "IA em etapas" órfão na cena [systems/combat/combat_controller.gd:555, scenes/combat/combat.gd:253]
- [x] [Review][Patch] Testes do AC8/T4 que faltam ou estão fracos: matriz de tipos (vantagem faz Técnica fraca vencer; imune ao tipo arcano → básico), Técnica fora do alcance com o alvo colado, Provocar com o provocador mais longe, comando recusado de verdade pelo controlador (sem recurso → `pass`), invisível pelo `next_command`, árvore por desvio grande [tests/systems/combat/test_combat_ai.gd]
- [x] [Review][Patch] Dev Agent Record diz "21 testes novos"; são 20 [_bmad-output/implementation-artifacts/1-9-ia-que-usa-tecnicas-magias-e-terreno.md]
- [x] [Review][Defer] O orçamento de movimento cobra a distância em grade do destino, não o tamanho do caminho andado (desvios saem mais baratos) — vale para o jogador também [systems/combat/combat_controller.gd:_handle_move] — deferred, pre-existing
- [x] [Review][Defer] A cena descarta o retorno do `submit()` da IA: um comando recusado pelo `_rejection_reason` (fase/ator) não devolve a vez e o turno trava [scenes/combat/combat.gd:_run_ai_turn] — deferred, pre-existing

## Dev Notes

### Escopo

- Tirar a IA do `combat.gd` para `CombatAI` (D2/D12: "manter as regras atuais; sem behavior tree") e acrescentar **uma regra nova**: Técnicas/Magias por dano esperado (FR11). Alvo e terreno já existem e só mudam de lugar.
- **Fora:** IA da criatura alfa (Story 7.1), IA usando Guardas/efeitos de suporte por decisão própria (efeito bônus da Técnica entra sozinho pelo `use_attack`), chance de acerto na conta (o AC fala só em dano esperado), escuridão/visão da tocha na escolha de alvo (hoje "visível" = sem Invisibilidade; manter), fim de luta (Story 1.10).

### Estado atual (lido no código)

- `scenes/combat/combat.gd`:
  - `_on_turn_ready(unit, first)` (~926): com `first`, zera `_ai_stage`/`_ai_target` e chama `_run_ai_turn()`; sem `first` (depois de uma ação que não encerra o turno, ex.: `move`), chama de novo.
  - `_is_ai_controlled` (~957): solo → time inimigo; rede → unidade sem dono, só no host. **Fica na cena.**
  - `_run_ai_turn` (~1888): etapas 0 (alvo: Provocar → mais próximo não-imune; todos imunes → `defend`; ninguém → `pass`; altura → `move` `height`), 1 (perseguição: BFS até colar; desvio > `dist + AI_DETOUR_ALLOWANCE` (2) → árvore no caminho → `attack_tree`; sem caminho → `pass`; `steps = min(path.size(), effective_movement)` → `move` `chase`), 3 (colado → `basic_attack`; senão `pass`); etapa ≥ 3 de novo → `pass` (comando recusado).
  - Helpers ~1951–2119: `_get_forced_taunt_target`, `_closest_enemy_of(unit, skip_immune)` (também usado na fuga ~1860), `_bfs_path_to_adjacent`, `_bfs_path_to_exact_cell`, `_find_height_advantage_move`, `_find_attackable_tree_towards`, `_grid_distance`, `_unit_at`.
  - A IA **nunca** usa Técnica hoje: o inimigo só faz ataque básico.
- `systems/combat/combat_controller.gd`:
  - Handlers: `&"technique"` (`attack_index`, `cell`; recusa silêncio, alvo inválido, área, fora do alcance; `use_attack` recusa sem recurso **sem encerrar o turno**), `&"area_attack"` (`attack_index`; `use_area_attack` gasta o recurso mesmo sem ninguém no raio).
  - `damage_context(attacker, target, attack, base, critical)` monta a entrada pura; `resolve_damage` (método) aplica a fúria — usar `CombatRules.resolve_damage(damage_context(...))` direto.
  - `basic_attack_attribute_value` (Garras do Fim usa o maior de Combate/Fortuna/Magia), `is_silenced`, `has_enough_resource`.
  - `_handle_move` (~556): `ai_reason` `height`/`chase` move e loga **sem** checar nem gastar orçamento (adiado nas revisões 1.4 e 1.5 para esta história).
- `CombatRules.basic_damage(attr)` = `max(attr, 1)`; `technique_damage(die, attr)` = `die + max(attr, 0)`; `resolve_damage(ctx)` é puro (sem `Dice`).
- `AttackData`: `damage_dice` (lados), `attribute_used`, `cost_type`, `cost_amount`, `range_squares`, `is_area_effect`, `has_damage_type`, `damage_type`.

### Regra de ouro

- A decisão não rola dado. Sem Técnica no inimigo, o jogo é o mesmo de hoje (mesmos textos e comandos). Com Técnica, o resultado muda de propósito: registrar o hash novo.
- O comando de Técnica recusado por recurso não encerra o turno: o `stage >= 3 → pass` de hoje já cobre (não reenviar para sempre).

### Arquivos

- **NEW:** `systems/combat/combat_ai.gd`, `tests/systems/combat/test_combat_ai.gd`.
- **UPDATE:** `scenes/combat/combat.gd`, `systems/combat/combat_controller.gd` (`_handle_move`), `tests/systems/combat/test_combat_actions.gd`, `_bmad-output/implementation-artifacts/deferred-work.md`.

### Testing standards

- gdUnit4; `CombatState` + `CombatController` + `CombatAI` montados à mão; `CreatureData.new()` com `Stat.new(n)`; atributos por `creature.attributes` (ver como os testes de 1.5–1.8 fazem); `AttackData.new()` com `damage_dice`, `range_squares`, `cost_type`/`cost_amount`.
- Testar a decisão pelo comando devolvido (`type`, `attack_index`, `cell`, `ai_reason`), sem rodar o handler, e um ou dois de ponta a ponta pelo `submit`.
- Lambdas copiam locais simples (Array/Dictionary). `--headless --editor --quit` depois de `class_name` novo.

### Previous Story Intelligence (Stories 1.4–1.8)

- Controlador: handlers encerram com `end_turn()` (dentro da resolução só marca); `turn_ready(unit, first)`; `_say`/`_changed`; comandos por `CombatController.command(type, actor, extra)`.
- `CombatEffects` guarda o controlador por `WeakRef` (o ciclo forte deixava "resources still in use" na saída). Fazer igual se o `CombatAI` guardar o controlador e for guardado por ele.
- `CombatState` já tem `unit_at`, `area_targets`, `is_movement_blocked`, `is_valid_cell`, `is_standing_tree`, `height_at`, `has_height_advantage`, `grid_distance`.
- Fumaças usam `c._request(...)`; o script `-s` não pode citar `class_name` no topo (comparar fase por número).
- `systems/` não importa `scenes/`; nada de `Array.shuffle()`/`pick_random`; scripts de edição em arquivo (heredoc com aspas complexas quebra); `PYTHONIOENCODING=utf-8`.

### Git intelligence

- `8f9ad6f` revisão 1.8, `d36ad41` Story 1.8 (`CombatEffects`), `7b9e1eb` criação da 1.8, `930765d` revisão 1.7.

### Project Context Rules

- Toda ação (jogador, aluno, IA, remoto) é um comando `Dictionary` pelo `submit()` (project-context).
- Regras do SoH e interpretações provisórias do autor: não "corrigir" sem confirmar.
- GDScript tipado, `class_name` em inglês, comentários `##` em português.
- Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.9] (FR11)
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Combat Architecture (D2)] (`CombatAI`), D12 (IA)
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] (movimento da IA com `ai_reason` → esta história)
- [Source: _bmad-output/implementation-artifacts/1-8-os-64-efeitos-do-soh-no-estado-de-combate.md#Review Findings]

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Primeira suíte: `tests/scenes/combat/test_combat_damage_context.gd` chamava `combat._closest_enemy_of` (saiu da cena); passou a usar `combat.controller.ai.closest_enemy_of`.
- `smoke_attack.gd` (script da fumaça, fora do repositório) também chamava `_closest_enemy_of`/`_bfs_path_to_adjacent` da cena e ficava em erro até o limite de quadros; atualizado para `c.controller.ai.*`.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- T1: `systems/combat/combat_ai.gd` (`CombatAI`), criado pelo controlador (`controller.ai`, `WeakRef` de volta como no `CombatEffects`). Etapas, alvo (Provocar, mais próximo visível não-imune, todos imunes → defender), terreno alto, perseguição, árvore no caminho e "recusado → passa" vieram do `combat.gd` com os mesmos textos. Na cena, `_run_ai_turn()` só faz `controller.submit(controller.ai.next_command(current_unit))`; `begin_turn()` no começo do turno; a fuga usa `controller.ai.closest_enemy_of`.
- T2: `expected_basic_damage`/`expected_attack_damage` (média `roundi((dado + 1) / 2)` + atributo → `CombatRules.resolve_damage(controller.damage_context(...))`, sem a fúria do `resolve_damage` do controlador) e `best_attack`: silêncio → básico; recurso; área soma `area_targets` (vazio não conta); alvo único só no alcance; estritamente maior que o básico; empate entre Técnicas fica com a primeira. A perseguição é pulada quando `best_attack` já dá uma Técnica. Sem `Dice` na decisão.
- **Desvio da T2:** a T2 dizia "se não estiver colado, compara com 0"; segui o AC1/AC3 (a Técnica de longe precisa vencer o dano do básico), então a comparação é sempre com o básico em `target`. Uma Técnica pior que o básico não é usada de longe: a IA se aproxima.
- T3: `_handle_move` confere e gasta o orçamento para todo movimento; `ai_reason` só escolhe o texto. A IA desconta `movement_used_this_turn` ao planejar. Itens do `deferred-work.md` marcados como resolvidos.
- T4: `test_combat_ai.gd` com 19 casos; `test_combat_actions.gd`: IA gasta o orçamento e é recusada acima dele. 224 testes passam.
- T5: hash novo da fumaça com seed (`Dice.world.seed = 777`, defendendo): **`6dbc93124bba5bb80fe9ffd2192308f3`**, 6 turnos, arena 20×10, igual nas duas rodadas — o Lobo Sombrio usa Uivo Amaldiçoado (7 e 4 de dano). `smoke_attack` (normal e `bump`), `smoke_bump`, `smoke_rolls`, `smoke_popup_end` terminam. Teste manual pedido ao usuário.

### File List

- systems/combat/combat_ai.gd (NEW)
- tests/systems/combat/test_combat_ai.gd (NEW)
- systems/combat/combat_controller.gd (UPDATE)
- scenes/combat/combat.gd (UPDATE)
- tests/systems/combat/test_combat_actions.gd (UPDATE)
- tests/scenes/combat/test_combat_damage_context.gd (UPDATE)
- _bmad-output/implementation-artifacts/deferred-work.md (UPDATE)

## Change Log

- 2026-11-29: Implementação da Story 1.9. IA em `CombatAI` (`systems/combat/`), só comandos pelo `submit()`; inimigo usa Técnica/Magia quando o dano esperado vence o básico; movimento da IA no orçamento. 20 testes novos; 224 passam; hash novo da fumaça `6dbc9312…`.
- 2026-11-29: Ajustes da revisão de código. Sem colar no alvo, a IA usa a melhor Técnica/Magia no alcance em vez de passar (decisão do usuário); área provocada só conta se atingir quem provocou; dado 0 tem média 0; perseguição não segue alvo caído; comentários atualizados. 10 testes novos (matriz arcana, anulação, alcance 0 colado, Provocar mais longe, recusa real pelo controlador, desvio longo → árvore, recurso de longe). 234 testes passam; hash da fumaça igual (`6dbc9312…`). 2 itens adiados.
