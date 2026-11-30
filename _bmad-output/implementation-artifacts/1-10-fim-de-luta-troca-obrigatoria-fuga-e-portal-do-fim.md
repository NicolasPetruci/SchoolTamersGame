---
baseline_commit: 615d5a09cfe4d8fe7492a968123fc0602b1fadd0
---

# Story 1.10: Fim de luta, troca obrigatória, fuga e Portal do Fim

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want regras claras de vitória, derrota, troca e fuga,
so that eu nunca perca por bug.

## Acceptance Criteria

1. **Resultado (FR12).** Todos os inimigos caídos ou em fuga → **vitória**. Todas as criaturas do jogador fora (a em campo caída e nenhuma substituta possível) → **derrota**. O jogador que fugiu (Fugir, ou Portal do Fim sem substituta) → **fuga**, sem vitória. Vitória é checada antes da derrota, como hoje (a mesma ação pode derrubar os dois lados). A regra fica no sistema: `CombatState.battle_outcome()` (puro) devolve `&"ongoing"`, `&"victory"`, `&"defeat"` ou `&"fled"`.
2. **Troca obrigatória (FR13, solo).** Quando a criatura em campo cai e há reserva viva e elegível, o jogador escolhe a substituta antes do próximo turno: grátis (sem ação bônus), na mesma célula e no mesmo lugar da iniciativa (`replace_player_creature`, como hoje). A regra "precisa trocar?" fica no controlador (`needs_forced_swap()`); a cena só abre a bolsa e devolve a escolha. Fora do solo, nada muda (PvP fica para o Epic 8).
3. **Fuga (FR7).** A ação Fugir vira handler do controlador (`&"flee"`): 1d20 > `BalanceConfig.flee_threshold` (10) ou 20 natural foge; 1 natural dá ao inimigo mais próximo um ataque garantido (`guaranteed_counter_attack`); senão falha. Mesmos textos, mesmo `roll_made`, mesma ordem de `Dice`. A fuga do jogador encerra a luta como fuga, sem troca obrigatória.
4. **Portal do Fim (FR14).** A criatura que sai pelo Portal do Fim fica fora até o fim da luta: não volta por troca obrigatória nem voluntária (`replace_player_creature` recusa), mesmo com vida. O estado fica no `CombatState` (`creatures_out`), não no `CreatureData`.
5. **Passar a vez.** O handler `&"pass"` também vai para o controlador; a cena não registra mais nenhum handler de regra.
6. **Mesmo jogo.** Mesmos textos de log e mesma ordem de `Dice`: o hash da fumaça (`6dbc93124bba5bb80fe9ffd2192308f3`) continua igual; `smoke_attack` (normal e `bump`), `smoke_bump`, `smoke_rolls`, `smoke_popup_end` terminam iguais.
7. **Testes.** gdUnit4: `battle_outcome` (vitória por queda, vitória por fuga do inimigo, derrota, fuga do jogador, os dois lados caídos → vitória, luta seguindo); troca obrigatória (pedida com reserva viva; não pedida sem reserva, com o jogador fugindo, com os inimigos fora ou em rede; a escolha é grátis, mesma célula e mesmo lugar na iniciativa); fuga com seed (sucesso, 20 natural, falha, 1 natural com ataque garantido); Portal do Fim (a criatura que saiu não volta por troca obrigatória nem voluntária; sem outra reserva, a luta acaba como fuga).

## Tasks / Subtasks

- [x] **T1. Resultado no `CombatState`** (AC: 1)
  - [x] `battle_outcome() -> StringName` em `systems/combat/combat_state.gd`, com a regra de `_check_victory` (vitória antes de derrota; jogador "não vivo" com `has_fled` → `&"fled"`; senão `&"defeat"`). Puro: não loga, não emite.
  - [x] Na cena, `_check_victory()` usa `battle_outcome()` e mantém o resto (texto "Vitoria!" / "Voce saiu da luta." / "Voce perdeu a luta...", `outcome`, XP, limpeza do painel, `_broadcast_state_to_client`, `finished.emit`).
- [x] **T2. Troca obrigatória no controlador** (AC: 2, 4)
  - [x] `CombatState`: `player_fled: bool` (hoje `_player_chose_flee` na cena) e `creatures_out: Dictionary` (CreatureData → true).
  - [x] `CombatController.needs_forced_swap() -> bool` com a regra de `_needs_forced_swap` (solo, jogador não fugiu, unidade do jogador fora, algum inimigo vivo) e uma reserva elegível (`eligible_bench_creature()`: viva e fora de `creatures_out`).
  - [x] `replace_player_creature` recusa criatura em `creatures_out`.
  - [x] `deal_damage`, no ramo em que o Portal do Fim escapa: se a unidade é do time do jogador, marcar `state.creatures_out[target.creature] = true` antes do `has_fled` (texto e rolagem iguais).
  - [x] Na cena: `_turn_gate` chama `controller.needs_forced_swap()`; `_needs_forced_swap`/`_player_chose_flee` saem; `_open_forced_swap_bag`/`_on_forced_swap_chosen` ficam (UI). `_first_living_creature` (escolha da criatura inicial) fica.
