---
baseline_commit: fbf3aee8ea2e5878376f767aedd86b4479808705
---

# Story 2.4: Intervir a qualquer momento

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want usar a ação do aluno quando eu quiser, até no turno inimigo,
so that a dupla lute junto.

## Acceptance Criteria

1. **Menu do Intervir (FR17, UX).** Com a ação da rodada livre, apertar Intervir (botão do painel, **R** ou **Y**) abre o **menu do aluno**, ao lado do painel do aluno: as **4 skills ativas** (as 4 primeiras de `known_skills`, até a Story 2.6 dar a escolha), a opção fixa **Atacar**, os **itens de cura** da bolsa e **Cancelar**. Cada opção mostra nome e custo; opção que não dá para usar agora fica **desabilitada com o motivo em texto** (sem recurso, sem ação bônus, skill de reação "dispara sozinha"). Jogável só com teclado/controle: o primeiro item habilitado ganha o foco, `ui_cancel` fecha. Escolher uma ação ofensiva com mais de um inimigo vivo pede o alvo numa lista de nomes (sem clicar na grade; o aluno está fora dela).
2. **Comando e ponto de interrupção (arquitetura D2/P1).** A escolha vira o comando `{type = &"student_action", actor = -1, side, action, skill_id | item | target}` enviado por `CombatController.submit()`. O controlador executa o comando no **próximo ponto de interrupção**: na hora, se nenhum comando está resolvendo; senão, logo **depois** do comando que está resolvendo e **antes** do próximo da fila. Fora de `AWAITING_COMMAND` (luta acabada, troca obrigatória), sem aluno, com a ação gasta ou com outro comando do aluno já na fila, o comando é recusado e **a ação não é gasta**. O comando do aluno não troca o turno de ninguém.
3. **Até no turno inimigo.** Com aluno na luta (solo), cada comando da IA espera `BalanceConfig.enemy_step_delay_sec` antes de sair, para o jogador poder apertar Intervir no turno inimigo. Com o menu do aluno aberto, a IA espera sem limite (como a janela de reação no solo) e volta quando o menu fecha. **Sem aluno a IA continua síncrona como hoje** (fumaças com o mesmo hash).
4. **Acerto do aluno (FR19).** Ação ofensiva do aluno: d20 + atributo do aluno (o da skill; Combate no Atacar) contra a CE do alvo, com as **mesmas regras das criaturas**: esquivas da rodada do alvo, defesa (teste oposto com a Resistência), 20 natural = crítico ×2 **sem gastar o custo**, 1 natural = falha **gastando o custo** (sem contra-ataque: o aluno nunca é alvo). Todo dano passa por `deal_damage`. A rolagem aparece no popup/log de rolagens com o nome do aluno (`roll_made`).
5. **Item pelo aluno (FR17).** Usar item pelo aluno aplica o item na criatura do jogador **em campo** (mesmo no turno inimigo), gasta a ação da rodada **e** 1 das 3 ações bônus da bolsa. Sem ação bônus, item desabilitado no menu e recusado no controlador.
6. **Ação gasta.** Toda ação do aluno resolvida (inclusive erro e 1 natural) gasta `student_action_available[side]`: a gema apaga e o Intervir desabilita até a próxima rodada (`round_started`). Se a ação derrubar a criatura da vez ou acabar a luta, o turno termina pelo caminho normal (portão de turno: vitória/troca obrigatória).
7. **Skills ativas como conteúdo.** Nasce `StudentSkillData` (id, nome, efeito, tipo Ativa/Reação, `trigger` para a 2.5, custo em Vigor ou na Energia da classe, efeito em dados) com as 4 skills iniciais em `data/skills/<id>.tres`, lidas pelo `ContentDB` (`student_skill(id)`, validação). Nesta story o efeito de **Cura Rápida** (ativa: cura 10% da Vida máxima da criatura aliada, mínimo 1, 10 Mana) funciona pelo Intervir; as 3 de reação aparecem no menu desabilitadas ("Reação: dispara sozinha") até a 2.5.
8. **Textos, log e rede.** Texto novo por `tr()` em `ui.csv` (PT-BR), inclusive as linhas de log do aluno. Coop/host/cliente: sem aluno, sem menu, IA síncrona, nada muda (Epic 8).
9. **Testes.** gdUnit4: comando aceito no turno do jogador e no turno inimigo; recusado sem aluno, com ação gasta, com a luta acabada e em troca obrigatória (ação continua livre); comando enviado durante uma resolução roda depois dela e antes do próximo da fila; ação gasta depois de acerto, erro, 1 e 20; acerto d20 + atributo contra a CE (seed), esquiva consumida, 20 sem custo, 1 com custo; Cura Rápida cura 10% (mín. 1) e gasta 10 Mana, recusada sem Mana; item gasta ação + ação bônus e cura a criatura em campo no turno inimigo; aluno derruba o último inimigo → luta acaba em vitória; derruba o inimigo da vez → turno passa; renovação na rodada seguinte; `ContentDB` carrega e valida as 4 skills; menu: opções, desabilitadas com motivo, sinal da escolha, lista de alvos; cena: IA espera com o menu aberto e sem aluno continua síncrona. Fumaças com o mesmo hash.

