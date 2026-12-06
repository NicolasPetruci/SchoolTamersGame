---
baseline_commit: 124feb0818d9e7fbdc452ef2cb58a3530b3c2554
---

# Story 2.5: Janela de reação e as 4 skills iniciais

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want reagir a eventos do combate com as skills da minha classe,
so that eu sinta o pilar 3 do jogo.

## Acceptance Criteria

1. **Janela de reação (FR18, UX-DR8, arquitetura P1).** Quando acontece o evento gatilho de uma skill de **Reação** entre as 4 ativas do aluno (`StudentData.active_skill_ids()`), com a ação da rodada livre, recurso suficiente e o gatilho válido, o `ReactionSystem` pede e o `CombatController` abre a janela: entra na fase nova `REACTION_WINDOW` e o combate **pausa**: nenhum comando de criatura nem do Intervir roda, e a IA não age. Na cena, a **grade continua visível e sem escurecer**, o resto da HUD (barra de ações, log, painel do aluno, HP) escurece **30%** e o **prompt de reação** mostra, para cada opção, o nome da skill, o custo e o efeito (`tr`). No solo a janela **espera sem limite**.
2. **Várias opções.** Vários gatilhos no mesmo ponto abrem **uma janela só**, com as opções **lado a lado**. O direcional escolhe, **A/Enter aceita** a opção com foco e **B/Esc recusa** (há também o botão "Recusar"). Jogável só com teclado ou controle: a primeira opção recebe o foco.
3. **Resposta como comando.** A resposta vira o comando `{type = &"student_reaction", actor = -1, side, skill_id, accept}`, enviado por `CombatController.submit()`. O comando só é aceito na fase `REACTION_WINDOW` e só com uma `skill_id` que esteja entre as opções abertas. **Aceitar** gasta a ação da rodada e o custo, resolve a skill, emite `student_acted` (com `action = &"reaction"`) e a gema apaga. **Recusar** não gasta nada. Nos dois casos o fluxo continua de onde parou. Se a reação derrubou a criatura da vez ou acabou a luta, o turno fecha pelo portão (vitória ou troca obrigatória).
4. **Ataque Rápido (Espadachim).** Gatilho `attack_missed`: uma criatura **inimiga** erra um ataque (básico, Técnica ou área, inclusive no 1 natural) contra a criatura **aliada**. O aluno ataca **a criatura que errou** (se ela ainda estiver viva): d20 + Combate contra a CE, com as regras do acerto do aluno da 2.4. O dano é **1d6 + Combate**, e o 20 natural dá crítico sem custo. Custa **10 Vigor**. A janela abre **depois** que o comando do inimigo termina de resolver, antes do fim do turno.
5. **Defesa Rápida (Defensor).** Gatilho `technique_used`: uma criatura **inimiga** declara uma Técnica ou Magia (comando `technique` ou `area_attack`) que vai atingir a criatura **aliada**. Comando que o controlador recusaria (sem recurso, silenciada, fora de alcance, aliada fora da área) não abre janela. A janela abre **antes** do d20 do inimigo. Se aceita (custa **10 Vigor**), o ataque do inimigo resolve normalmente e, **se acertar a aliada**, o aluno faz o teste oposto **1d20 + Resistência do aluno contra o acerto total do inimigo** (d20 + termos). O aluno vence com o total **maior** (empate é do atacante, como no `resolve_hit`). O 20 natural do aluno sempre vence e o 1 natural sempre perde. Se o aluno vencer, **o dano na aliada é anulado**: sem dano, sem efeito bônus, sem reflexo, e conta como erro para a sequência do Atrapalhar. A rolagem aparece no popup e no log de rolagens com o nome do aluno. Se o inimigo tirar 1 natural, o teste não é rolado (o golpe já falhou), mas a ação e o custo continuam gastos.
6. **Atrapalhar (Mago).** Gatilho `hit_streak_2`: a **mesma** criatura inimiga acerta a criatura aliada **2 vezes seguidas**. Conta todo golpe que causa `hit_landed`, inclusive o contra-ataque do 1 natural. Um erro dessa criatura contra a aliada zera a sequência, e a sequência atravessa turnos e rodadas. No 2º acerto o gatilho dispara e a sequência volta a 0, com ou sem reação. Se aceito (custa **10 Mana**/a energia da classe), o aluno rola **1d4** na hora (o valor vai para o log) e o **próximo golpe** daquela criatura leva **−valor no acerto**, mostrado como termo "Atrapalhar" na conta da rolagem. O próximo golpe é o próximo ataque com d20: básico, Técnica ou área, e na área vale para todos os alvos daquele d20. A penalidade é consumida nesse golpe, mesmo com 1 ou 20 natural.
7. **Cura Rápida** continua funcionando pelo Intervir (Story 2.4). Nenhuma regressão no Intervir: com a janela aberta ele fica desabilitado; quando ela fecha, volta a valer se a ação ainda estiver livre.
8. **Sem aluno, nada muda.** Sem aluno, ou fora do solo (`network_mode` ≠ `"local"`), o `ReactionSystem` não abre janela nem escreve log, e a luta é byte a byte a mesma: as fumaças mantêm o hash `6dbc93124bba5bb80fe9ffd2192308f3`. O timer de 15 s do PvP fica para o Epic 8 (Story 8.5).
9. **Textos.** Todo texto novo passa por `tr()` em `ui.csv` (PT-BR): título do prompt, aceitar/recusar, motivo do gatilho, linhas de log das 3 reações, termo "Atrapalhar" e o resultado "dano anulado" no texto da rolagem.
10. **Testes.** Testes gdUnit4 para cada gatilho: abre a janela quando deve. Não abre: sem ação, sem recurso, skill fora das ativas, criatura do jogador como atacante, aliada fora do alvo/área, comando inválido, sem aluno, em rede. Também: aceitar gasta ação e custo, recusar não gasta nada, comando de resposta recusado fora da janela e com `skill_id` fora das opções. Ataque Rápido acerta/erra a criatura que errou (seed), com dano 1d6 + Combate. Defesa Rápida anula o dano quando vence, não anula quando perde ou empata, trata 20/1 do aluno e o 1 do inimigo. Atrapalhar: sequência por atacante, zerada no erro, d4 rolado, termo na próxima rolagem, consumido depois de um golpe. Duas opções na mesma janela. Reação que derruba o último inimigo dá vitória. Pausa: a IA não age com a janela aberta. Prompt: opções lado a lado, foco, aceitar/recusar por sinal, `ui_cancel` recusa. Cena: HUD escurecida e grade não, Intervir desabilitado durante a janela. Fumaças com o mesmo hash.