- [x] **T3. Fugir e passar no controlador** (AC: 3, 5)
  - [x] `_handle_flee` no controlador com o corpo de `_try_flee` (mesmo `roll_made`, mesmos textos); no 1 natural, `guaranteed_counter_attack(ai.closest_enemy_of(unit), unit)`; sucesso do jogador marca `state.player_fled = true`. Termina com `end_turn()`.
  - [x] `_handle_pass` → `end_turn()`. Registrar os dois no `_init`; tirar os `register_handler` da cena (`flee`, `pass`) e `_try_flee`.
  - [x] `start_combat`/reset da cena: zerar `state.player_fled` e `state.creatures_out` (hoje `_player_chose_flee = false` ~365).
- [x] **T4. Testes** (AC: 7)
  - [x] `tests/systems/combat/test_combat_end.gd`: estado montado à mão (como `test_combat_actions.gd`); `battle_outcome` (6 casos); `needs_forced_swap` (pedida e os 4 "não"); troca grátis (`player_bonus_actions_remaining` igual, mesma `grid_pos`, mesmo `turn_order`); fuga por seed (`_seed_for` com natural > 10, 20, ≤ 10, 1) pelo `submit(&"flee")`, conferindo `has_fled`, `player_fled`, log e o ataque garantido; Portal do Fim (escape com seed > `escape_dc` → `creatures_out`; `replace_player_creature` recusa; `needs_forced_swap` falso sem outra reserva; `battle_outcome == &"fled"`).
  - [x] Ajustar testes que dependem da cena para `flee`/`pass` (o teste de 1.9 que registra `&"pass"` à mão deixa de precisar).
  - [x] Suíte inteira verde.
- [x] **T5. Regressão** (AC: 6)
  - [x] Fumaças (hash `6dbc9312…` igual). Atualizar o item adiado "Criatura que saiu pelo Portal do Fim pode voltar por troca voluntária" no `deferred-work.md` (resolvido).
  - [x] Pedir ao usuário: tecla C, (a) deixar a criatura cair com reserva e escolher a substituta, (b) Fugir até conseguir, (c) se der, ver uma vitória e uma derrota.

### Review Findings

- [x] [Review][Decision] Fuga ou derrota quando uma criatura saiu viva pelo Portal — **Decidido: olhar o time todo.** hoje depende da ordem: A sai pelo Portal, B entra e cai (só A no banco) → derrota (desmaio, `main.gd:_faint`), embora A tenha saído viva; A cai, B sai pelo Portal → fuga. E `battle_outcome()` devolve `defeat` mesmo com substituta elegível no banco (o `_turn_gate` checa a troca antes, então o jogo final está certo, mas a função não é a regra completa do AC1). Implementado: `battle_outcome` devolve `ongoing` com substituta elegível no banco (solo), `fled` se alguém saiu vivo (Fugir, ou qualquer criatura em `creatures_out`), senão `defeat`. Elegibilidade passou para o `CombatState` (o controlador delega).
- [x] [Review][Patch] A bolsa oferece "Trocar por X" para a criatura que saiu pelo Portal; o clique não faz nada (troca obrigatória) ou fecha a bolsa sem aviso (voluntária) [scenes/bag_ui/bag_ui.gd:240, systems/combat/combat_controller.gd:_handle_swap]
- [x] [Review][Patch] Testes antigos ainda registram um `pass` próprio, por cima do handler real do controlador [tests/systems/combat/test_combat_controller.gd:39, test_combat_rolls.gd:100, test_combat_terrain.gd:42]
- [x] [Review][Patch] Testes do fim de luta fracos: limiar da fuga fixo em 10 (ler `BalanceConfig`); 20 natural e falha sem conferir `player_fled`; registro da fuga sem `outcome`; Portal do inimigo sem conferir `has_fled` (passa se ele morrer); troca voluntária da que saiu sem conferir a recusa; falta banco só com criaturas caídas [tests/systems/combat/test_combat_end.gd]
- [x] [Review][Patch] Comentários velhos: "Handler de transição que sobrou: fugir" na cena; comentário do Portal no `deal_damage` fala em "banco vivo" [scenes/combat/combat.gd:975, systems/combat/combat_controller.gd]
- [x] [Review][Defer] A criatura que saiu pelo Portal ainda divide o XP da vitória (`player_creatures_used`) — junto com o item adiado do XP dividido com criaturas caídas [scenes/combat/combat.gd:_apply_victory_xp] — deferred, pre-existing
- [x] [Review][Defer] Coop em rede: um jogador foge e o outro cai depois → os dois recebem fuga (qualquer unidade do time com `has_fled`) [systems/combat/combat_state.gd:battle_outcome] — deferred, pre-existing

