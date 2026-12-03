---
baseline_commit: bac485b9da0db4aa4b9eed97efe8cfe9978cdf67
---

# Story 1.4: Estado e controlador de combate por comandos

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want o combate rodando pelo novo controlador sem perder nada do que já funciona,
so that ele fique estável e pronto para o aluno e para a rede.

## Acceptance Criteria

1. **Comandos.** Existem `CombatState`, `CombatController` e `CombatEvents` em `systems/combat/`. Toda ação do jogador local, da IA e do cliente remoto vira um comando `Dictionary` passado por `CombatController.submit()`. Nenhuma ação é executada chamando a função da ação direto (hoje: `_use_basic_attack`, `_use_attack`, `_try_flee`…).
2. **A view não aplica regra do ataque básico.** Acerto, dano, contra-ataque garantido, Garras do Fim e a queda da unidade do ataque básico rodam no `CombatController` (com `CombatRules`). As outras ações continuam no `combat.gd` como *handlers* de transição registrados no controlador, até as Stories 1.5, 1.7, 1.8 e 1.10 (ver Dev Notes).
3. **Fases.** O controlador segue `TURN_START → AWAITING_COMMAND → RESOLVING → (AWAITING_COMMAND | TURN_END) → TURN_START …` e `FINISHED`, com transições inválidas barradas por `assert`. A tabela de transições é testável.
4. **Mesmo jogo.** O combate de debug e um encontro no overworld, no modo solo, dão o mesmo resultado do protótipo: a fumaça com seed fixo (`smoke_seed.gd`, `Dice.world.seed = 777`, defendendo) dá o **mesmo hash** de hoje (`862de3af90f42fcbcaab8ce288d92e2c`, 14 turnos), e a fumaça atacando (`smoke_attack.gd`) termina igual.
5. **Eventos.** `CombatEvents` emite `turn_started`, `attack_missed`, `hit_landed`, `technique_used` e `unit_fell`, com `ctx: Dictionary`, nos momentos certos (ver Dev Notes).
6. **Rede.** O host recebe o pedido do cliente e o passa por `submit()` com o mesmo dono/vez checado de hoje; o cliente nunca resolve comando. Host/cliente continuam funcionando como hoje (não há teste automático de rede; não quebrar o caminho).
7. **Testes.** Testes gdUnit4 do controlador (fases, `submit` recusando ator errado e fase errada, ataque básico com seed fixo, eventos, fila sem recursão, esquivas renovadas por rodada).

## Tasks / Subtasks

- [x] **T1. Mover `CombatUnit` para `systems/combat/`** (AC: 1)
  - [x] `git mv scenes/combat/combat_unit.gd systems/combat/combat_unit.gd` (e o `.uid`). Regra de arquitetura: `systems/` nunca importa `scenes/`, e o estado vai referenciar unidades. Só há referência por `class_name` (`bag_ui.gd`, testes), então nada mais muda.
- [x] **T2. `CombatEvents`** (AC: 5)
  - [x] `systems/combat/combat_events.gd`, `class_name CombatEvents extends RefCounted`, uma instância por combate (não é autoload).
  - [x] Sinais: `turn_started(ctx)`, `attack_missed(ctx)`, `hit_landed(ctx)`, `technique_used(ctx)`, `unit_fell(ctx)`, `message_logged(text: String)`, `command_resolved(command: Dictionary)`.
  - [x] `message_logged` existe para o controlador pedir uma linha de log sem conhecer a UI (o texto é o mesmo de hoje; a chave de tradução vem depois).
- [x] **T3. `CombatState`** (AC: 1, 4)
  - [x] `systems/combat/combat_state.gd`, `class_name CombatState extends RefCounted`, com o estado de regra que hoje está solto no `combat.gd`: `units`, `turn_order`, `turn_index`, `current_unit`, `round_number`, `movement_used_this_turn`, `turn_start_pos`, `player_bonus_actions_remaining`, `grid_size`, `valid_cells`, `terrain_heights`, `terrain_obstacles`, `trees`, `network_mode`.
  - [x] Funções de leitura puras que o controlador precisa: `height_at(pos)`, `grid_distance(a, b)` (Chebyshev, igual a `_grid_distance`), `unit_at(pos)`, `has_height_advantage(attacker, target)`, `index_of(unit)`.
  - [x] **Sem renomear o `combat.gd` inteiro:** as variáveis do `combat.gd` viram propriedades que leem/escrevem no `state` (`var units: Array[CombatUnit]: get: return state.units` …). Assim as ~3.500 linhas continuam compilando sem trocar cada uso. `start_combat` cria um `CombatState` novo por luta.
  - [x] Não mover para o estado o que é só de tela: `pending_mode`, câmera, células da UI, `log_lines`.