## Tasks / Subtasks

- [x] **T1. Fase e comando no controlador** (AC: 1, 3, 8)
  - [x] `CombatController.Phase`: acrescentar `REACTION_WINDOW` **no fim** do enum. `ALLOWED`: `AWAITING_COMMAND → REACTION_WINDOW` (janela antes do comando), `RESOLVING → REACTION_WINDOW` (janela depois do comando), `REACTION_WINDOW → RESOLVING` (resolver a resposta) e `REACTION_WINDOW → FINISHED`. Comentar o porquê de cada uma no bloco do `ALLOWED`.
  - [x] Constantes `STUDENT_REACTION := &"student_reaction"`, `static func reaction_command(side, skill_id, accept)` e `is_reaction_command(cmd)`. No `submit()`, o tipo tem validação própria em `_reaction_rejection_reason`: fase ≠ `REACTION_WINDOW`, sem aluno, `network_mode` ≠ local, lado errado, e, quando aceita, `skill_id` fora das opções abertas. Recusado = `Log.warn` e `false`, sem mudar nada.
  - [x] Sinais novos do controlador (para a cena; a regra fica no controlador): `reaction_window_opened(ctx: Dictionary)` com `{side, options: Array[StringName], triggers: Array[Dictionary]}` (o ctx do gatilho de cada opção, para o texto do prompt) e `reaction_window_closed`.
  - [x] `open_reaction_window(side, options, triggers, continuation: Callable)`: guarda a continuação, entra em `REACTION_WINDOW` e emite o sinal. `_execute_reaction(cmd)`: entra em `RESOLVING`. Se aceito: confere de novo a ação e o custo (se não der, `LOG_NOT_DONE`, não gasta), resolve pela skill (T3), marca `student_action_available[side] = false` e emite `events.student_acted({side, action = &"reaction", skill_id, target})`. Depois `command_resolved`, `_changed()`, `reaction_window_closed` e a continuação. **Atenção às fases:** a continuação de "antes do comando" executa o comando guardado (que precisa partir de `AWAITING_COMMAND`); a de "depois do comando" chama `_finish_turn()` ou volta a `AWAITING_COMMAND` + `turn_ready(unit, false)`. Se a reação derrubou a criatura da vez ou `battle_outcome() != &"ongoing"`, a continuação vira `_finish_turn()`, mas **não** com o comando de "antes" ainda por rodar: aí o comando é descartado com `Log.warn`, porque o atacante morreu.
  - [x] `_student_rejection_reason` (Intervir) passa a recusar na fase `REACTION_WINDOW`. Ele já recusa fora de `AWAITING_COMMAND`. Conferir o caso da fila: um `student_action` que sai da fila com a janela aberta é descartado sem gastar a ação (comportamento atual). Deixar um comentário.
- [x] **T2. `ReactionSystem`** (AC: 1, 2, 4, 5, 6, 8)
  - [x] `systems/combat/reaction_system.gd` (`class_name ReactionSystem extends RefCounted`, como `CombatAI`), criado no `_init` do controlador (`reactions = ReactionSystem.new(self)`). Ele escuta `events.attack_missed` e `events.hit_landed` e não fala com a UI.
  - [x] Opções elegíveis: `eligible_options(trigger: StringName, ctx) -> Array[StringName]` devolve as skills de `state.student.active_skill_ids()` que existem no `ContentDB`, são `Kind.REACAO`, têm `trigger` igual, com `state.student_action_ready(side)`, `CombatController.student_can_pay(...)` e `state.network_mode == "local"`. Sem aluno, devolve vazio e não faz mais nada. Cada skill aparece uma vez só.
  - [x] **Depois do comando** (`attack_missed`, `hit_streak_2`): durante a resolução os ouvintes só **anotam** os gatilhos pendentes (`_pending: Array[Dictionary]` de `{trigger, ctx}`). `attack_missed` só conta com atacante `TEAM_ENEMY` e alvo do `TEAM_PLAYER`. A sequência fica em `_hit_streak: Dictionary` (CombatUnit → int): `hit_landed` de inimigo em aliada soma 1, e no 2 anota `hit_streak_2` (ctx com o atacante) e zera. `attack_missed` de inimigo contra aliada zera a sequência dele. A sequência é contada mesmo sem a skill, mas só **sem aluno** ela não é contada (nada muda sem aluno). `take_post_command_options() -> Dictionary` devolve `{options, triggers}` filtrando atacantes ainda vivos e limpa as pendências. Chamado pelo controlador no fim do `_execute` (depois do `command_resolved`, antes de `_finish_turn`/`turn_ready`). Se houver opções, abre a janela com a continuação que o `_execute` faria.
  - [x] **Antes do comando** (`technique_used`): `pre_command_options(cmd) -> Dictionary`. Comando `technique` ou `area_attack` da unidade da vez do `TEAM_ENEMY` que **vai resolver e atingir a aliada**, conferido por uma função pura do controlador, `enemy_technique_hits_player(cmd) -> bool`: não silenciada (`is_silenced`), índice válido, recurso (`has_enough_resource`), e alvo = `state.player_unit()` dentro do alcance (Técnica) ou `state.player_unit()` em `state.area_targets(...)` (área). O controlador chama isso no `_execute` **antes** do handler. Se houver opções, guarda o comando e abre a janela. A continuação executa o comando.
  - [x] Defesa aceita: o controlador marca `_pending_defense = {side, skill, attacker}` antes de rodar o comando guardado. Limpar no fim do comando, mesmo que ele não tenha resolvido.
  - [x] Pendências sem aluno ou fora do solo: `_pending` fica vazio, a janela nunca abre e a luta não muda.