## Tasks / Subtasks

- [x] **T1. Skills do aluno como conteúdo** (AC: 7)
  - [x] `resources/student/student_skill_data.gd` (`class_name StudentSkillData extends Resource`, como `StudentClassData`/`RaceData`): `id`, `name_key`, `effect_key`, `enum Kind { ATIVA, REACAO }` (valor novo no fim), `kind`, `trigger: StringName` (vazio nas ativas; a 2.5 usa), `enum CostResource { NENHUM, VIGOR, ENERGIA }`, `cost_resource`, `cost_amount`, `enum Effect { NENHUM, CURA_PERCENTUAL, ATAQUE }`, `effect`, `heal_percent: float`, `attack_attribute: int` (`CombatAttributes.AttributeType`), `damage_die: int` (0 = dano do ataque básico). Comentários `##` com o porquê.
  - [x] `data/skills/{cura_rapida,ataque_rapido,defesa_rapida,atrapalhar}.tres` com os valores do GDD (Cura Rápida: ATIVA, ENERGIA 10, CURA_PERCENTUAL 0.10; Ataque Rápido: REACAO, trigger `&"attack_missed"`, VIGOR 10, ATAQUE, COMBATE, d6; Defesa Rápida: REACAO, trigger `&"technique_used"`, VIGOR 10, NENHUM; Atrapalhar: REACAO, trigger `&"hit_streak_2"`, ENERGIA 10, NENHUM). Chaves de nome/efeito: as que já existem (`SKILL.*.NAME/EFFECT`).
  - [x] `ContentDB`: `SKILLS_DIR := "res://data/skills/"`, `_skills` em `load_all`, `student_skill(id)`, `has_student_skill(id)`, `student_skill_ids()`, e `validate_kind(SKILLS_DIR, "StudentSkillData")` em `validate()`. Conferir em `validate()` que o `initial_skill` de cada classe existe (erro de conteúdo se não). `tools/validate_content.gd` continua passando.
  - [x] `StudentData`: `const ACTIVE_SKILL_SLOTS := 4` e `active_skill_ids() -> Array[StringName]` (as 4 primeiras de `known_skills`; comentário: a Story 2.6 troca pelo repertório escolhido).
- [x] **T2. Regra do aluno no controlador** (AC: 2, 4, 5, 6)
  - [x] `CombatController`: `const STUDENT_ACTION := &"student_action"`; `static func student_command(side, action, extra)`; `submit()` trata o tipo à parte: `_student_rejection_reason(cmd)` (fase ≠ `AWAITING_COMMAND`, sem aluno, `network_mode` ≠ local, ação gasta, já há comando do aluno na fila) em vez da checagem de ator. **Enquanto drena**, o comando do aluno entra na **frente** da fila (`push_front`): roda depois do comando atual e antes do próximo. Revalidar ao sair da fila (como já é feito); se ficou velho, descartar com `Log.warn` **sem gastar** a ação.
  - [x] `_execute` despacha para `_execute_student(cmd)`: guarda `unit = state.current_unit`, `RESOLVING`, resolve, gasta a ação (`student_action_available[side] = false`) só se a ação foi de fato tentada (validação de payload falhou = não gasta, só `Log.warn`), emite `command_resolved` e `events.student_acted({side, action, skill_id, target})` (sinal novo em `CombatEvents`, comentado no padrão), `state_changed`. Depois: se a criatura da vez não está mais viva **ou** `state.battle_outcome() != &"ongoing"` → `_finish_turn()` (o portão cuida de vitória/troca obrigatória); senão volta a `AWAITING_COMMAND` e emite `turn_ready(unit, false)` (a IA ou o menu continuam).
  - [x] Ações: `&"attack"` (Atacar: Combate, dano `CombatRules.basic_damage(Combate)`), `&"skill"` (pela `StudentSkillData`: `CURA_PERCENTUAL` na criatura do jogador em campo; `ATAQUE` no alvo; `NENHUM`/REACAO = recusa sem gastar), `&"item"` (item de cura na `state.player_unit()`, gasta ação bônus; mesma validação do `_handle_use_item`: local, ação bônus > 0, pilha > 0, `HealingItemData`; emite `item_consumed`). Alvo ofensivo = índice em `state.units`, inimigo vivo (sem alcance: o aluno está fora da grade).
  - [x] Acerto do aluno em função própria (o aluno não é `CombatUnit`): `student_attack(student, target, attribute, damage_die, cost)`. Usar `CombatRules.is_fumble/is_critical/resolve_hit` com `attack_bonus` = atributo do aluno (sem altura, sem Abençoar), d20 de defesa só quando o alvo defende com esquiva (mesma ordem de rolagem do `resolve_attack_hit`), esquiva consumida, mensagens de "sem esquivas"/bloqueio perfeito. Dano: `CombatRules.resolve_damage` com contexto neutro (sem tipos de criatura do atacante, sem tipo de dano) + crítico; `deal_damage(target, dmg, null)`. Custo: checado antes, gasto exceto no 20.
  - [x] Custos do aluno: `student_resource(student, cost_resource) -> Stat` (VIGOR → `vigor`, ENERGIA → `energia`) e `student_can_pay(student, skill)`, estáticos e puros (o menu usa os mesmos).
  - [x] Registro de rolagem: `roll_made` com `actor = null` e `actor_name = student.student_name`; `roll_text.gd:_name_of`/o popup passam a usar `actor_name` quando vier (conferir o `dice_popup.gd` e o histórico).
  - [x] Log por `tr()` (chaves `COMBAT.STUDENT.*`): ataque acerta/erra/crítico/falha, cura, item, sem recurso.