- [x] **T4. `CombatController`** (AC: 1, 2, 3, 5)
  - [x] `systems/combat/combat_controller.gd`, `class_name CombatController extends RefCounted`; recebe `state` e `events` no `_init`.
  - [x] `enum Phase { TURN_START, AWAITING_COMMAND, RESOLVING, TURN_END, FINISHED }` (o `REACTION_WINDOW` chega no Epic 4; não criar agora), `const ALLOWED := {…}`, `static func can_transition(from, to) -> bool` (testável) e `_set_phase(next)` com `assert(can_transition(...))` e sinal `phase_changed`.
  - [x] `submit(command: Dictionary) -> bool`: recusa (devolve `false`, `Log.warn("combat", …)`) se a fase não é `AWAITING_COMMAND`, se `command.actor` não é o índice da `current_unit` ou se o tipo não tem handler. Senão **enfileira**; se não está processando, drena a fila em laço (ver "Fila sem recursão").
  - [x] Formato do comando (arquitetura D2): `{type: StringName, actor: int, cell: Vector2i, attack_index: int, ...}`. `actor` = índice em `state.units` (serializável). Tipos: `&"basic_attack"`, `&"technique"`, `&"area_attack"`, `&"ability"`, `&"defend"`, `&"flee"`, `&"pass"`, `&"move"`, `&"undo_move"`, `&"attack_tree"`, `&"use_item"`, `&"swap"`.
  - [x] `register_handler(type: StringName, handler: Callable, ends_turn: bool)` — os handlers de transição do `combat.gd` (T6). O `basic_attack` é do próprio controlador.
  - [x] Depois de cada comando: `command_resolved`; se `ends_turn` → `TURN_END` → fim de turno → próximo `TURN_START`; senão → `AWAITING_COMMAND` (movimento e bolsa não encerram o turno).
  - [x] Fluxo de turno no controlador: `start_next_turn()` e `end_turn()` com a lógica de hoje de `_start_next_turn`/`_end_action`/`_start_new_round` (avanço do índice, nova rodada com `dodges_remaining = effective_max_dodges()`, regeneração, veneno, atordoamento, tiques de fim de turno). O que é de tela ou de outra história sai por sinal/gancho que o `combat.gd` liga: pedir menu do jogador, pedir turno da IA, mensagem de espera, troca obrigatória, checagem de vitória, reverter Guarda/efeito expirado (`_revert_expired_guard`, `_revert_expired_negative_effect` seguem no `combat.gd` até a 1.8).
- [x] **T5. Ataque básico no controlador** (AC: 2, 4, 5)
  - [x] Mover para o controlador, sem mudar regra nem texto de log: `_use_basic_attack`, `_resolve_attack_hit` (com os atalhos de Cegueira/Ilusório/Flutuar e o Abençoar), `_guaranteed_counter_attack`, `_on_basic_attack_hit` (Garras do Fim), `_get_basic_attack_attribute_value`, `_resolve_damage` + `_damage_context` + `_format_damage_steps` e auxiliares (`_count_matching_defenses`, `_get_vulnerability_multiplier`, `_has_specific_defense`, `_reforco_kind`, `_defense_kind`, `_creature_types_label`, `_get_passive_kind`, `_refund_all_energy`), e `_deal_damage` (Ressurreição, Sobrevida, Portal do Fim).
  - [x] `deal_damage` fica **público** no controlador: as ações que ainda estão no `combat.gd` (Técnica, área, veneno, queda de árvore, reflexo, efeitos) passam a chamar `controller.deal_damage(...)`. `_deal_damage` do `combat.gd` some.
  - [x] Os `_log(...)` viram `events.message_logged.emit(...)` com o mesmo texto; o `combat.gd` escuta e chama o `_log` dele. Os `_refresh_grid_ui()` do meio da resolução viram um sinal `state_changed` (ou o `combat.gd` atualiza em `command_resolved` e `message_logged`). **A ordem das linhas de log tem que ficar idêntica** (é o que o hash da fumaça confere).
  - [x] Eventos: `attack_missed {attacker, target, natural, kind: &"basic"}` quando erra; `hit_landed {attacker, target, damage, critical, kind}` quando acerta (inclusive contra-ataque garantido, `kind: &"counter"`); `unit_fell {unit, by}` quando a vida chega a 0 em `deal_damage` (não quando foge pelo Portal do Fim); `turn_started {unit, round}` no começo do turno. `technique_used {attacker, attack, targets}` é emitido pelo handler de Técnica/área do `combat.gd` (ainda de transição).
