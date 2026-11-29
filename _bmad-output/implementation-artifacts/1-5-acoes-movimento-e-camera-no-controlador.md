# Story 1.5: Ações, movimento e câmera no controlador

Status: ready-for-dev

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want todas as ações, o movimento e a câmera funcionando pelo controlador,
so that eu jogue o combate completo como antes.

## Acceptance Criteria

1. **Ações (FR7).** Pelo `CombatController.submit()`, funcionam:
   - **encerram o turno:** ataque básico, Técnica/Magia (com custo de recurso), Área (com pré-visualização antes de confirmar) e habilidade especial (sem custo);
   - **Defender:** vale até o próximo turno da unidade;
   - **Bolsa:** usar item ou trocar de criatura gasta 1 das ações bônus da luta (`BalanceConfig.bonus_actions_per_combat`, padrão 3) e **não** encerra o turno.
2. **Regra no controlador.** A resolução de Técnica/Magia, Área, habilidade especial, Defender, item, troca, mover e desfazer sai do `combat.gd` e passa a ser handler do próprio `CombatController` (com custo, reserva de Sobremana/Sobrevigor, silêncio, alvo/alcance, reflexo e eventos). Ficam de transição só **fugir** (Story 1.10) e **atacar árvore** (Story 1.7); a aplicação dos efeitos (`_apply_effect`/`_apply_catalog_effect`) entra por um gancho até a Story 1.8.
3. **Movimento (FR8).** Distância de Chebyshev; o jogador anda até `effective_movement()` (padrão 3) por turno, em partes; mover não encerra o turno; "Desfazer" volta à célula do início do turno e devolve todo o movimento. Célula fora da arena, ocupada ou bloqueada é recusada para **qualquer** origem (jogador, rede e IA).
4. **Câmera.** Roda do mouse dá zoom de 0,6× a 3× (passo 0,12); arrastar, setas e WASD fazem pan a 480 px/s; a câmera centraliza em quem começa o turno — como no protótipo. A câmera é da cena (view), não do controlador.
5. **Mesmo jogo.** `smoke_seed.gd` dá o mesmo hash (`862de3af90f42fcbcaab8ce288d92e2c`, 14 turnos); `smoke_attack.gd` (debug e `-- bump`) e `smoke_bump.gd` terminam iguais.
6. **Testes.** gdUnit4 do controlador para cada ação: custo e recurso insuficiente, 20 natural sem custo, 1 natural com custo, área com alvos e sem alvos, silêncio, defender, item e troca com ações bônus (e sem ações bônus), mover dentro/fora do alcance, célula bloqueada/ocupada, desfazer.

## Tasks / Subtasks

- [ ] **T1. Estado que falta no `CombatState`** (AC: 1, 3)
  - [ ] Mover para o estado: `player_bench` e `player_creatures_used` (hoje `_player_creatures_used`), com propriedades-atalho no `combat.gd` como na 1.4.
  - [ ] Leituras puras novas: `is_movement_blocked(pos)` (mesma regra de `_is_movement_blocked`: fora de `valid_cells`, árvore ou árvore caída) e `area_targets(attacker, range)` (mesma regra de `_area_attack_targets`: inimigos vivos dentro do raio). A view passa a usar as duas (pré-visualização da área, destaque de movimento, IA).
- [ ] **T2. Recursos e silêncio no controlador** (AC: 1, 2)
  - [ ] Mover como `static` para o `CombatController`: `resource_stat` (`_get_resource_stat`), `reserve_guard_for`, `has_enough_resource`, `spend_resource` (reserva primeiro, depois o recurso base) e `cost_type_name` (usado no menu).
  - [ ] `static func is_silenced(unit) -> bool` com `SILENCE_NEGATIVE_KINDS` (Mudez, Inutilização). O menu continua usando para desabilitar botões; o handler de Técnica/área/habilidade **recusa** quando silenciado (hoje só o menu barrava; a rede não).