- [x] **T3. Menu do aluno** (AC: 1, 5, 7)
  - [x] `scenes/combat/student_action_menu.gd` (`extends PanelContainer`, sem `class_name`, `preload` no `combat.gd`, UI por código em `_build_ui()`, estilo `night-700` como o painel): `open(options: Array[Dictionary])` onde cada opção é `{id, text, detail, enabled, reason, needs_target, command_extra}` montada pelo `combat.gd` (o menu não decide regra); `open_targets(names)` para a lista de alvos; sinais `action_chosen(option: Dictionary, target_index: int)` e `closed`. Botões com foco (`FOCUS_ALL`) e borda `star-gold`; `ui_cancel` fecha (ou volta da lista de alvos para as opções). Texto da desabilitada: `"%s — %s"` com o motivo por `tr()`.
  - [x] API de teste: `option_buttons()`, `is_open()`, `choose(i)`, `choose_target(i)`.
- [x] **T4. Ligação na cena** (AC: 1, 2, 3, 6, 8)
  - [x] `combat.gd`: conectar `_student_panel.intervene_requested` → `_open_student_menu()`; montar as opções: 4 slots de `student.active_skill_ids()` (slot vazio desabilitado; id desconhecido no `ContentDB` = desabilitado com aviso), **Atacar**, cada pilha de `GameState.player.inventory.healing_items` (tratar `GameState.player == null`), **Cancelar**. Motivos: `COMBAT.STUDENT.REASON_NO_RESOURCE`, `_NO_BONUS`, `_REACTION`, `_NO_TARGET`.
  - [x] Escolha → `controller.submit(CombatController.student_command(...))`; menu fecha; `_refresh_student_panel()`. O menu fecha sozinho se a luta acabar, a troca obrigatória abrir ou a ação ficar indisponível (`_refresh_student_panel` checa).
  - [x] Ritmo da IA (só com aluno): `_run_ai_turn()` agenda o comando com `get_tree().create_timer(BalanceConfig.current().enemy_step_delay_sec)` e um token (`_ai_step_token`) para descartar timer velho; no disparo, se o menu do aluno está aberto, marca `_ai_waiting_for_menu` e espera; ao fechar o menu, se esperava, chama `_run_ai_turn()` de novo. Conferir fase `AWAITING_COMMAND`, `_is_ai_controlled(current_unit)` e `is_inside_tree()` antes de mandar. **Sem aluno: síncrono como hoje.**
  - [x] `BalanceConfig`: `@export_group("Aluno")` ganha `enemy_step_delay_sec: float = 0.6` (comentário: só com aluno, para dar tempo de intervir; a reação da 2.5 usa a janela).
  - [x] Atualizar o comentário do `student_panel.gd` (o Intervir agora abre o menu) e o `## Story 2.4 liga o menu` do `combat.gd`.
- [x] **T5. Textos** (AC: 1, 8): `ui.csv` — `COMBAT.STUDENT.MENU_TITLE`, `COMBAT.STUDENT.ATTACK` ("Atacar"), `COMBAT.STUDENT.CANCEL`, `COMBAT.STUDENT.CHOOSE_TARGET`, `COMBAT.STUDENT.COST` ("{amount} {resource}"), `COMBAT.STUDENT.FREE`, `COMBAT.STUDENT.ITEM` ("{name} ×{qty}"), `COMBAT.STUDENT.REASON_*`, linhas de log `COMBAT.STUDENT.LOG_*` (acerto, erro, crítico, falha, cura, item). Reimportar a tradução (`--headless --editor --quit`).
- [x] **T6. Testes** (AC: 9)
  - [x] `tests/systems/combat/test_combat_student_action.gd` (estado/controlador sem cena, no padrão do `test_combat_student.gd`): todos os casos de regra do AC 9 (aceito/recusado, fila durante resolução via um handler de teste registrado com `register_handler` que faz `submit` do comando do aluno de dentro, ação gasta em cada desfecho, acerto/CE/esquiva/20/1 com seed, Cura Rápida, item em turno inimigo, vitória e fim do turno do inimigo derrubado, renovação).
  - [x] `tests/common/test_content_db.gd` (ou arquivo novo): 4 skills carregadas com os campos do GDD; validação acusa `initial_skill` sem skill.
  - [x] `tests/scenes/combat/test_student_action_menu.gd`: opções e desabilitadas com motivo (texto literal), `action_chosen` com a opção e alvo, lista de alvos, Cancelar/`ui_cancel` emite `closed`, foco no primeiro habilitado.
  - [x] `tests/scenes/combat/test_combat_student_scene.gd` (+ casos): Intervir abre o menu; escolher Atacar gasta a ação e apaga a gema; sem aluno a IA continua síncrona (luta segue para o turno do jogador no mesmo quadro); com aluno e menu aberto a IA não age.
  - [x] Cada teste novo falharia sem o código. Suíte toda verde.