- [x] **T6. `combat.gd` passa a ser só view + handlers de transição** (AC: 1, 2, 6)
  - [x] Clique/menu do jogador montam comandos e chamam `controller.submit` (ataque básico, Técnica, área confirmada, habilidade, defender, fugir, passar, mover, desfazer, árvore, item, troca).
  - [x] Registrar como handlers de transição (nomes atuais, sem mexer na regra): `_use_attack`, `_use_area_attack`, `_use_special_ability`, `_use_defend`, `_try_flee`, movimento e desfazer (hoje inline no `_on_cell_pressed` e no `rpc_request_action`), `_attack_tree`, uso de item e troca da bolsa (esses dois **não** encerram o turno; usam ação bônus como hoje).
  - [x] IA: `_run_ai_turn` decide e **envia comandos** (`move`, `attack_tree`, `basic_attack`, `defend`, `pass`) em vez de chamar as funções. A lógica de escolha não muda (Story 1.9).
  - [x] Rede: no cliente, a view manda o comando ao host (o `_send_remote_action` de hoje, convertendo `Vector2i` em `[x, y]` e o `type` em `String`). No host, `rpc_request_action` mantém a checagem de dono/vez e chama `controller.submit` com o comando convertido. O cliente não tem controlador resolvendo nada; ele continua aplicando `rpc_apply_state`.
  - [x] Remover os `if network_mode == "client": _send_remote_action(...)` de dentro das funções de ação: essa decisão passa a ser da view, antes do `submit`.
- [x] **T7. Testes** (AC: 7)
  - [x] `tests/systems/combat/test_combat_controller.gd`, montando `CombatState` com `CombatUnit`s (sem cena; dar vida com `Stat.new(10)`, como em `test_combat_damage_context.gd`):
    - `can_transition` para cada par válido e alguns inválidos (ex.: `AWAITING_COMMAND → TURN_START`, `FINISHED → *`);
    - `submit` recusa ator que não é o da vez, fase errada e tipo desconhecido;
    - ataque básico com `Dice.set_seed(n)`: acerto/erro e dano batem com `CombatRules` para a mesma sequência; `hit_landed`/`attack_missed` emitidos com o `ctx` certo; `unit_fell` quando zera a vida;
    - fila: um handler que faz `submit` de dentro (como a IA encadeando turnos) não recursa — o segundo comando roda depois do primeiro terminar;
    - nova rodada renova `dodges_remaining` (item adiado da revisão 1.2);
    - `turn_started` emitido com `round` certo.
  - [x] Atualizar `tests/scenes/combat/test_combat_damage_context.gd` (as funções foram para o controlador) e manter `test_combat_seed.gd` verde.
  - [x] Suíte inteira verde.
- [x] **T8. Regressão** (AC: 4, 6)
  - [x] `smoke_seed.gd` duas vezes: hash **igual a `862de3af90f42fcbcaab8ce288d92e2c`** (14 turnos). Se mudar, a ordem de rolagens ou de log mudou: corrigir antes de seguir.
  - [x] `smoke_attack.gd` (debug e `-- bump`) e `smoke_bump.gd`: terminam sem erro, mesmas notas de dano.
  - [x] Pedir ao usuário: combate de debug (tecla C) usando mover, desfazer, ataque, Técnica, área, bolsa, defender e fugir; e, se possível, uma partida host/cliente na mesma máquina.

### Review Findings