- [x] **T3. Efeitos das reações** (AC: 4, 5, 6)
  - [x] `StudentSkillData.Effect`: acrescentar no fim `DEFESA_OPOSTA` e `PENALIDADE_ACERTO`. Acrescentar também `penalty_die: int` (0 = sem; dados reais). Atualizar `data/skills/defesa_rapida.tres` (`effect = DEFESA_OPOSTA`, `attack_attribute = RESISTENCIA` como atributo do teste; documentar no `##`) e `atrapalhar.tres` (`effect = PENALIDADE_ACERTO`, `penalty_die = 4`). Validação no `ContentDB` (`validate_kind`/skill): `PENALIDADE_ACERTO` exige `penalty_die` real, e `ATAQUE` em Reação exige `trigger = attack_missed`. Não amarrar demais: basta o efeito ter os campos que usa.
  - [x] **Ataque Rápido:** `resolve_student_attack(Dice.roll(20), attacker_que_errou, skill.attack_attribute, skill.damage_die, skill)` (já existe e já paga o custo e trata 1/20). Log de abertura por `tr("COMBAT.REACTION.LOG_ATTACK")` antes da rolagem.
  - [x] **Defesa Rápida:** em `use_attack` e `use_area_attack`, depois de decidir que o golpe **acerta a aliada** (no crítico e no acerto normal, nunca no 1 natural do inimigo) e **antes** do `resolve_damage`/`deal_damage`: se `_pending_defense` vale para esse atacante e esse alvo, chamar `_student_quick_defense(attacker, target, natural, terms) -> bool` (true = anulado). Total do inimigo = `natural + soma(hit_terms(attacker, target, attack.attribute_used))`. Aluno: `Dice.roll(20)` + `student.attributes.get_value(RESISTENCIA)`. Rolagem pelo `roll_made` com `kind = &"opposed"`, `actor = attacker`, `against = {label: &"defense", actor: null, actor_name: aluno, natural, terms: [RESISTENCIA], total}` e `outcome = &"nullified"` ou `&"hit"`. Anulado: log `COMBAT.REACTION.LOG_DEFENSE_WIN`, `events.attack_missed.emit({..., "kind": kind, "blocked": true})`, sem dano, sem `apply_attack_bonus_effect`, sem reflexo. Perdeu: log `LOG_DEFENSE_LOSE` e segue normal. A defesa vale para **um** golpe: na área, só para a aliada. Consumir o `_pending_defense` depois do teste (ou no 1 natural do inimigo, sem teste).
  - [x] **Atrapalhar:** `CombatUnit.hit_penalty: int = 0` (estado efêmero da luta; **não** no `CreatureData`). Na reação: paga, rola `Dice.roll(skill.penalty_die)`, soma a `hit_penalty` do atacante (`ctx.attacker`) e escreve `LOG_HINDER` com o valor. `hit_terms` acrescenta `{"label": &"HINDER", "value": -attacker.hit_penalty}` quando > 0, e assim a penalidade entra no bônus e na conta. Consumir (`hit_penalty = 0`) em `basic_attack`, `use_attack` e `use_area_attack` depois do d20, em **todos** os caminhos (1, 20, acerto, erro; na área, depois do laço). O contra-ataque garantido não rola d20 e não consome.
  - [x] Custos: todos pelo `student_can_pay`/`_student_pay`/`_student_spend` que já existem. No Ataque Rápido, o custo segue a regra do `resolve_student_attack` (20 = sem custo).
- [x] **T4. Prompt de reação na cena** (AC: 1, 2, 7, 9)
  - [x] `scenes/combat/reaction_prompt.gd` (`extends PanelContainer`, **sem** `class_name`, `preload` no `combat.gd`, UI por código em `_build_ui()`, como o `student_action_menu.gd`). Cartão `night-900` (`#141a2e`) com borda/brilho `reaction` (`#7fe3ff`, 2px, sem desfoque), título `COMBAT.REACTION.TITLE`, linha do motivo do gatilho e um `HBoxContainer` com um cartão por opção (nome, custo, efeito), cada um com um `Button` focável (`FOCUS_ALL`). Abaixo, o botão "Recusar". `open(options: Array[Dictionary])`, onde cada opção é `{skill_id, name, cost, effect, reason}` montada pelo `combat.gd`. Sinais: `accepted(skill_id: StringName)` e `declined`. `ui_cancel` recusa. Vizinhos de foco que dão a volta entre as opções e o Recusar, para o foco não escapar para a grade nem para a barra (lição da revisão da 2.4). O foco volta ao fechar. API de teste: `option_buttons()`, `is_open()`, `press(i)`, `decline()`.
  - [x] Camada: o combate é 20 e o prompt é **22** (project-context). Pode ser um `CanvasLayer` filho do combate (layer 22) com o prompt dentro, ancorado no alto ou no centro da tela pela viewport, sem pixel fixo.
  - [x] `combat.gd`: conectar `controller.reaction_window_opened`. Fechar o menu do Intervir se estiver aberto, cancelar mira e movimento pendentes (`_cancel_pending_for_student_menu`), limpar a barra de ações, escurecer 30% a HUD com `modulate = Color(0.7, 0.7, 0.7)` no fundo e na barra de ações, no log, no rótulo de turno/HP e no painel do aluno (**não** no `grid_viewport`/grade) e abrir o prompt com as opções (`tr(skill.name_key)`, `_student_cost_text(skill)`, `tr(skill.effect_key)` e o motivo do gatilho por chave `COMBAT.REACTION.REASON_*` com o nome do inimigo). Em `accepted`/`declined`: `controller.submit(CombatController.reaction_command(TEAM_PLAYER, skill_id, accept))`. Em `reaction_window_closed`: tirar o escurecido, fechar o prompt e chamar `_refresh_student_panel()`.
  - [x] `_intervene_open()` também exige fase ≠ `REACTION_WINDOW`. `_process` não move a câmera com o prompt aberto (como com o menu). O `_unhandled_input` do Intervir não faz nada com o prompt aberto.
  - [x] Turno do jogador: se a janela abrir depois de um comando do próprio jogador (o contra-ataque da criatura inimiga), a barra some enquanto a janela está aberta e volta pelo `turn_ready(unit, false)` da continuação (`_on_turn_ready` já mostra o menu).
  - [x] IA: nada novo. Ela só age no `turn_ready`, e o `_on_ai_step_timeout` já confere `AWAITING_COMMAND`. Conferir que o comando da IA que abriu a janela antes do comando não é reenviado.