## Dev Notes

### Escopo

- Tirar do `combat.gd` as **regras** do fim de luta, da troca obrigatória, da fuga e do passar. A cena fica com a UI: abrir a bolsa da troca, os textos de fim, XP, `finished`, rede.
- **Fora:** XP dividida entre criaturas que caíram (item adiado; regra de progressão, Epic 3), troca obrigatória no PvP (Epic 8), IA fugindo (não existe hoje), banner/tela de fim (UX posterior).

### Estado atual (lido no código)

- `scenes/combat/combat.gd`:
  - `outcome: Outcome { VITORIA, FUGA, DERROTA }` e `signal finished(victory: bool)` (~5–12): `main.gd:_on_combat_finished` lê `outcome` (fuga = monstro em recarga; derrota = desmaio + recarga). **Manter.**
  - `_player_chose_flee` (~223) e `_awaiting_forced_swap` (~227); zerados em ~365.
  - `_turn_gate` (~906): pausa enquanto a bolsa obrigatória está aberta; `_needs_forced_swap()` → `_open_forced_swap_bag()` → `GATE_PAUSE`; `_check_victory()` → `GATE_FINISHED`.
  - `_check_victory` (~1139): vitória primeiro (inimigo fugindo pelo Portal conta como vitória, com XP); depois derrota/fuga (`has_fled` em alguma unidade do jogador → FUGA).
  - `_needs_forced_swap` (~1615): só `local`, não fugiu, unidade do jogador fora, inimigo vivo, `_first_living_creature(player_bench) != null`.
  - `_open_forced_swap_bag`/`_on_forced_swap_chosen` (~1634–1670): bolsa `forced_swap = true`; a escolha chama `controller.replace_player_creature`; inválida mantém a bolsa aberta; depois `controller.start_next_turn()`.
  - `_try_flee` (~1842): `Dice.roll(20)`; `roll_made` com `kind = &"flee"`; 1 → contra-ataque garantido do inimigo mais próximo; 20 ou > limiar → `has_fled` (+ `_player_chose_flee` se jogador); senão falha; `_end_action()`.
  - `_connect_controller` (~975–979): `turn_gate = _turn_gate`, `register_handler(&"flee", ...)`, `register_handler(&"pass", ...)`.
- `systems/combat/combat_controller.gd`:
  - `start_next_turn` (~190): chama `turn_gate` no começo de cada volta do laço (também depois de perder o turno por veneno/atordoamento).
  - `deal_damage` (~874): Portal do Fim → `Dice.roll(20) > escape_dc` → `has_fled = true`, log, `return 0`.
  - `replace_player_creature` (~709): troca com o banco, `reset_battle_state()` (zera `has_fled`), marca `player_creatures_used`. **Bug do FR14:** a criatura que escapou vai viva para o banco e pode voltar.
  - `_handle_swap` (~693): troca voluntária (solo, ação bônus).
- `CombatUnit.is_alive()` = `creature.is_alive() and not has_fled`.
- `BalanceConfig.flee_threshold = 10` (`data/balance/balance.tres`).

### Regra de ouro

- Mesma ordem de `Dice` e mesmos textos: a rolagem da fuga e a do Portal do Fim continuam no mesmo lugar. O hash `6dbc9312…` confere.
- A mudança de regra é só a do FR14 (Portal do Fim definitivo); ela não aparece na fumaça com seed.

### Arquivos

- **NEW:** `tests/systems/combat/test_combat_end.gd`.
- **UPDATE:** `systems/combat/combat_state.gd`, `systems/combat/combat_controller.gd`, `scenes/combat/combat.gd`, `tests/systems/combat/test_combat_ai.gd` (handler `pass` à mão), `_bmad-output/implementation-artifacts/deferred-work.md`.

### Testing standards

- gdUnit4; `CombatState` + `CombatController` montados à mão; `CreatureData.new()`, `Stat.new(n)`; `PassiveTraitData` com `kind = PORTAL_DO_FIM` e `escape_dc`; `_seed_for`/`_seed_for_natural` das histórias anteriores (o seed deixa o `Dice` no ponto certo).
- `state.network_mode` para o caso de rede; `state.player_bench`/`player_unit()`.
- Lambdas copiam locais simples (Array/Dictionary). `--headless --editor --quit` se surgir `class_name` novo.

### Previous Story Intelligence (Stories 1.4–1.9)