- [x] [Review][Patch] IA pode travar o jogo num laço: se o `basic_attack` final é recusado (alvo não está na célula, ex.: duas unidades na mesma célula depois de um empurrão), o turno não acaba e a IA reenvia o mesmo comando para sempre; a IA precisa passar o turno quando a última etapa volta [scenes/combat/combat.gd:_run_ai_turn]
- [x] [Review][Patch] `technique_used` nunca é emitido, e Técnica/área não emitem `hit_landed`/`attack_missed` (AC5) [scenes/combat/combat.gd:_use_attack, _use_area_attack]
- [x] [Review][Patch] `unit_fell` sem a chave `by` (T5): `deal_damage` não recebe a fonte [systems/combat/combat_controller.gd:deal_damage]
- [x] [Review][Patch] `command_resolved` sai depois que o próximo turno já começou (o handler chama `end_turn` no meio): adiar o fim de turno pedido durante a resolução para depois do `command_resolved` [systems/combat/combat_controller.gd:_execute]
- [x] [Review][Patch] Ataque básico na própria célula: o clique é aceito, o controlador recusa e o jogador fica sem retorno; e um comando recusado no turno do jogador não refaz o menu [scenes/combat/combat.gd:_on_cell_pressed, _on_turn_ready]
- [x] [Review][Patch] Cliente mostra "Bolsa (0/N)": `CombatState.player_bonus_actions_remaining` nasce 0 [systems/combat/combat_state.gd]
- [x] [Review][Patch] Rede: handler `attack_tree` lê `cmd.cell` sem padrão e o host aceita `attack_tree` do cliente (MP não tem terreno) [scenes/combat/combat.gd:_connect_controller, rpc_request_action]
- [x] [Review][Patch] Parâmetro `state` do `rpc_apply_state` sombreia o novo membro `state` [scenes/combat/combat.gd:rpc_apply_state]
- [x] [Review][Patch] Comando enfileirado que fica inválido é descartado sem log [systems/combat/combat_controller.gd:submit]
- [x] [Review][Patch] `_connect_controller` sem proteção contra segunda chamada (sinais duplicados se a cena for reaproveitada) [scenes/combat/combat.gd:_connect_controller]
- [x] [Review][Patch] Leituras duplicadas na view (`_unit_at`, `_grid_distance`, `_get_height`, altura) além das do `CombatState`: delegar ao estado [scenes/combat/combat.gd]
- [x] [Review][Patch] Testes: ataque básico com seed cobre só um ramo; faltam os 3 ramos (1, 20, normal) com dano conferido pelo `CombatRules`, `unit_fell.by`, morte por veneno seguindo para o próximo, pausa/retomada do portão e a nova ordem do `command_resolved` [tests/systems/combat/test_combat_controller.gd]
- [x] [Review][Patch] Registrar no Dev Agent Record os desvios que faltaram: transição `TURN_START → TURN_END` (turno perdido) e `CombatState` criado uma vez por cena (o `main.gd` cria uma cena por luta) [story]
- [x] [Review][Defer] Movimento da IA (`ai_reason`) pula a validação de célula/orçamento, como no protótipo [scenes/combat/combat.gd:_handle_move] — deferred, movimento vai para o controlador na Story 1.5
- [x] [Review][Defer] Host e cliente em versões diferentes: ações desconhecidas são ignoradas só com aviso no log [scenes/combat/combat.gd:rpc_request_action] — deferred, checagem de versão no lobby (Epic 8)

## Dev Notes

### Escopo (o que é e o que não é)

- É a troca do "motor" do combate por comandos, mantendo o jogo igual. A regra que **sai** do `combat.gd` nesta história é a do ataque básico e o dano/queda (`deal_damage`), porque ela é o caminho comum de todas as ações e é o que os eventos do aluno (Epic 4) vão escutar.
- **Fica para depois** (handlers de transição registrados no controlador):
  - Técnica/Magia, área, habilidade, defender, bolsa, movimento e câmera → **Story 1.5**;
  - arena e terreno (`_attack_tree`, `_fell_tree`, geração) → **Story 1.7**;
  - efeitos, Guardas e controles (`_apply_*`, `_revert_*`) → **Story 1.8**;
  - IA como módulo `CombatAI` → **Story 1.9**;
  - fim de luta, troca obrigatória, fuga e Portal do Fim → **Story 1.10**.