- [x] **T7. Regressão** (AC: 3, 8): `tools/smoke/run_smokes.ps1` com o hash `6dbc93124bba5bb80fe9ffd2192308f3` **sem mudança**; `--headless --editor --quit` depois do `class_name` novo e do CSV; `tools/validate_content.gd` ok. Pedir ao usuário o teste manual (ver Dev Notes).

## Dev Notes

### Escopo

- Botão Intervir → menu → comando `student_action` → ponto de interrupção; ação ofensiva do aluno com d20 + atributo contra a CE; item pelo aluno; Cura Rápida; ritmo da IA com aluno para dar para intervir no turno inimigo.
- **Fora:** `ReactionSystem`, janela de reação e os efeitos das 3 skills de reação (2.5); escolher as 4 ativas (2.6); sinergia (2.7); aluno em rede (Epic 8); glifos por dispositivo (9.8); HUD final em pixel art (9.5); "Defender" do aluno (não há skill de defesa ativa nas iniciais).

### Pontos em aberto (sem decisão do usuário; seguir a proposta e registrar)

- **Turno inimigo instantâneo.** Hoje a IA resolve o turno inteiro no mesmo quadro (`_run_ai_turn` → `submit` síncrono): não há instante para apertar Intervir. Proposta: só com aluno, cada comando da IA espera `enemy_step_delay_sec` (0,6 s) e espera o menu do aluno fechar. Sem aluno nada muda (fumaças, coop). Alternativa descartada: guardar a ação "para o turno inimigo" (é o papel da reação, 2.5).
- **"Atacar" sem skill.** O GDD diz que a ação pode ser "atacar" e que o acerto usa as mesmas regras das criaturas; nenhuma skill inicial é ataque ativo. Proposta: opção fixa **Atacar** com a regra do ataque básico da criatura (d20 + Combate contra a CE; dano = Combate, mínimo 1). Nenhum número novo.
- **Cura Rápida nesta story.** É a única skill inicial ativa; sem ela o menu de skills ficaria vazio para todas as classes. A 2.5 fica com as 3 reações (o AC dela sobre a Cura Rápida já fica coberto aqui).
- **Arredondamento da cura.** 10% da Vida máxima arredondado (`round`), mínimo 1.
- **1 natural do aluno.** As criaturas dão um ataque garantido ao alvo; o aluno nunca é alvo, então o 1 só falha e gasta o custo.
- **Menu fora da grade.** Alvo por lista de nomes (o aluno não mira célula; sem alcance).

### Estado atual (lido no código)

- `systems/combat/combat_controller.gd`: fases `TURN_START → AWAITING_COMMAND → RESOLVING → TURN_END → FINISHED` com `ALLOWED`; `submit()` valida (`_rejection_reason`: fase, handler, ator = `current_unit`), enfileira e drena (`_queue`, `_draining`) revalidando cada comando; `_execute` põe `RESOLVING`, chama o handler, emite `command_resolved`, depois `_finish_turn()` (se `end_turn()` foi pedido) ou volta a `AWAITING_COMMAND` + `turn_ready(unit, false)`. `begin_first_round()` e `start_new_round()` renovam a ação do aluno (`_renew_student_action`) e emitem `round_started`. `_handle_use_item` aplica na `current_unit` (o aluno precisa da `player_unit()`). `resolve_attack_hit` e `hit_terms` exigem `CombatUnit` atacante: o aluno precisa de caminho próprio, reaproveitando `CombatRules.resolve_hit`. `deal_damage(target, amount, source = null)` é o ponto único de dano.
- `systems/combat/combat_state.gd`: `student`, `student_action_available`, `has_student()`, `student_action_ready(side)`, `player_unit()`, `battle_outcome()` (`&"victory"|&"ongoing"|&"fled"|&"defeat"`), `player_bonus_actions_remaining`, `index_of`.
- `systems/combat/combat_events.gd`: `round_started`, `turn_started`, `attack_missed`, `hit_landed`, `technique_used`, `unit_fell`, `message_logged`, `state_changed`, `command_resolved`, `item_consumed`, `roll_made`. Ouvintes de `hit_landed`/`attack_missed`/`unit_fell` na cena: nenhum hoje (a 2.5 vai escutar); **não** emitir `hit_landed`/`attack_missed` com `attacker` nulo — usar o sinal novo `student_acted` e o `roll_made`.
- `scenes/combat/combat.gd`: `_run_ai_turn()` é síncrono (`controller.submit(controller.ai.next_command(current_unit))`), chamado em `_on_turn_ready` (começo e continuação do turno da IA). `_turn_gate()` abre a troca obrigatória ou acaba a luta (`_check_victory`). `_intervene_open()` = sem troca obrigatória e fase ≠ `FINISHED`. `_unhandled_input` repassa `student_intervene` ao painel. `_on_item_consumed` tira a pilha vazia do inventário. Bolsa da criatura: `_open_combat_bag` (layer 25), botão desabilitado sem ação bônus ou fora do solo.
- `scenes/combat/student_panel.gd`: sinal `intervene_requested`, `can_intervene` (Callable), `refresh(action_available)`, botão `FOCUS_NONE` (Y/R é o caminho no controle), painel com mouse IGNORE exceto o botão.
- `scenes/combat/roll_text.gd`: `_name_of(unit)` lê `unit.creature.creature_name` — o aluno precisa de `actor_name`.
- `common/content_db.gd`: `_load_kind(dir, type_name)`, `validate_kind`, `_lookup`, `_sorted_ids`; classes em `data/classes/` com `initial_skill`. Não há skill como conteúdo ainda.
- `resources/student/student_data.gd`: `known_skills: Array[StringName]` (a da classe entra na criação), `attributes: CombatAttributes`, `vida/vigor/energia: Stat`, `energy_resource_key`.
- `resources/healing_item/healing_item_data.gd`: `effect: EffectData` (`effect_type`, `magnitude`, `uses_dice`); `CombatEffects.apply_effect(user_name, source_label, effect_type, magnitude, target, duration)`.
- `resources/balance/balance_config.gd`: grupo "Aluno" com `student_attribute_die`, `student_max_level`; `bonus_actions_per_combat = 3`.