- [ ] **T3. Handlers de ação no controlador** (AC: 1, 2)
  - [ ] `technique`: mesma lógica de `_use_attack` (recurso insuficiente → log "Recursos insuficientes para X." e **não** encerra o turno; 1 natural → gasta custo, `technique_used`, `attack_missed`, contra-ataque garantido; 20 natural → crítico sem gastar custo; senão gasta, acerto/erro, dano, reflexo, efeito bônus). Validação do alvo e do alcance que hoje está em `_handle_technique`.
  - [ ] `area_attack`: mesma lógica de `_use_area_attack` (sem alvos → gasta e encerra; 1 natural → gasta e falha; 20 → todos em dobro sem gastar; um dado de dano para todos; eventos por alvo).
  - [ ] `ability`: mesma lógica de `_use_special_ability` (alcance, escala por nível, efeito pelo gancho, encerra o turno).
  - [ ] `defend`: `is_defending = true`, mesmo log, encerra o turno.
  - [ ] `move`: regra única para jogador, rede e IA (ver Dev Notes): célula válida, livre e não bloqueada; jogador e rede dentro do que sobrou do movimento; a IA mantém o texto da etapa (`ai_reason`) e **não** gasta o orçamento do jogador (como no protótipo).
  - [ ] `undo_move`: só com movimento gasto; volta a `turn_start_pos`, zera o movimento, mesmo log.
  - [ ] `use_item`: só no solo e com ação bônus; cura/efeito pelo gancho; tira 1 da pilha; gasta 1 ação bônus; **não** encerra o turno. A pilha vazia sai do inventário pela view (sinal `item_consumed(stack)`), para o `systems/` não mexer no `GameState`.
  - [ ] `swap`: só no solo, com ação bônus, criatura viva do banco; `replace_player_creature` vai para o controlador (a troca obrigatória da Story 1.10 também usa); gasta 1 ação bônus, log "Voce troca para X!", não encerra o turno.
  - [ ] `_apply_reflect_damage` e `_apply_attack_bonus_effect` vão junto (o efeito bônus pelo gancho).
- [ ] **T4. Gancho de efeitos até a 1.8** (AC: 2)
  - [ ] No controlador: `var apply_effect: Callable` e `var apply_catalog_effect: Callable`, com a mesma assinatura das funções do `combat.gd` (`_apply_effect(user_name, source_label, effect_type, magnitude, target, duration_turns)` e `_apply_catalog_effect(caster, target, kind, magnitude, duration_turns)`). O `combat.gd` liga em `_connect_controller`. A regra dos efeitos não muda nesta história.
- [ ] **T5. `combat.gd` só view** (AC: 1, 2, 4)
  - [ ] Apagar `_use_attack`, `_use_area_attack`, `_use_special_ability`, `_use_defend`, `_use_item_stack`, `_swap_active_creature`, `_undo_movement`, `_handle_move`, `_handle_technique`, `_handle_area_attack`, `_handle_ability` e os registros deles em `_connect_controller`; ficam registrados só `flee` e `attack_tree` (e `pass`).
  - [ ] O que é de tela continua na view e escuta o controlador: refazer o menu depois de mover/desfazer/bolsa (o `turn_ready(unit, false)` da 1.4 já cobre: `_on_turn_ready` refaz o menu do jogador local), o botão "Desfazer Movimentacao", a pré-visualização e confirmação da área, os textos do menu e da bolsa.
  - [ ] Câmera: sem mudança de comportamento. Extrair `static func clamp_zoom(value) -> float` (0,6–3,0) para teste; constantes ficam onde estão.
- [ ] **T6. Testes** (AC: 6)
  - [ ] `tests/systems/combat/test_combat_actions.gd` (novo; o `test_combat_controller.gd` fica para fases/fila). Montar `CombatState` com unidades, `AttackData` e recursos (`vigor`, `energia.mana`) e conferir cada ação da lista do AC6 com `Dice.set_seed` (achar o seed do ramo como em `_seed_for` da 1.4).
  - [ ] Gancho de efeitos: no teste, um `Callable` que só registra a chamada (confere que item/habilidade/efeito bônus chamam o gancho com os valores certos).
  - [ ] `clamp_zoom` nos limites.
  - [ ] Suíte inteira verde.
- [ ] **T7. Regressão** (AC: 5)
  - [ ] As três fumaças como na 1.4 (`smoke_seed.gd` duas vezes com o mesmo hash). As fumaças já usam `_request`.
  - [ ] Pedir ao usuário: tecla C e um combate usando todas as ações (mover em partes, desfazer, Técnica, área com pré-visualização e cancelar, habilidade, defender, item e troca até acabar as ações bônus, fugir) e conferir zoom e pan.

## Dev Notes

### Escopo

- Esta história esvazia os handlers de transição da 1.4: depois dela, as ações da criatura são regra do controlador. **Ficam de fora:** fugir e fim de luta (1.10), árvore e terreno (1.7), regra dos efeitos (1.8), IA como módulo (1.9), conta na tela (1.6).
- A câmera **já funciona** como o AC pede (zoom `MIN_ZOOM` 0,6, `MAX_ZOOM` 3,0, `ZOOM_STEP` 0,12, `CAMERA_PAN_SPEED` 480, foco no começo do turno em `_on_turn_ready`). A arquitetura põe câmera na `CombatView`: não mover para o controlador. Só garantir que nada quebre e testar o limite do zoom.

### Estado atual (lido no código, depois da 1.4)