- [x] **T5. Texto da rolagem** (AC: 5, 6, 9)
  - [x] `roll_text.gd`: o `defender` do oposto usa `defense.actor_name` quando `defense.actor` for nulo; `_result_text(&"nullified")` → `ROLL.RESULT_NULLIFIED`; `term_label(&"HINDER")` → `ROLL.TERM_HINDER`. Conferir o `dice_popup.gd` (cor do resultado) para o outcome novo.
- [x] **T6. Textos** (AC: 9): no `ui.csv`, as chaves `COMBAT.REACTION.TITLE` ("Reação!"), `COMBAT.REACTION.ACCEPT`, `COMBAT.REACTION.DECLINE` ("Recusar"), `COMBAT.REACTION.REASON_MISSED` ("{enemy} errou o ataque"), `COMBAT.REACTION.REASON_TECHNIQUE` ("{enemy} vai usar {attack}"), `COMBAT.REACTION.REASON_STREAK` ("{enemy} acertou 2 vezes seguidas"), `COMBAT.REACTION.LOG_ATTACK`, `LOG_DEFENSE_READY`, `LOG_DEFENSE_WIN`, `LOG_DEFENSE_LOSE`, `LOG_HINDER` ("{student} usa {action}: o próximo golpe de {enemy} leva −{amount} no acerto."), `LOG_DECLINED` (opcional), `ROLL.TERM_HINDER` ("Atrapalhar") e `ROLL.RESULT_NULLIFIED` ("dano anulado!"). Reimportar a tradução (`--headless --editor --quit`).
- [x] **T7. Testes** (AC: 10)
  - [x] `tests/systems/combat/test_combat_reactions.gd` (estado e controlador sem cena, no padrão do `test_combat_student_action.gd`, com um aluno de cada classe montado à mão). Cobrir todos os casos de regra do AC 10. Para o d20, preferir ajustar CE, esquivas e atributos, ou usar seeds conhecidas (1 → 18, 2 → 11, 24 → 1, 57 → 20) com um comentário. Para o pré-comando, montar o inimigo com uma Técnica de alcance e recurso suficientes e chamar `submit` do comando dele. Conferir `phase() == REACTION_WINDOW` e que a criatura **não** perdeu vida antes da resposta.
  - [x] `tests/scenes/combat/test_reaction_prompt.gd`: opções lado a lado (`HBoxContainer` com N botões), foco na primeira, `accepted` com a skill certa, Recusar/`ui_cancel` emite `declined`, textos literais.
  - [x] `tests/scenes/combat/test_combat_student_scene.gd` (+ casos): com um Espadachim e um inimigo forçado a errar, o prompt abre, a HUD fica com `modulate` 0.7 e a grade com 1.0, o Intervir fica desabilitado e a IA não manda comando com o prompt aberto. Aceitar gasta a ação e apaga a gema. Sem aluno, nenhum prompt.
  - [x] `tests/common/test_content_db.gd`: as 4 skills com os efeitos novos e a validação do `penalty_die`.
  - [x] `tests/scenes/combat/test_roll_text.gd`: o oposto com `actor_name` na defesa, o termo `HINDER` e o resultado `nullified`.
  - [x] Cada teste novo falharia sem o código. Suíte toda verde.
- [x] **T8. Regressão** (AC: 7, 8): `tools/smoke/run_smokes.ps1` com o hash `6dbc93124bba5bb80fe9ffd2192308f3` **sem mudança**. Rodar `--headless --editor --quit` depois do `class_name` novo e do CSV. `tools/validate_content.gd` ok. Pedir ao usuário o teste manual (ver Dev Notes).

## Dev Notes

### Escopo

- `ReactionSystem`, a fase `REACTION_WINDOW`, o comando `student_reaction`, o prompt de reação, os efeitos de Ataque Rápido, Defesa Rápida e Atrapalhar, e o termo de penalidade no acerto.
- **Fora:** o timer de 15 s e a reação em rede (8.5), escolher as 4 ativas (2.6), a sinergia (2.7), os glifos por dispositivo (9.8) e o prompt final em pixel art (9.5). A Cura Rápida já foi feita na 2.4.

### Decisões tomadas sem o usuário (seguir e registrar; a revisão pode questionar)