### Regra de ouro

- O aluno **não** vira `CombatUnit` (nem invisível). Nunca é alvo, não entra em `units`/`turn_order`.
- Toda ação do aluno é comando pelo `submit()`; a view só monta opções e envia. A regra (custo, acerto, dano, cura) mora no controlador/`CombatRules`, testável sem nó.
- Dano só por `deal_damage`; dado só por `Dice` (d20, d6 — nada de 1d3). Ação gasta só quando a ação acontece.
- Sem aluno a luta é byte a byte a mesma: IA síncrona, nenhuma linha de log nova, hash `6dbc93124bba5bb80fe9ffd2192308f3`.
- Estado efêmero no `CombatState`; o custo do aluno sai do `StudentData` (recurso dele, persiste — é o GDD: recupera só na escola/itens).

### Arquivos

- **NEW:** `resources/student/student_skill_data.gd`, `data/skills/{cura_rapida,ataque_rapido,defesa_rapida,atrapalhar}.tres`, `scenes/combat/student_action_menu.gd`, `tests/systems/combat/test_combat_student_action.gd`, `tests/scenes/combat/test_student_action_menu.gd` (+ `.uid` de cada `.gd`).
- **UPDATE:** `systems/combat/{combat_controller,combat_events}.gd`, `scenes/combat/{combat,student_panel,roll_text}.gd` (+ `dice_popup.gd` se ler o ator), `common/content_db.gd`, `resources/student/student_data.gd`, `resources/balance/balance_config.gd` (+ `data/balance/balance.tres` se o valor for salvo lá), `data/localization/ui.csv` (+ `.translation`), `tests/common/test_content_db.gd`, `tests/scenes/combat/test_combat_student_scene.gd`, `tools/validate_content.gd` (se precisar listar a pasta nova).

### Testing standards

- gdUnit4; teste com dado chama `Dice.set_seed(n)`/`Dice.begin_combat(n)` antes; para acerto previsível, preferir ajustar CE/esquivas/atributo a depender do valor do seed (ou procurar o seed e fixar no teste com comentário).
- Estado/controlador sem nó, como `test_combat_student.gd` (monta `CombatState`, `CombatEvents`, `CombatController` e unidades à mão; `turn_gate` padrão devolve `GATE_CONTINUE` — para testar vitória, ligar um `turn_gate` que devolva `GATE_FINISHED` quando `battle_outcome() != &"ongoing"`).
- Menu: instanciar com `auto_free`, adicionar à árvore para foco/sinais. Cena: o teste de cena da 2.3 (`test_combat_student_scene.gd`) mostra como montar o combate.
- CLI: `addons\gdUnit4\runtest.cmd --godot_binary <Godot_v4.7.2-stable_win64_console.exe> --headless --ignoreHeadlessMode -c -a res://tests` (hoje 369 passam).
- Testar o combate nos 3 modos antes de fechar; dizer o que não foi testado em execução.
- **Teste manual a pedir:** Novo Jogo (Curandeiro e Espadachim) → esbarrar num monstro → no seu turno, R/Y ou botão: menu com 4 slots (Cura Rápida habilitada no Curandeiro; reações desabilitadas com motivo), Atacar, itens, Cancelar → Atacar: rolagem com o nome do aluno, gema apaga, Intervir desabilita até a rodada seguinte → no turno inimigo (pausa curta) apertar R e ver a IA esperar o menu → usar item: ação + 1 ação bônus gastas (Bolsa 2/3) → derrubar o último inimigo com o aluno: vitória. Tecla C e coop: sem painel, sem menu, IA instantânea como antes.