- Handlers de transição em `combat.gd:_connect_controller`: `technique` (`_handle_technique` → `_use_attack`), `area_attack` (`_handle_area_attack` → `_use_area_attack`), `ability`, `defend` (`_use_defend`), `flee` (`_try_flee`), `pass`, `move` (`_handle_move`, com `ai_reason` `height`/`chase`), `undo_move` (`_undo_movement`), `attack_tree`, `use_item` (`_use_item_stack`), `swap` (`_swap_active_creature`).
- `_use_attack`/`_use_area_attack` já emitem `technique_used`, `hit_landed` e `attack_missed` e passam a fonte para `controller.deal_damage` (revisão 1.4). Recurso insuficiente faz `_show_action_menu()` e **não** encerra o turno (o `turn_ready(unit, false)` refaz o menu).
- Recursos: `_get_resource_stat` (Vigor e as 6 energias), `_reserve_guard_for` (Sobremana → Mana, Sobrevigor → Vigor), `_has_enough_resource` (recurso + reserva), `_spend_resource` (reserva primeiro).
- Bolsa: `_open_combat_bag` só no solo e com ação bônus; item gasta 1 ação bônus e refaz o menu; troca usa `_replace_player_creature` (banco, `reset_battle_state`, `_player_creatures_used`).
- Movimento do jogador: limite `effective_movement() - movement_used_this_turn`; a IA anda até 2 vezes por turno (posição elevada + aproximação) sem gastar esse limite.
- Silêncio (`SILENCE_NEGATIVE_KINDS`) hoje só desabilita botões no menu (`combat.gd:~1812, ~1853`).

### Movimento: uma regra para todos

- Todas as origens: célula em `valid_cells`, sem unidade viva e não bloqueada (`state.is_movement_blocked`). Isso fecha o item adiado da revisão 1.4 (a IA pulava a checagem).
- Jogador e rede: distância de Chebyshev até a célula ≤ movimento restante; soma em `movement_used_this_turn`.
- IA: as rotas dela já respeitam `effective_movement()` em cada passo, mas **as duas etapas somadas** podem passar do limite (protótipo). Manter assim nesta história para não mudar o jogo (o hash confere); a regra da IA é da Story 1.9.

### Regra de ouro: mesmo jogo

- Mesma ordem de `Dice.*` e de log. O hash `862de3af…` é o oráculo (a fumaça defende, então cobre o ataque básico do inimigo, turnos e rodadas); `smoke_attack.gd` cobre Técnica e contra-ataque.
- Rejeições novas (silêncio na rede, célula inválida para a IA) não acontecem nas fumaças; se o hash mudar, alguma ordem mudou.

### Arquivos

- **UPDATE:** `systems/combat/combat_controller.gd`, `systems/combat/combat_state.gd`, `systems/combat/combat_events.gd` (`item_consumed`), `scenes/combat/combat.gd`.
- **NEW:** `tests/systems/combat/test_combat_actions.gd`.

### Testing standards

- gdUnit4; unidades com `CreatureData.new()`, `vida = Stat.new(10)`; recursos com `creature.vigor`/`creature.energia.mana` (`Stat.new(n)`).
- Lambdas do GDScript copiam variáveis locais simples: para contar chamadas num `Callable` de teste, usar `Array`/`Dictionary` (aprendizado da revisão 1.4).
- `assert` de fase não é capturável: testar o caminho certo pelo `submit`.
- Comando de teste, `reports/` e cache de classes como antes.

### Previous Story Intelligence (Story 1.4)

- Padrões: comando `CombatController.command(type, actor, extra)`; `register_handler`; o handler encerra o turno com `end_turn()` (dentro da resolução só marca; roda depois do `command_resolved`); se não encerrar, o controlador emite `turn_ready(unit, false)` e a view do jogador local refaz o menu.
- Variáveis de estado da view são propriedades-atalho para o `state` (declarar `state` antes de qualquer atalho).
- Script de fumaça (`-s`) não pode citar `class_name` que dependa de autoload no topo (compila antes dos autoloads): comparar fase pelo número.
- A IA está em etapas (`_ai_stage` 0–3) e passa a vez se a última etapa voltar sem encerrar o turno.
- Rede: o host converte `{type, cell, attack_index}` e recusa `use_item`, `swap` e `attack_tree`.

### Git intelligence

- `d9fc55e` revisão 1.4, `1996836` Story 1.4, `bac485b` criação da 1.4, `e87420a` revisão 1.3.

### Project Context Rules

- GDScript tipado; `class_name` em inglês; comentários `##` em português com o porquê.
- `systems/` nunca importa `scenes/`; a view observa por sinais e envia comandos.
- Dados só via `Dice`; dano só via `CombatRules` / `deal_damage`.
- Não "corrigir" regra estranha do SoH sem confirmar (custos, reservas, silêncio ficam como estão).
- Ao mudar combate, considerar solo, host e cliente.
- Não commitar sem pedido do usuário.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.5] (FR7, FR8)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md#Action Economy]
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Combat Architecture (D2)] (câmera na `CombatView`)
- [Source: _bmad-output/implementation-artifacts/1-4-estado-e-controlador-de-combate-por-comandos.md#Review Findings, #Dev Agent Record]
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] (movimento da IA sem validação → esta história)

## Dev Agent Record

### Agent Model Used

{{agent_model_name_version}}

### Debug Log References

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created

### File List