- **Não** criar `ReactionSystem`, `REACTION_WINDOW`, `CombatView` separado nem `CombatNetBridge` (Epics 4 e 8). O `combat.gd` continua sendo a cena; ele só deixa de decidir a regra do básico e passa a mandar comandos.

### Estado atual (lido no código)

- `scenes/combat/combat.gd` tem 3.512 linhas: estado (`units`, `turn_order`, `turn_index`, `current_unit`, `round_number`, `movement_used_this_turn`, `turn_start_pos`, terreno, `player_bonus_actions_remaining`…), UI, câmera, IA, rede e todas as regras.
- **Fluxo de turno hoje (recursivo):** `_start_next_turn` (~1116) → troca obrigatória/vitória → avança índice → `_start_new_round` (renova esquivas) → regeneração/veneno/atordoamento → log "--- Turno de X ---" → menu do jogador **ou** `_run_ai_turn`. Toda ação termina em `_end_action` (~3219: tiques de fim de turno + reverter Guardas/efeitos) → `_start_next_turn`. Como a IA age dentro do `_start_next_turn`, uma sequência de turnos da IA é uma recursão de chamadas.
- **Rede hoje:** `_send_remote_action({"kind": ..., "pos": [x, y], "attack_index": i})` no cliente; `rpc_request_action` (~1228) no host checa `_get_owner_peer_id(current_unit) == remote_sender` e chama as mesmas funções do solo; depois o host transmite o estado (`_broadcast_state_to_client`). O dicionário de hoje já é quase um comando: mapear `kind` → `type`.
- **Ataque básico hoje:** `_use_basic_attack` (~2244): 1 natural → contra-ataque garantido; 20 → crítico garantido; senão `_resolve_attack_hit` → `_resolve_damage` → `_deal_damage` → `_on_basic_attack_hit`. Tudo já usa `CombatRules` (Stories 1.2 e 1.3).

### Fila sem recursão (importante)

`submit` enfileira. Se o controlador já está drenando a fila, só enfileira e volta. O laço de drenagem resolve um comando por vez; o fim de turno e o começo do próximo turno acontecem dentro do laço, e se o próximo turno é da IA ela faz `submit` (que só enfileira). Resultado: mesma ordem de ações e rolagens de hoje, sem pilha crescendo a cada turno da IA. **Não** usar `call_deferred` para isso (muda o tempo das coisas e quebra a fumaça por frames).

### Regra de ouro: mesmo jogo

- Mesma quantidade e ordem de `Dice.*` e de linhas de log. O hash da fumaça (`862de3af…`) é o oráculo: ele cobre a ordem do log em cada turno do jogador.
- Não mudar texto de log nem regra. Não "melhorar" a IA.
- Solo, host e cliente: o cliente não resolve comando; o host valida dono e vez antes do `submit` como hoje.

### Arquivos

- **NEW:** `systems/combat/combat_events.gd`, `systems/combat/combat_state.gd`, `systems/combat/combat_controller.gd`, `tests/systems/combat/test_combat_controller.gd`.
- **MOVE:** `scenes/combat/combat_unit.gd` → `systems/combat/combat_unit.gd`.
- **UPDATE:** `scenes/combat/combat.gd` (grande), `tests/scenes/combat/test_combat_damage_context.gd`.

### Testing standards

- gdUnit4; `before_test` com `Dice.set_seed(1)`; `CombatUnit` com `creature = CreatureData.new()` e `vida = Stat.new(10)`.
- Sinais: conectar uma lambda que guarda o `ctx` num array e conferir depois (ou `assert_signal` do gdUnit4).
- `assert` do Godot não é capturável no teste: testar `can_transition`, não o `assert`.
- Comando de teste e limpeza do `reports/` como nas histórias anteriores; `--headless --editor --quit` depois de `class_name` novo e depois do `git mv`.

### Previous Story Intelligence (Stories 1.2 e 1.3)