- **Quando a janela abre.** `attack_missed` e `hit_streak_2` abrem **depois** do comando do inimigo terminar (ponto de interrupção). Assim as funções de ataque continuam síncronas, sem `await`. `technique_used` abre **antes** do comando, na declaração, porque a Defesa Rápida precisa anular o dano antes de ele entrar. O evento `technique_used` emitido no meio do ataque continua como está (log, ouvintes), mas **não** é ele que abre a janela.
- **Defesa Rápida decidida antes do d20 do inimigo.** O jogador vê o inimigo declarar a Técnica e decide se gasta a ação. Se o inimigo errar pela CE ou tirar 1, a ação e o custo já foram (a regra do GDD: "se aceita, consome a ação"). O teste oposto só é rolado se o golpe acertaria a aliada.
- **Empate na Defesa Rápida é do atacante**, como no `CombatRules.resolve_hit` (`>=`). 20/1 natural do aluno vencem/perdem, como a defesa das criaturas.
- **"2 acertos seguidos" é por atacante e atravessa turnos.** O contra-ataque conta como acerto. O erro do mesmo atacante contra a aliada zera, e a Defesa Rápida vencida conta como erro. No disparo a sequência zera, com ou sem reação.
- **O d4 do Atrapalhar é rolado na hora da reação** (vai para o log). O valor fica guardado e aparece como termo na próxima rolagem do inimigo. Duas reações seguidas somam (não deve acontecer: 1 ação por rodada).
- **Ataque Rápido no alvo que errou.** Se o inimigo que errou morreu no mesmo comando (o contra-ataque do 1 natural dele), a opção some.

### Estado atual (lido no código)

- `systems/combat/combat_controller.gd`: o enum `Phase` tem `TURN_START, AWAITING_COMMAND, RESOLVING, TURN_END, FINISHED` e o `ALLOWED` tem `assert`. Fluxo do `submit()`: `_rejection_reason`, depois a fila `_queue`/`_draining`. O `student_action` entra na frente da fila (`push_front`) e é revalidado na saída (`at_execution`). O `_execute(cmd)` faz: `RESOLVING`, o handler, `command_resolved`, e depois `_finish_turn()` (se o handler chamou `end_turn()` → `_end_requested`) ou `AWAITING_COMMAND` + `turn_ready(unit, false)`. **É aqui que entram o pré-comando (antes do handler) e o pós-comando (antes da continuação).** O `_execute_student` tem fluxo próprio. `resolve_student_attack(natural, target, attribute, damage_die, skill)` já faz o acerto do aluno com custo, 1/20, esquiva, defesa e `deal_damage`, e o dano com `damage_die > 0` = `technique_damage(Dice.roll(die), attr)`. O `_emit_student_roll` usa `actor_name`.
- Emissões: `basic_attack` emite `attack_missed` (no 1 e no erro) e `hit_landed` (no 20 e no acerto). O `guaranteed_counter_attack` emite `hit_landed` com `kind = &"counter"`. O `use_attack` emite `technique_used` + `attack_missed`/`hit_landed`. O `use_area_attack` emite `technique_used` uma vez e `attack_missed`/`hit_landed` por alvo. O `fell_tree` emite `hit_landed` (`tree_fall`). O ReactionSystem deve ignorar `tree_fall`, que não é golpe de criatura.
- `hit_terms(attacker, target, attr)` monta os termos da conta, e `resolve_attack_hit` soma esses termos como bônus. Termo novo = entra na regra e na tela juntos.
- `CombatRules.resolve_hit(natural, bonus, dodges, ce, defending, def_natural, resistencia)`: empate do atacante.
- `systems/combat/combat_events.gd`: `attack_missed`, `hit_landed`, `technique_used`, `student_acted` (já documenta que o ReactionSystem escuta) e `roll_made` (com chaves documentadas). Atualizar o comentário do `student_acted` (`action` ganha `&"reaction"`) e do `attack_missed` (`blocked`). O cabeçalho diz "no Epic 4, o ReactionSystem": corrigir para Story 2.5.
- `resources/student/student_skill_data.gd`: `Kind {ATIVA, REACAO}`, `trigger`, `CostResource`, `Effect {NENHUM, CURA_PERCENTUAL, ATAQUE}` (comentário: "NENHUM: as reações da Story 2.5"), `attack_attribute` e `damage_die`. As 3 reações já estão em `data/skills/` com os `trigger` certos (`attack_missed`, `technique_used`, `hit_streak_2`). O Ataque Rápido já está com `effect = ATAQUE`, d6, COMBATE e VIGOR 10.
- `scenes/combat/combat.gd`: o `_build_ui()` monta o fundo, a barra de ações (`action_bar_bg`, `main_action_menu`), o log, o painel do aluno e o menu do Intervir. A grade fica no `grid_viewport`/`grid_container`. O `_intervene_open()`, o `_refresh_student_panel()`, o `_cancel_pending_for_student_menu()` e o `_process` (câmera bloqueada com o menu aberto) são o padrão a seguir. `_run_ai_turn()`/`_on_ai_step_timeout`: a IA só manda comando em `AWAITING_COMMAND`. `_on_turn_ready(unit, false)` mostra o menu do jogador ou continua a IA. O `_student_cost_text(skill)` já monta o custo.
- `scenes/combat/student_action_menu.gd`: modelo para o prompt (botões com foco e borda `star-gold`, vizinhos de foco que dão a volta, `update_options`, `press(i)`, foco devolvido ao fechar).
- `scenes/combat/roll_text.gd`: `ROLL.OPPOSED` usa `_name_of(defense.actor)`, que vem vazio para o aluno. Precisa do `actor_name`.
- O menu do Intervir mostra as reações desabilitadas ("reação: dispara sozinha", `COMBAT.STUDENT.REASON_REACTION`). Isso continua certo.

### Regra de ouro

- O aluno **não** vira `CombatUnit`. A regra mora no controlador e no `ReactionSystem`, testável sem nó. A view só mostra e manda o comando.
- A janela é uma **fase** da máquina (`REACTION_WINDOW`) com transições no `ALLOWED`, não uma flag solta.
- Dano só por `deal_damage`. Dado só pelo `Dice`, e só dados reais (d20, d6, d4). Ação e custo gastos só quando a reação acontece.
- Sem aluno, a luta é byte a byte a mesma: sem janela, sem log novo, sem rolagem a mais. A sequência do Atrapalhar não rola dado, e o `hit_terms` só muda com penalidade > 0. Hash `6dbc93124bba5bb80fe9ffd2192308f3`.
- Estado efêmero (`hit_penalty`, sequência, defesa pendente) fica no `CombatUnit`/`ReactionSystem`/controlador, nunca no `CreatureData`.