### Previous Story Intelligence (2.3)

- O painel nasceu sem `class_name` (regra do project-context para classes novas de cena); o menu segue igual. Recursos de conteúdo (`StudentClassData`, `RaceData`) têm `class_name`; a `StudentSkillData` segue esses.
- Revisão da 2.3: Intervir fechado com troca obrigatória e com a luta acabada (turno inimigo vale); painel não segura o mouse; botão sem foco (Y/R no controle) — **o menu, ao contrário, precisa de foco** para ser navegável no controle, e deve devolver o foco ao fechar; testes com texto literal (não `tr` × `tr`); teste de cena prova o comportamento novo; teste que passa sem o código não conta.
- Testes de "fora da grade" e o hash: a rodada 1 não ganha log; não acrescentar log em caminho de luta sem aluno.

### Git intelligence

- `fbf3aee` Story 2.3 (estado do aluno, painel, `round_started`, `student_intervene`); `2676033` plano de testes do PR de derrota/troca; `9534a39`/`05b5b58` Story 2.2 (recursos do aluno, `StudentProgression`).
- Branch: `fix/derrota-troca-monstro`. O `battle_outcome` atual (vitória antes da derrota, troca obrigatória pendente = `ongoing`) é a regra a usar no fim de luta causado pelo aluno.

### Project Context Rules