- `CombatRules` tem acerto, críticos, altura, iniciativa e `resolve_damage` (dano com `steps` para log/tela). `_resolve_damage` no `combat.gd` monta o contexto e aplica a fúria do Rei do Fim — **mover junto**, sem mudar.
- IA: `_closest_enemy_of(unit, skip_immune)` pula alvo imune; se todos forem imunes, ela defende (revisão 1.3). Manter.
- `Dice.begin_combat(forced_seed)` no `start_combat` (não no cliente). `Dice.shuffle` na arena. Overworld usa `Dice.world`.
- Fumaças em `scratchpad/smoke/`: `smoke_seed.gd` (defende; hash), `smoke_attack.gd` (ataca; `-- bump` para encontro), `smoke_bump.gd`. Todas zeram `multiplayer_peer` para rodar no solo.
- Edições grandes: escrever o script Python em arquivo no scratchpad (o heredoc do Git Bash quebrou com aspas) e rodar com `uv run python -I`. O editor Godot aberto pode travar um arquivo por um instante (OSError 22): tentar de novo.
- Revisões anteriores pegaram: comportamento escondido em trecho vizinho (ler a função inteira), texto de log mudando sem querer e testes que passam por construção. Aqui o hash da fumaça protege a ordem; os testes do controlador têm que exercitar o caminho real (`submit`), não só funções soltas.

### Git intelligence

- `e87420a` revisão 1.3, `27c3cbb` Story 1.3, `691d81a` criação da 1.3, `8cc0955` revisão 1.2, `390c3e9` Story 1.2. O `combat.gd` já foi mexido em acerto, dano, IA (alvo imune) e seed.

### Project Context Rules

- GDScript tipado; `class_name` em inglês; comentários `##` em português com o porquê.
- `systems/` nunca importa `scenes/` (por isso o `CombatUnit` muda de pasta). A cena observa o sistema por sinais e envia comandos.
- Máquina de estados explícita: enum + `match` + função de transição com `assert` (arquitetura, State Patterns).
- Comandos em `Dictionary`; eventos `snake_case` no passado com parâmetros tipados; `CombatEvents` é por combate, não global.
- `Log.<nível>("combat", …)` para avisos de comando recusado; nada em caminho quente.
- Dados só via `Dice`; dano só via `CombatRules` / `deal_damage`.
- Ao mudar combate, considerar solo, host e cliente.
- Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.4]
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Combat Architecture (D2), #Event System, #State Patterns, #Architectural Boundaries, #P1 Janela de Reação]
- [Source: _bmad-output/implementation-artifacts/1-3-dano-completo-com-fraqueza-2-e-matriz-de-tipos.md#Review Findings]
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] (esquivas por rodada sem teste → esta história)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Primeira rodada da fumaça: `assert` de transição inválida (`AWAITING_COMMAND -> TURN_END`). Causa: os scripts de fumaça chamavam `_use_defend()` direto, pulando o controlador — exatamente o que a história proíbe. As fumaças passaram a usar `combat._request(...)`.
- `smoke_seed.gd` (defendendo, `Dice.world.seed = 777`), duas execuções: **hash `862de3af90f42fcbcaab8ce288d92e2c`, 14 turnos — idêntico ao de antes da história.**
- `smoke_attack.gd` travou a luta na versão antiga: ela atacava de qualquer distância chamando a função direto; agora o handler confere o alcance (como o clique e a rede já conferiam). A fumaça passou a se aproximar antes de atacar. Debug e `-- bump` terminam, com as mesmas notas de dano da 1.3.
- Script de fumaça (`-s`) que cita `CombatController` no topo falha ao compilar (`Identifier not found: Log`): o script compila a classe antes dos autoloads existirem. No jogo e nos testes do gdUnit4 isso não acontece. Na fumaça, a fase é comparada pelo número.

### Completion Notes List