### Arquivos

- **NEW:** `systems/combat/reaction_system.gd`, `scenes/combat/reaction_prompt.gd`, `tests/systems/combat/test_combat_reactions.gd`, `tests/scenes/combat/test_reaction_prompt.gd` (+ o `.uid` de cada `.gd`).
- **UPDATE:** `systems/combat/{combat_controller,combat_events,combat_unit}.gd`, `resources/student/student_skill_data.gd`, `data/skills/{defesa_rapida,atrapalhar}.tres`, `common/content_db.gd`, `scenes/combat/{combat,roll_text}.gd` (+ `dice_popup.gd` se precisar), `data/localization/ui.csv` (+ `.translation`), `tests/common/test_content_db.gd`, `tests/scenes/combat/{test_combat_student_scene,test_roll_text}.gd`.

### Testing standards

- gdUnit4. Teste com dado chama `Dice.set_seed(n)`/`Dice.begin_combat(n)` antes. Para um acerto ou erro previsível, ajustar CE, esquivas e atributos (lembrar: **sem esquivas o golpe sempre acerta**; para forçar erro, dar esquivas ao alvo e CE alta; para forçar acerto, zerar as esquivas).
- Controlador sem nó, como em `test_combat_student_action.gd`. O `turn_gate` padrão devolve `GATE_CONTINUE`; para testar vitória, ligar um `turn_gate` que devolva `GATE_FINISHED` com `battle_outcome() != &"ongoing"`.
- Cena: seguir o `test_combat_student_scene.gd`, com locale salvo e restaurado em `before_test`/`after_test` e textos literais.
- CLI: `addons\gdUnit4\runtest.cmd --godot_binary <Godot_v4.7.2-stable_win64_console.exe> --headless --ignoreHeadlessMode -c -a res://tests` (hoje passam 444).
- **Teste manual a pedir:** Novo Jogo com **Espadachim**, esbarrar num monstro e esperar o inimigo errar. O prompt abre, a grade continua clara, o resto escurece, e A/Enter faz o aluno atacar (rolagem com o nome dele) e a gema apaga. **Defensor**: quando o inimigo usar uma Técnica, o prompt abre antes do dado e, se o teste vencer, aparece "dano anulado". **Mago**: depois de 2 acertos seguidos do mesmo inimigo, o próximo ataque dele mostra "− Atrapalhar N" na conta. Recusar com B/Esc não gasta nada. Na tecla C e no coop: sem prompt, luta como antes.

### Previous Story Intelligence (2.4)

- O comando do aluno tem validação e fim próprios (`_execute_student`), a ação só é gasta quando acontece e o pedido que não aconteceu escreve `LOG_NOT_DONE`. O `_student_acting` evita reentrância. Repetir o padrão no `_execute_reaction`.
- Lições da revisão da 2.4: o foco não pode escapar do menu (vizinhos que dão a volta, esquerda/direita presos); o foco volta ao fechar; a câmera fica bloqueada com o overlay aberto; mira e movimento pendentes são cancelados ao abrir o overlay; o custo é conferido **antes** de rolar o d20; `turn_ready` só quando algo aconteceu; o validador confere os campos novos com fixtures; os testes de cena restauram o locale; teste que passa sem o código não conta (a 2.4 teve de reescrever o teste do ponto de interrupção).
- Seeds conhecidas do primeiro d20: 1 → 18, 2 → 11, 24 → 1, 57 → 20.

### Git intelligence

- `124feb0` Story 2.4 (Intervir, `StudentSkillData`, `student_action`, menu, ritmo da IA). `fbf3aee` Story 2.3 (painel, `round_started`, `student_intervene`). Branch: `fix/derrota-troca-monstro`.

### Project Context Rules