- Controlador: handlers terminam com `end_turn()` (na resolução, só marca); `turn_ready(unit, first)`; `turn_gate` pausa/encerra; `_say`/`_changed`; `CombatController.command(type, actor, extra)`.
- `CombatAI` (1.9) já tem `closest_enemy_of`; o `CombatEffects` (1.8) e o `CombatAI` guardam o controlador por `WeakRef`.
- `deal_damage` devolve o dano aplicado (0 no escape do Portal) desde a 1.8.
- Fumaças: `c._request(...)`; os scripts em `smoke/` (fora do repositório) usam funções da cena — conferir se algum chama `_try_flee`/`_check_victory`/`_needs_forced_swap` e atualizar.
- `systems/` não importa `scenes/`; nada de `Array.shuffle()`; scripts de edição em arquivo; `PYTHONIOENCODING=utf-8`.

### Git intelligence

- `5cdeb81` revisão 1.9, `3128936` Story 1.9 (`CombatAI`), `92ae1b7` criação da 1.9.

### Project Context Rules

- Toda ação é um comando `Dictionary` pelo `submit()`; a view só lê o estado e envia comandos (project-context, D2).
- Estado de combate no `CombatState`/`CombatUnit`, nunca no `CreatureData` (o "fora pelo Portal" é estado da luta).
- Interpretações provisórias do autor (Portal do Fim no solo = sair de campo; com banco vivo abre a troca): não "corrigir" sem confirmar.
- GDScript tipado, `class_name` em inglês, comentários `##` em português. Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.10] (FR7, FR12, FR13, FR14)
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Combat Architecture (D2)]
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] (Portal do Fim e troca voluntária)
- [Source: _bmad-output/implementation-artifacts/1-9-ia-que-usa-tecnicas-magias-e-terreno.md#Review Findings]

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Sem falhas: a suíte passou na primeira rodada depois da mudança (256 testes).

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- T1: `CombatState.battle_outcome()` (puro) com a regra do `_check_victory` (vitória antes da derrota; jogador fora com `has_fled` → `fled`). A cena usa o resultado e mantém textos, `outcome`, XP, painel, rede e `finished`.
- T2: `CombatState.player_fled` e `creatures_out`; `CombatController.needs_forced_swap()`, `eligible_bench_creature()` e `is_eligible_substitute()`; `replace_player_creature` recusa quem saiu pelo Portal; `deal_damage` marca a criatura do jogador em `creatures_out` no escape (mesmo texto e rolagem). A cena só abre a bolsa (`_turn_gate` → `controller.needs_forced_swap()`); `_needs_forced_swap` e `_player_chose_flee` saíram. `_first_living_creature` (criatura inicial) ficou.
- T3: `_handle_flee` e `_handle_pass` no controlador (registrados no `_init`), com os textos e o `roll_made` de antes; o 1 natural usa `ai.closest_enemy_of`. A cena não registra mais handler; `_try_flee` e `_end_action` (sem uso) saíram. O reset do `start_combat` zera `player_fled`/`creatures_out`.
- T4: `test_combat_end.gd` com 22 casos (6 de resultado, 6 de troca obrigatória, 6 de fuga/passar, 4 de Portal do Fim); o teste da 1.9 não registra mais `pass` à mão. 256 testes passam.
- T5: fumaças — hash `6dbc93124bba5bb80fe9ffd2192308f3` (6 turnos, arena 20×10) duas vezes; `smoke_attack` (normal e `bump`), `smoke_bump`, `smoke_rolls`, `smoke_popup_end` terminam. Item do Portal no `deferred-work.md` marcado como resolvido. Teste manual pedido ao usuário.

### File List

- tests/systems/combat/test_combat_end.gd (NEW)
- systems/combat/combat_state.gd (UPDATE)
- systems/combat/combat_controller.gd (UPDATE)
- scenes/combat/combat.gd (UPDATE)
- tests/systems/combat/test_combat_ai.gd (UPDATE)
- _bmad-output/implementation-artifacts/deferred-work.md (UPDATE)

## Change Log

- 2026-11-29: Implementação da Story 1.10. Resultado da luta no `CombatState`, troca obrigatória, Fugir e passar no `CombatController`; a criatura que sai pelo Portal do Fim fica fora até o fim (FR14). 22 testes novos; 256 passam; hash da fumaça igual.
- 2026-11-30: Ajustes da revisão de código. Resultado olha o time todo (decisão do usuário): substituta elegível mantém a luta; quem saiu vivo pelo Portal vira fuga, nunca desmaio. A bolsa marca "[fora da luta]" e não oferece troca para quem saiu pelo Portal; a troca voluntária recusada explica no log. Testes antigos usam o `pass` do controlador; testes do fim de luta lendo o limiar do `BalanceConfig` e conferindo `player_fled`, `has_fled` e a recusa; 3 casos novos. 259 testes passam; hash da fumaça igual. 2 itens adiados.