- UI por código em `_build_ui()`; o combate monta tudo em `start_combat`. Camada do combate 20; o menu é filho do combate (sem CanvasLayer próprio; a bolsa usa 25).
- Classes novas de cena por `preload`; versionar os `.gd.uid`; depois de `class_name` novo, `--headless --editor --quit`.
- Toda ação (jogador, aluno, IA, rede) é comando `Dictionary` por `CombatController.submit()`; regras em `CombatRules`/controlador; máquinas de estado explícitas com `assert`.
- Sinais snake_case no passado com parâmetros tipados (`student_acted(ctx: Dictionary)`); `CombatEvents` por combate.
- Todo controle novo é ação no Input Map com teclado **e** controle; o combate, inclusive o aluno, jogável só com o controle (`ui_up/down/accept/cancel` no menu).
- Grade por evento, nunca em `_process`; sem log em caminho quente.
- Layout pela viewport, sem pixel fixo de tela; não depender só de cor nem de hover (motivo da opção desabilitada em texto).
- Texto novo por `tr()`; número de balanceamento no `BalanceConfig` (`enemy_step_delay_sec`); dado só pelo `Dice`; só dados reais (d2/d4/d6/d8/d10/d12/d20).
- Feature não sincronizada fica desligada fora do solo.
- GDScript tipado, `##` em português com o porquê. Commits só quando o usuário pedir.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.4] (FR17, FR19)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md#M1 — O aluno no combate] (1 ação por rodada; intervir a qualquer momento; item gasta ação + ação bônus; acerto d20 + atributo contra a CE com as mesmas regras; skills iniciais)
- [Source: _bmad-output/planning-artifacts/game-architecture.md#Combat Architecture (D2)] (comandos, pontos de interrupção)
- [Source: _bmad-output/planning-artifacts/game-architecture.md#P1. Janela de Reação do Aluno] (Intervir enfileira `student_action`; `student_action_available[side]`)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/EXPERIENCE.md#Component Patterns] (Intervir abre o menu das 4 ativas; gema apaga e botão desabilita)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/DESIGN.md#Components] (cores, painel do aluno)
- [Source: _bmad-output/implementation-artifacts/2-3-o-aluno-fora-da-grade.md] (Dev Notes, Review Findings)
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] (aluno nulo; HUD final 9.5)

### Review Findings

Code review (gds-code-review, 2026-12-03): Blind Hunter, Edge Case Hunter e Acceptance Auditor sobre o diff desde `fbf3aee`. 1 decision_needed, 19 patch, 0 defer, 8 dismissed.

- [x] [Review][Decision] Cura Rápida com a aliada de Vida cheia gastava Mana e a ação da rodada sem curar nada. **Seguida a opção recomendada** (o usuário autorizou seguir as recomendadas): no menu a opção fica desabilitada com o motivo "vida cheia" (`REASON_FULL_HP`), e o controlador recusa sem gastar nada, com aviso no log (`LOG_FULL_HP`); a regra está em `CombatController.student_heal_target_full`.
- [x] [Review][Patch] Setas/D-pad moviam a câmera (`_process`) com o menu do Intervir aberto [scenes/combat/combat.gd]
- [x] [Review][Patch] O foco escapava do menu para a barra de ações/grade: vizinhos de foco dão a volta na lista e esquerda/direita não saem [scenes/combat/student_action_menu.gd]
- [x] [Review][Patch] R abria o menu do aluno por baixo da bolsa voluntária do combate: `_combat_bag_open` (zerado no `tree_exited` da bolsa) fecha o Intervir [scenes/combat/combat.gd]
- [x] [Review][Patch] Mira/movimento/prévia de área/arrasto abertos ficavam velhos depois da ação do aluno: abrir o menu cancela tudo e volta o menu de ações [scenes/combat/combat.gd]
- [x] [Review][Patch] Opções do menu aberto ficavam velhas (recurso, alvos, itens mudando no turno inimigo): `update_options` relê mantendo o foco; nos alvos, relê a mesma opção ou volta [scenes/combat/student_action_menu.gd, scenes/combat/combat.gd]
- [x] [Review][Patch] Pedido do aluno que não aconteceu (inclusive o descartado na fila) sumia em silêncio: `LOG_NOT_DONE` no log [systems/combat/combat_controller.gd]
- [x] [Review][Patch] `turn_ready` era emitido mesmo sem a ação acontecer: só com a ação feita [systems/combat/combat_controller.gd]
- [x] [Review][Patch] Skill de ataque rolava o d20 antes de conferir o custo: confere antes, sem rolar [systems/combat/combat_controller.gd]
- [x] [Review][Patch] Sem linha de log para acerto garantido por efeito negativo, falha crítica na defesa e bloqueio perfeito contra o aluno [systems/combat/combat_controller.gd, ui.csv]
- [x] [Review][Patch] Item pelo aluno sem linha de log própria por `tr()`: `LOG_ITEM` [systems/combat/combat_controller.gd, ui.csv]
- [x] [Review][Patch] O menu não devolvia o foco ao fechar [scenes/combat/student_action_menu.gd]
- [x] [Review][Patch] Sem testes das opções de item, de "sem ação bônus" e de "sem recurso" no menu: testes de cena com `GameState.player` montado e restaurado [tests/scenes/combat/test_combat_student_scene.gd]
- [x] [Review][Patch] O teste do ponto de interrupção passava sem o `push_front`: reescrito (o próximo comando entra na fila antes do aluno); o teste de cena do turno inimigo confere que nada resolveu antes do aperto [tests/]
- [x] [Review][Patch] Parâmetro `stack` sem tipo em `_resolve_student_item`: `ItemStackData` [systems/combat/combat_controller.gd]
- [x] [Review][Patch] "Atacar" mostrava a regra no lugar do custo: "grátis; d20 + Combate contra a CE" [ui.csv]
- [x] [Review][Patch] `_say_no_resource` sem `RESOURCE.ENERGY` quando a classe não tem chave de energia [systems/combat/combat_controller.gd]
- [x] [Review][Patch] Outra ação do aluno podia entrar no meio da resolução de uma (reentrância): `_student_acting` recusa [systems/combat/combat_controller.gd]
- [x] [Review][Patch] Validador não conferia atributo de ataque, `heal_percent` da cura e custo negativo [common/content_db.gd + 3 fixtures]
- [x] [Review][Patch] Testes de cena trocavam o locale sem restaurar em falha: `before_test`/`after_test`; variável `student` sombreando o membro renomeada [tests/, scenes/combat/combat.gd]
- Dismissed: contador de ação bônus da cena (é proxy do estado); `energia` nula (nunca é); pausa da árvore (não existe pausa; `process_always` arriscaria a IA); aluno fora do solo (`state.student` é nulo); validador sem `load_all` (a ferramenta chama); chaves de `RESOURCE.*` (já existem); `_name_of(null)` (já devolvia ""); ruído de estilo.

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Fumaça temporária (fora do repo, timers reais): combate solo Slime × Lobo Sombrio com uma Curandeira; o script defende no turno do jogador e, no turno inimigo, aperta Intervir e escolhe Atacar/Cura Rápida. 8 ações do aluno, todas no turno inimigo, a IA esperou o menu e voltou (mover e atacar em dois passos), a luta acabou (derrota da criatura que só defendia), aluno intacto. Com a Cura Rápida sem Mana a opção ficou desabilitada e, como a fumaça não fechou o menu, a IA esperou sem limite — o comportamento pedido (solo espera).
- Seeds do primeiro d20 (para os testes): 1 → 18, 2 → 11, 24 → 1, 57 → 20.

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- T1: `StudentSkillData` (`class_name`, como `StudentClassData`) com tipo, gatilho, custo (Vigor/Energia) e efeito em dados; as 4 skills iniciais em `data/skills/` com os valores do GDD (as 3 reações com `trigger` para a 2.5). `ContentDB`: `student_skill`, `has_student_skill`, `student_skill_ids`, validação da skill (reação sem gatilho, ativa sem efeito, dado de dano fora dos reais) e da skill inicial de cada classe (`validate_class_skills`). `StudentData.active_skill_ids()` = as 4 primeiras conhecidas.
- T2: `CombatController`: comando `student_action` (`student_command`, `is_student_command`), validação própria (fase, aluno, solo, ação livre, um comando do aluno na fila). Pedido no meio de uma resolução é aceito em qualquer fase menos `FINISHED` e entra na **frente** da fila; para rodar precisa de `AWAITING_COMMAND` (senão é descartado sem gastar). `_execute_student` não troca a vez; gasta a ação só quando a ação aconteceu; emite `student_acted` (sinal novo) e, se a criatura da vez caiu ou a luta acabou, fecha o turno pelo portão. Ações: Atacar (d20 + Combate contra a CE, dano = Combate), skill ativa (Cura Rápida: 10% da Vida máxima, mínimo 1, 10 Mana), item (na criatura em campo, gasta 1 ação bônus). `resolve_student_attack(natural, ...)` com as regras das criaturas (esquivas, defesa oposta, 20 sem custo, 1 com custo e sem contra-ataque), dano por `CombatRules.resolve_damage` + `deal_damage`. Rolagem com `actor_name` (`RollText` usa o nome quando o ator não é unidade). Log por `tr()`.
- T3: `scenes/combat/student_action_menu.gd` (sem `class_name`, por `preload`). Desvio do texto da tarefa: os alvos vão dentro de cada opção (`targets: [{name, value}]`) em vez de um `open_targets(names)` separado — um alvo só escolhe direto, vários abrem a lista; o sinal é `action_chosen(option, target)`, e a API de teste é `press(i)` (vale para opções e alvos) em vez de `choose`/`choose_target`. Botões com foco (`star-gold`), foco no primeiro habilitado, `ui_cancel` volta dos alvos ou fecha.
- T4: `combat.gd` monta as opções (4 slots, Atacar, itens de cura do inventário, motivos em texto), manda o comando pelo `submit()` e fecha o menu se intervir deixa de valer. Ritmo da IA só com aluno: `enemy_step_delay_sec` (0,6 s, `BalanceConfig` e `balance.tres`) por passo, token contra timer velho, espera sem limite com o menu aberto e volta ao fechar. Sem aluno, síncrono como antes.
- T5: 25 chaves `COMBAT.STUDENT.*` no `ui.csv` (PT-BR), tradução reimportada.
- T6: `test_combat_student_action.gd` (33), `test_student_action_menu.gd` (10), `test_combat_student_scene.gd` (+8), `test_content_db.gd` (+4), `test_roll_text.gd` (+1). 425 testes passam.
- T7: fumaças OK, hash `6dbc93124bba5bb80fe9ffd2192308f3` sem mudança. **Não testado em execução:** host e cliente coop (o código não liga o aluno fora do solo), o jogo com janela (layout do menu ao lado do painel, foco com controle real) e itens da bolsa no menu do aluno com um save real (o teste de cena roda sem `GameState.player`).

### File List

- resources/student/student_skill_data.gd (NEW, + .uid)
- data/skills/cura_rapida.tres, data/skills/ataque_rapido.tres, data/skills/defesa_rapida.tres, data/skills/atrapalhar.tres (NEW)
- scenes/combat/student_action_menu.gd (NEW, + .uid)
- tests/systems/combat/test_combat_student_action.gd (NEW, + .uid)
- tests/scenes/combat/test_student_action_menu.gd (NEW, + .uid)
- tests/fixtures/content/skills/{reacao_sem_gatilho,dado_ruim,ativa_sem_efeito,atributo_ruim,cura_zero,custo_negativo}.tres, tests/fixtures/content/class_skill_refs/{skill_inexistente,skill_ok}.tres (NEW)
- systems/combat/combat_controller.gd, systems/combat/combat_events.gd (UPDATE)
- scenes/combat/combat.gd, scenes/combat/student_panel.gd, scenes/combat/roll_text.gd (UPDATE)
- common/content_db.gd, tools/validate_content.gd, resources/student/student_data.gd (UPDATE)
- resources/balance/balance_config.gd, data/balance/balance.tres (UPDATE)
- data/localization/ui.csv, data/localization/ui.pt_BR.translation (UPDATE)
- tests/common/test_content_db.gd, tests/scenes/combat/test_combat_student_scene.gd, tests/scenes/combat/test_roll_text.gd (UPDATE)
- _bmad-output/implementation-artifacts/sprint-status.yaml, _bmad-output/implementation-artifacts/2-4-intervir-a-qualquer-momento.md (UPDATE)

## Change Log

- 2026-12-03: Implementação da Story 2.4. Intervir abre o menu do aluno (4 skills ativas, Atacar, itens); a escolha vira o comando `student_action` executado no próximo ponto de interrupção, sem trocar a vez; acerto do aluno d20 + atributo contra a CE com as regras das criaturas; item pelo aluno gasta a ação e 1 ação bônus; Cura Rápida funcional; skills do aluno como conteúdo (`StudentSkillData`, `data/skills/`); com aluno, a IA espera 0,6 s por passo e espera o menu, para dar para intervir no turno inimigo. 56 testes novos; 425 passam; fumaças com o mesmo hash.
- 2026-12-03: Code review aplicado (1 decision seguindo a recomendada, 19 patches): Cura Rápida recusada com a Vida cheia; menu preso no foco, devolve o foco, relê as opções aberto e bloqueia a câmera; Intervir fechado com a bolsa voluntária aberta e cancelando mira pendente; custo conferido antes do d20; logs novos (não aconteceu, item, acerto garantido, defesa 1/20, vida cheia); sem `turn_ready` quando nada aconteceu; reentrância recusada; validador de skills mais completo. 19 testes novos; 444 passam; fumaças com o mesmo hash. Status → done.