- **`CombatUnit`** movido para `systems/combat/` (regra: `systems/` não importa `scenes/`); referências só por `class_name`.
- **`CombatEvents`**: `turn_started`, `attack_missed`, `hit_landed`, `technique_used`, `unit_fell`, mais `message_logged`, `state_changed`, `command_resolved`.
- **`CombatState`**: estado de regra (unidades, ordem, índice, rodada, movimento, ações bônus, grade, terreno, modo de rede) e leituras puras (altura, distância, unidade na célula, vantagem de altura, modificador de acerto). No `combat.gd` as variáveis viraram propriedades que leem/escrevem no `state`, então o resto do arquivo não mudou.
- **`CombatController`**: `Phase` + `ALLOWED` + `can_transition` + `_set_phase` com `assert`; `submit` com fila (comando enviado de dentro de outro espera o atual); `command()`; `register_handler`; `start_next_turn` (portão `turn_gate` para troca obrigatória/fim de luta, rodada nova com esquivas renovadas, regeneração, veneno, atordoamento, em laço em vez de recursão) e `end_turn` (tiques e sinais `guard_expired`/`negative_effect_expired`). Ataque básico, acerto, contra-ataque garantido, Garras do Fim, contexto/notas de dano e `deal_damage` (Ressurreição, Sobrevida, Portal do Fim, `unit_fell`) moram aqui, com os mesmos textos.
- **`combat.gd`**: jogador local manda comandos por `_request` (no cliente, vai ao host); `rpc_request_action` converte o pedido em comando e chama `submit` depois de checar dono/vez. Handlers de transição registrados: Técnica, área, habilidade, defender, fugir, passar, mover (jogador e IA), desfazer, árvore, item e troca. A IA virou etapas (`_ai_stage`): cada etapa envia um comando e o controlador pede a próxima depois de um comando que não encerra o turno — mesmo plano e ordem do protótipo.
- **Desvios do texto da história:** (1) os handlers de transição não recebem `ends_turn`: quem encerra o turno é o próprio handler chamando `end_turn()` (algumas ações não encerram em certos casos, como recurso insuficiente); (2) a IA em etapas não estava descrita, mas foi o jeito de ter "IA envia comandos" + fila sem mudar o plano dela; (4) transição extra `TURN_START → TURN_END` para o turno perdido (atordoado ou caído por veneno); (5) `CombatState`/controlador são criados uma vez por cena, não por `start_combat` — o `main.gd` cria uma cena nova por luta, e `_connect_controller` ignora uma segunda chamada; (3) o protocolo de rede mudou de `{"kind", "pos"}` para `{"type", "cell", "attack_index"}` (host e cliente rodam a mesma versão).
- **Testes:** `test_combat_controller.gd` (17): transições válidas e inválidas, primeiro turno, `submit` recusando antes do turno/ator errado/tipo desconhecido, passar turno, comando que não encerra o turno, ataque básico com seed conferido com `CombatRules`, erro com `attack_missed` e esquiva gasta, alvo inválido sem encerrar o turno, `unit_fell`, fila sem recursão, rodada nova com esquivas e `turn_started`, portão de pausa/fim, atordoado perde o turno. `test_combat_damage_context.gd` passou a usar o controlador. Suíte: 109 casos, 0 falhas.
- **Não testado automaticamente:** host/cliente em rede. **Pendente do usuário:** combate de debug (mover, desfazer, ataque, Técnica, área, bolsa, defender, fugir) e, se possível, uma partida host/cliente na mesma máquina.

### File List

- `systems/combat/combat_unit.gd` (movido de `scenes/combat/`, + `.uid`; comentário)
- `systems/combat/combat_events.gd` (novo)
- `systems/combat/combat_state.gd` (novo)
- `systems/combat/combat_controller.gd` (novo)
- `scenes/combat/combat.gd` (modificado)
- `tests/systems/combat/test_combat_controller.gd` (novo)
- `tests/scenes/combat/test_combat_damage_context.gd` (modificado)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (modificado)
- `_bmad-output/implementation-artifacts/deferred-work.md` (modificado, revisão)

## Change Log

- 2026-11-29: Implementação da Story 1.4. Combate por comandos com `CombatState`, `CombatController` (fases, fila, fluxo de turno, ataque básico e dano) e `CombatEvents`; `combat.gd` virou view + handlers de transição; IA e rede passam pelo `submit`. Mesmo hash da fumaça de antes. 17 testes novos.
- 2026-11-29: Ajustes da revisão de código. IA passa a vez se a última etapa voltar (evita laço infinito); Técnica/área emitem `technique_used`, `hit_landed` e `attack_missed`; `unit_fell` com `by`; fim de turno pedido no handler roda depois do `command_resolved`; comando recusado refaz o menu do jogador e o ataque na própria célula não vale como alvo; ações bônus nascem com o valor do BalanceConfig; host recusa `attack_tree` em rede; `rpc_apply_state(snapshot)`; aviso para comando descartado na fila; `_connect_controller` uma vez só; leituras da view delegadas ao `CombatState`. Testes dos 3 ramos do ataque básico, `unit_fell.by`, ordem do `command_resolved`, pausa/retomada e veneno. 115 testes passam; hash da fumaça igual. 2 itens adiados.