- Prompt de reação na camada **22**, popup do dado na 23 e bolsa na 25. O combate é a 20.
- Toda ação (jogador, aluno, IA, rede) é um comando `Dictionary` por `CombatController.submit()`. As regras ficam em `CombatRules`/no controlador. Máquinas de estado são explícitas, com `assert`.
- A reação declara `trigger: StringName` no `SkillData`, e o `ReactionSystem` abre a janela (solo: espera). Vários gatilhos abrem uma janela só. Skill de reação nova não deve exigir código de combate novo além do efeito.
- Sinais em snake_case no passado, com parâmetros tipados. `CombatEvents` é por combate.
- Todo controle é uma ação no Input Map com teclado **e** controle. O combate, inclusive as reações, tem de ser jogável só com o controle (`ui_left/right/accept/cancel`).
- Classes novas de cena entram por `preload`. Versionar os `.gd.uid`. Depois de um `class_name` novo, rodar `--headless --editor --quit`.
- Layout pela viewport, sem pixel fixo. Nada depende só de cor (o motivo e o efeito vão em texto).
- Texto novo por `tr()`. Número de balanceamento vai no `BalanceConfig` (o d4 e os custos estão nos `.tres` da skill: é conteúdo). Feature que não é sincronizada fica desligada fora do solo.
- GDScript tipado, com `##` em português explicando o porquê. Commit só quando o usuário pedir.
[Source: _bmad-output/project-context.md]

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.5] (FR18, FR21, UX-DR8)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md#M1 — O aluno no combate] (reações com gatilho, a tabela das 4 skills)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/decision-log.md] (2026-11-28: a reação consome a ação única; 10 Vigor/10 Mana; o Ataque Rápido rola acerto)
- [Source: _bmad-output/planning-artifacts/game-architecture.md#P1. Janela de Reação do Aluno] (`REACTION_WINDOW`, `student_reaction`, uma janela para vários gatilhos)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/EXPERIENCE.md] (prompt de reação: um botão aceita, outro recusa; A/B, Enter/Esc; a grade congela e a HUD escurece 30%)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/DESIGN.md#Components] (`reaction-prompt`: `night-900`, brilho `reaction`; o prompt não escurece a grade)
- [Source: _bmad-output/implementation-artifacts/2-4-intervir-a-qualquer-momento.md] (Dev Notes, Review Findings)

### Review Findings

Code review (gds-code-review, 2026-12-03): Blind Hunter, Edge Case Hunter e Acceptance Auditor sobre o diff desde `124feb0`. 3 decision_needed, 10 patch, 1 defer, 11 dismissed.

- [x] [Review][Decision] Sequência do Atrapalhar: troca de criatura e contra-ataque — a sequência é só por atacante: acerta A, troca para B, acerta B = dispara. O contra-ataque garantido (sem d20) e golpes com 0 de dano também contam. Recomendado: zerar a sequência quando a criatura aliada atingida muda (mesmo `CombatUnit`, criatura diferente); contra-ataque continua contando (é acerto). — **Resolvido:** zera na troca de criatura; contra-ataque conta.
- [x] [Review][Decision] Penalidade do Atrapalhar acumula — `hit_penalty += d4`; como o contra-ataque não rola d20, ele não consome a penalidade, e dois Atrapalhar seguidos somam −2d4 no mesmo golpe. Recomendado: não acumular (fica a maior das duas). — **Resolvido:** não acumula (fica a maior).
- [x] [Review][Decision] Defesa Rápida gasta sem efeito — aceita antes do d20; se o inimigo erra, tira 1 ou a aliada é imune, a ação e os 10 Vigor somem e o log só diz "se prepara". Recomendado: manter o gasto (regra do GDD: aceita = consome) e escrever no log "a defesa não foi necessária". — **Resolvido:** mantém o gasto e loga `COMBAT.REACTION.LOG_DEFENSE_UNUSED`.
- [x] [Review][Patch] Janela abre depois da derrota/fuga e gasta recurso numa luta acabada [systems/combat/reaction_system.gd:take_post_command_options]
- [x] [Review][Patch] Reação aceita não reconfere a ação da rodada (T1) [systems/combat/combat_controller.gd:_resolve_reaction]
- [x] [Review][Patch] Resposta recusada pelo controlador trava a luta (prompt fechado, janela aberta, HUD escura) [scenes/combat/combat.gd:_on_reaction_accepted]
- [x] [Review][Patch] `REACTION_WINDOW -> FINISHED` permitido mas inalcançável; comentário promete caminho que não existe [systems/combat/combat_controller.gd:ALLOWED]
- [x] [Review][Patch] Validador não amarra efeito a gatilho/tipo (ATAQUE de reação exige `attack_missed`, T3; DEFESA_OPOSTA exige reação `technique_used`; PENALIDADE_ACERTO só em reação) [common/content_db.gd:_skill_errors]
- [x] [Review][Patch] 1 natural da área não emite `attack_missed` (AC 4: Ataque Rápido também no 1 da área) [systems/combat/combat_controller.gd:use_area_attack]
- [x] [Review][Patch] Prompt devolve o foco a um botão da barra que vai ser liberado [scenes/combat/reaction_prompt.gd:open]
- [x] [Review][Patch] Popup do dado (camada 23, alto) cobre o prompt no alto; pixel fixo no `offset_top` e texto "Usar" (`COMBAT.REACTION.ACCEPT`) sem uso [scenes/combat/combat.gd:_build_ui, scenes/combat/reaction_prompt.gd]
- [x] [Review][Patch] Desescurecer força `Color.WHITE` por cima do modulate anterior [scenes/combat/combat.gd:_set_hud_dimmed]
- [x] [Review][Patch] Testes faltando do AC 10 (silenciada, aliada fora da área/alvo, sem aluno no streak e na técnica, consumo no 20 e em técnica/área, defesa contra 20 do inimigo, defesa sem efeito bônus/reflexo e zerando a sequência, prompt sem aluno disparando gatilho, foco devolvido) e `.uid` dos testes fora do File List [tests/]
- [x] [Review][Defer] Ciclo de referência forte controlador ↔ ReactionSystem (RefCounted) [systems/combat/reaction_system.gd:_controller] — deferred, pre-existing (mesmo padrão de `CombatAI`/`CombatEffects`)
- Dismissed: 20 da Técnica bloqueado sem custo (o crítico já é gratuito); predicado da Defesa diverge do handler (o Edge Case Hunter conferiu: bate); gatilhos fora do `_run_command` (nenhum evento sai de lá); AWAITING_COMMAND momentâneo (ninguém escuta `phase_changed`); barra não reconstruída (`_continue_after_command` emite `turn_ready`); Intervir na fila descartado (sem caminho real); teste da IA "vazio" (a guarda é do controlador, é o comportamento); deriva de API privada; larguras do cartão como constante (padrão do menu da 2.4); `ctx` em `eligible_options`; `_pending_defense` sem `side`.

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (claude-opus-5-5)

### Debug Log References

- Sequências de d20 por seed (teste temporário, apagado): 0 → 4, 4; 1 → 18, 9; 3 → 5, 19; 4 → 18, 20; 24 → 1; 27 → 5, 1. Usadas nos testes da Defesa Rápida (vitória, derrota, empate, 20 e 1 do aluno, 1 do inimigo).
- `tools/validate_content.gd` é `EditorScript` e não roda com `-s`; a validação completa do conteúdo está coberta pelo `test_real_content_is_valid` (verde).

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created
- T1: `CombatController` ganhou a fase `REACTION_WINDOW` (no fim do enum) com as transições comentadas no `ALLOWED`, o comando `student_reaction` (`reaction_command`, `is_reaction_command`, validação própria) e os sinais `reaction_window_opened`/`reaction_window_closed`. O `_execute` foi dividido em `_run_command` + `_continue_after_command`: a janela abre antes do handler (Técnica/Magia inimiga) ou depois do `command_resolved` (erro, 2 acertos), e a resposta continua o fluxo de onde parou. Se a reação acaba a luta ou derruba a criatura da vez, o turno fecha pelo portão. O Intervir é recusado com a janela aberta.
- T2: `ReactionSystem` (`class_name`, `RefCounted`, criado pelo controlador). Ouve `attack_missed`/`hit_landed`, anota os gatilhos durante o comando e entrega as opções no ponto de interrupção. A sequência do Atrapalhar é por atacante, ignora `tree_fall`, zera no erro e no disparo. A Defesa Rápida vem do `pre_command_options`, com a checagem pura `enemy_technique_hits_player` (silêncio, ataque, recurso, alcance/área). Sem aluno ou fora do solo, nada é anotado.
- T3: `StudentSkillData.Effect` ganhou `DEFESA_OPOSTA` e `PENALIDADE_ACERTO`, mais o campo `penalty_die`. Defesa Rápida: Resistência no teste oposto. Atrapalhar: d4. O validador acusa reação sem efeito e penalidade com dado que não existe. Ataque Rápido reaproveita o `resolve_student_attack` (d20 + Combate, 1d6 + Combate). Defesa Rápida: `_quick_defense_blocks` em `use_attack`/`use_area_attack` (crítico e acerto, nunca no 1 do inimigo), com a regra pura `CombatRules.quick_defense_wins` (empate do atacante, 20/1 do aluno). Quando anula, emite `attack_missed` com `blocked = true`, sem dano, sem efeito bônus e sem reflexo. Atrapalhar: `CombatUnit.hit_penalty` aparece como termo `HINDER` em `hit_terms` e é consumido no próximo golpe com d20 (todos os caminhos; na área, depois do laço).
- T4: `scenes/combat/reaction_prompt.gd` (sem `class_name`, por `preload`): cartão `night-900` com borda `reaction`, opções lado a lado (`HBoxContainer`), cada uma com nome (custo), efeito e motivo. Recusar fica embaixo. O foco anda em anel entre as opções e o Recusar, e `ui_cancel` recusa. Na cena, o prompt fica numa `CanvasLayer` 22, no alto e ao centro. Quando a janela abre: o menu do Intervir fecha, a mira é cancelada, a barra de ações é limpa e a HUD fica com `modulate` 0.7 (a grade não muda). Com o prompt aberto, o Intervir e a câmera ficam bloqueados.
- T5/T6: `RollText` mostra o `actor_name` da defesa, o termo "Atrapalhar" e o resultado "dano anulado!". 15 chaves novas no `ui.csv`, tradução reimportada.
- T7: `test_combat_reactions.gd` (37), `test_reaction_prompt.gd` (7), `test_combat_student_scene.gd` (+5), `test_content_db.gd` (casos novos nos testes existentes), `test_roll_text.gd` (+1). **494 testes passam** (eram 444).
- T8: fumaças OK com o hash `6dbc93124bba5bb80fe9ffd2192308f3` sem mudança. `--headless --editor --quit` sem erro.
- **Não testado em execução:** o jogo com janela (posição e leitura do prompt, foco com controle real, a HUD escurecida vista na tela) e host/cliente coop (o código não abre janela fora do solo; coberto por teste de regra). O teste manual está nos Dev Notes.

### File List

- systems/combat/reaction_system.gd (NEW, + .uid)
- scenes/combat/reaction_prompt.gd (NEW, + .uid)
- tests/systems/combat/test_combat_reactions.gd (NEW, + .uid)
- tests/scenes/combat/test_reaction_prompt.gd (NEW, + .uid)
- tests/fixtures/content/skills/penalidade_dado_ruim.tres, tests/fixtures/content/skills/ataque_reacao_gatilho_ruim.tres, tests/fixtures/content/skills/defesa_ativa.tres (NEW)
- systems/combat/combat_controller.gd, systems/combat/combat_events.gd, systems/combat/combat_rules.gd, systems/combat/combat_unit.gd (UPDATE)
- resources/student/student_skill_data.gd (UPDATE)
- data/skills/ataque_rapido.tres, data/skills/atrapalhar.tres, data/skills/cura_rapida.tres, data/skills/defesa_rapida.tres (UPDATE)
- common/content_db.gd (UPDATE)
- scenes/combat/combat.gd, scenes/combat/roll_text.gd (UPDATE)
- data/localization/ui.csv, data/localization/ui.pt_BR.translation (UPDATE)
- tests/common/test_content_db.gd, tests/scenes/combat/test_combat_student_scene.gd, tests/scenes/combat/test_roll_text.gd (UPDATE)
- _bmad-output/implementation-artifacts/deferred-work.md (UPDATE)
- _bmad-output/implementation-artifacts/sprint-status.yaml, _bmad-output/implementation-artifacts/2-5-janela-de-reacao-e-as-4-skills-iniciais.md (UPDATE)

## Change Log

- 2026-12-03: Implementação da Story 2.5. Janela de reação do aluno (`REACTION_WINDOW`, comando `student_reaction`, `ReactionSystem`) com o prompt na camada 22 e a HUD escurecida 30% (a grade fica clara). Ataque Rápido (reação a erro), Defesa Rápida (teste oposto antes do dano, anula) e Atrapalhar (2 acertos seguidos, −1d4 no próximo golpe, termo na conta). Sem aluno a luta é a mesma (hash das fumaças igual). 50 testes novos; 494 passam.
- 2026-12-03: Ajustes da revisão. Decisões: a sequência do Atrapalhar zera na troca de criatura; a penalidade não acumula (fica a maior); a Defesa Rápida não usada mantém o gasto e ganha log. Patches: sem janela depois de luta decidida, aceite reconfere a ação, fallback quando o controlador recusa, `REACTION_WINDOW -> FINISHED` removido, validador amarra efeito a gatilho/tipo, 1 natural da área emite `attack_missed`, foco não volta a botão liberado, prompt embaixo acima da barra com botão "Usar", desescurecer devolve o modulate anterior, testes que faltavam do AC 10. Ciclo de referência controlador ↔ ReactionSystem adiado (deferred-work). 515 testes passam; hash das fumaças igual.
