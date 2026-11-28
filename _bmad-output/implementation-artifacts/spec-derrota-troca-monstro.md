---
title: 'Derrota, troca obrigatória e monstro selvagem persistente'
type: 'bugfix'
created: '2026-11-28'
status: 'done'
baseline_commit: '36ddc78'
context:
  - '{project-root}/_bmad-output/project-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/investigations/efeitos-persistentes-e-lider-sem-vida-investigation.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Uma derrota deixa a criatura domada com vida 0 e todo esbarrão seguinte vira derrota instantânea que ainda apaga o monstro do mapa (investigação H2, Findings 4, 7, 8); o banco de criaturas é ignorado quando a ativa cai.

**Approach:** Combate solo escolhe a primeira criatura viva, troca obrigatória ao cair, derrota só com o time inteiro caído (desmaio com cura e retorno ao curandeiro) e monstro removido só na vitória, com recarga nos outros casos.

## Boundaries & Constraints

**Always:**
- Combate solo coloca em campo a **primeira criatura viva** do time.
- Nenhuma criatura viva ao esbarrar → **não inicia a luta**: mostrar o aviso "Seus monstros estao sem forcas. Procure o curandeiro." e dar recarga ao monstro. Sem desmaio automático no esbarrão.
- Três resultados de luta:
  - **Vitória:** XP como hoje; monstro removido do mapa.
  - **Fuga (botão Fugir):** luta acaba, **sem XP**, sem desmaio; monstro fica e entra em recarga.
  - **Derrota total** (todas as criaturas caídas): o jogador desmaia — volta para perto do curandeiro com o time totalmente curado (mesma cura de `main.gd:_on_heal_confirmed`); monstro fica e entra em recarga.
- **Recarga do monstro:** 5 s sem poder iniciar luta, monstro semitransparente durante esse tempo.
- **Ativa cai com banco vivo:** escolha **obrigatória** de substituta, sem gastar ação bônus, aberta na hora da queda (inclusive no turno do inimigo), com o combate pausado até a escolha.
  - A substituta entra **na mesma célula** e **na mesma posição da iniciativa**; efeitos, guardas e estado de batalha da anterior são limpos.
  - Se a queda acontecer no **próprio turno** da criatura que caiu, a substituta **não age nesse turno**; segue o próximo da ordem.
- **Portal do Fim** na criatura ativa do jogador = saída de campo: abre a escolha de substituta se houver banco vivo; senão a luta acaba como **fuga**. Registrar num comentário `##` que é uma interpretação da regra do Son of History para combate com time.
- **Coop (host/cliente):** escolha de substituta e desmaio **desabilitados**; a regra do monstro (só sai na vitória; recarga na derrota/fuga) **é executada no host**.
- **Debug (tecla C):** mantém o comportamento atual.

**Ask First:**
- Qualquer mudança no formato de save ou nos `.tres`.
- Qualquer efeito de derrota além dos listados (perda de item, XP, dinheiro).

**Never:**
- Reintroduzir mutação de `CreatureData` para estado de batalha (ver Sessão 2).
- Sincronizar troca/desmaio no coop nesta sessão.

</frozen-after-approval>

## Code Map

- `scenes/combat/combat.gd` -- `signal finished(victory)` (:5); `start_combat` pega `player_creatures[0]` sem checar vida e põe mortas no banco (:363-378); `_start_next_turn` pula unidades mortas (:1086-1102) e chama `_check_victory` (:1351-1380), que não distingue fuga de derrota; `_deal_damage` Portal do Fim seta `has_fled` (:2074-2082); `_try_flee` (:3092); `_swap_active_creature` exige ação bônus (:1859-1884); `_open_combat_bag` (:1825-1852). Sem `await` no combate: pausar = não avançar o turno.
- `scenes/combat/combat_unit.gd` -- `is_alive()` = viva e não fugiu (:182); `reset_battle_state()` não zera `has_fled`.
- `scenes/main/main.gd` -- `_on_wild_monster_bumped` (:271-306, solo em :304); `_on_combat_finished` ignora `_victory` e sempre faz `queue_free` do monstro (:363-379); `_on_heal_confirmed` (:171-181); `_spawn_healer_npc` em `_grid_to_iso(grid_size - 3, 3)` (:116-121); diálogo modal de referência em `_show_heal_confirmation` (:125-167, layer 15).
- `scenes/wild_monster/wild_monster.gd` -- `_triggered` nunca volta a false (:16, :79); `_check_player_bump` só no host/solo (:26-30, :76-82); `_draw` (:84-87).
- `scenes/bag_ui/bag_ui.gd` -- botões Fechar/Salvar (:129-139); botão de troca para qualquer criatura do banco, sem checar vida (:223-227).

## Tasks & Acceptance

**Execution:**
- [x] `scenes/combat/combat_unit.gd` -- `reset_battle_state()` também zera `has_fled` -- a substituta de quem saiu pelo Portal do Fim entra em campo.
- [x] `scenes/combat/combat.gd` -- (1) `enum Outcome { VITORIA, FUGA, DERROTA }` + `var outcome`, setado antes de emitir `finished`; `_check_victory` dá FUGA se a unidade do jogador fugiu (`has_fled`), DERROTA se caiu. (2) Local: `start_combat` usa a primeira criatura viva; banco = as demais. (3) `_try_flee` com sucesso do jogador marca fuga por escolha (encerra como FUGA, sem troca). (4) Local, no início de `_start_next_turn`: se a unidade do jogador não está viva, não fugiu por escolha e há criatura viva no banco → abre a bolsa em modo troca obrigatória e retorna sem avançar; ao escolher, troca (núcleo comum com `_swap_active_creature`, sem gastar ação bônus) e chama `_start_next_turn()`. Enquanto espera, ignora cliques de célula e menu. (5) Troca rejeita criatura sem vida. (6) Comentário `##` no Portal do Fim sobre a interpretação. -- causa raiz e troca obrigatória.
- [x] `scenes/bag_ui/bag_ui.gd` -- modo `forced_swap`: esconde Fechar/Salvar e itens, título "Escolha a proxima criatura"; em qualquer modo de combate, botão de troca só para criaturas vivas. -- escolha obrigatória sem fuga pela UI.
- [x] `scenes/wild_monster/wild_monster.gd` -- `start_cooldown(seconds)`: `_triggered = false`, ignora esbarrão enquanto durar, semitransparente (`modulate.a`) e volta ao normal no fim. -- recarga de 5 s.
- [x] `scenes/main/main.gd` -- (1) solo, ao esbarrar sem criatura viva: aviso modal (padrão de `_show_heal_confirmation`, botão OK) + recarga, sem luta. (2) `_on_combat_finished`: monstro nulo (debug C) = como hoje; VITORIA remove; FUGA recarga; DERROTA em solo = recarga + desmaio. Host usa `victory` (true remove, false recarga). (3) Extrair `_heal_team()` de `_on_heal_confirmed`; desmaio = `_heal_team()` + avatar na célula ao lado do curandeiro (`_grid_to_iso(grid_size - 4, 3)`, presa por `IsoGrid.clamp_to_bounds`) + aviso "Voce desmaiou e acordou perto do curandeiro.". -- três resultados e recarga.

**Acceptance Criteria:**
- Given a primeira criatura do time com vida 0 e outra viva, when esbarrar, then a luta começa com a criatura viva.
- Given nenhuma criatura viva, when esbarrar, then aparece o aviso, não há luta e o monstro fica semitransparente por 5 s sem iniciar luta.
- Given a ativa cai (no turno do jogador ou do inimigo) com banco vivo, when a queda resolve, then o combate pausa na escolha obrigatória; a escolhida entra na mesma célula, sem efeitos da anterior, e não age se a queda foi no próprio turno.
- Given a ativa sai pelo Portal do Fim, when há banco vivo, then abre a escolha; sem banco vivo, then a luta termina como fuga.
- Given Fugir com sucesso, then sem XP, sem desmaio, monstro fica em recarga.
- Given todas as criaturas caídas, then o jogador aparece ao lado do curandeiro com o time curado e o monstro fica em recarga.
- Given vitória, then XP como hoje e o monstro some.
- Given coop (host), when a luta termina sem vitória, then o monstro fica no host com recarga; sem escolha de troca nem desmaio.

## Design Notes

- Inimigo fugindo (Portal do Fim do selvagem) segue contando como vitória com XP, como hoje.
- Pausar no início de `_start_next_turn` cobre queda por dano, área, veneno e no turno inimigo: a ação termina, e o próximo turno só avança depois da escolha. Como o índice ainda não avançou para a unidade do jogador, "não age no próprio turno" sai de graça.
- Já existente, fora do escopo: no coop o cliente nunca remove a cópia do monstro (sem RPC de despawn).

## Verification

**Commands:**
- `"D:/Guardar/Godot_v4.7.1-stable_win64.exe/Godot_v4.7.1-stable_win64_console.exe" --headless --path . --quit-after 120` -- expected: sem erros de script.

**Manual checks:**
- Rodar no jogo cada critério de aceite (solo); coop host + cliente para o último. Tecla C continua como hoje.

## Review Notes (step-04)

- Revisores: blind hunter (10 achados), edge case hunter (8), acceptance auditor (9). Sem intent_gap nem bad_spec.
- **Patch aplicados:** (1) `_check_victory` checa vitória antes da derrota — nocaute duplo com banco vivo dava DERROTA/desmaio; (2) recarga do monstro só re-arma o esbarrão depois que o jogador sai do raio — parado ao lado, a luta recomeçava sozinha após 5 s; (3) `_spawn_scenery` não põe pedra/árvore na célula do curandeiro nem na de despertar do desmaio.
- **Defer:** 4 itens em [deferred-work.md](deferred-work.md) (Espaço abre a bolsa do overworld em combate; XP para criaturas caídas; retorno de quem saiu pelo Portal do Fim; cópia do monstro no cliente coop).

## Suggested Review Order

**Resultado da luta (ponto de entrada)**

- O combate passa a dizer vitória, fuga ou derrota; o main decide o monstro por isso.
  [`combat.gd:11`](../../scenes/combat/combat.gd#L11)

- Vitória antes da derrota: nocaute duplo conta como vitória.
  [`combat.gd:1399`](../../scenes/combat/combat.gd#L1399)

- Fugir com sucesso marca fuga por escolha, que encerra sem abrir troca.
  [`combat.gd:3239`](../../scenes/combat/combat.gd#L3239)

**Troca obrigatória**

- Pausa no início do turno: cobre queda por dano, veneno e no turno inimigo.
  [`combat.gd:1128`](../../scenes/combat/combat.gd#L1128)

- Condições da troca: só solo, jogador caiu ou saiu, banco vivo, inimigo vivo.
  [`combat.gd:1960`](../../scenes/combat/combat.gd#L1960)

- Abre a bolsa sem saída; a escolha troca sem gastar ação bônus e retoma o turno.
  [`combat.gd:1979`](../../scenes/combat/combat.gd#L1979)

- Núcleo comum das trocas voluntária e obrigatória; recusa criatura sem vida.
  [`combat.gd:1944`](../../scenes/combat/combat.gd#L1944)

- Portal do Fim do jogador = sair de campo (interpretação registrada).
  [`combat.gd:2205`](../../scenes/combat/combat.gd#L2205)

- Substituta de quem fugiu pelo Portal precisa poder agir: zera `has_fled`.
  [`combat_unit.gd:170`](../../scenes/combat/combat_unit.gd#L170)

- Bloqueios de clique/menu enquanto a escolha está aberta.
  [`combat.gd:771`](../../scenes/combat/combat.gd#L771)

**Primeira criatura viva**

- Combate solo começa com a primeira viva; causa raiz do líder com vida 0.
  [`combat.gd:390`](../../scenes/combat/combat.gd#L390)

- Esbarrão sem criatura viva não abre luta: aviso + recarga.
  [`main.gd:355`](../../scenes/main/main.gd#L355)

**Fim da luta no overworld**

- Monstro só some na vitória; fuga/derrota dão recarga; derrota solo desmaia.
  [`main.gd:447`](../../scenes/main/main.gd#L447)

- Desmaio: cura o time e acorda ao lado do curandeiro.
  [`main.gd:240`](../../scenes/main/main.gd#L240)

- Cura extraída do curandeiro para ser a mesma do desmaio.
  [`main.gd:186`](../../scenes/main/main.gd#L186)

- Célula do curandeiro e a de despertar ficam sem pedra/árvore.
  [`main.gd:544`](../../scenes/main/main.gd#L544)

**Recarga do monstro**

- 5 s semitransparente e só re-arma depois que o jogador sai do raio.
  [`wild_monster.gd:84`](../../scenes/wild_monster/wild_monster.gd#L84)

- Laço que respeita a recarga e a espera do jogador sair.
  [`wild_monster.gd:75`](../../scenes/wild_monster/wild_monster.gd#L75)

**Periféricos**

- Modo de escolha obrigatória da bolsa: sem Fechar/Salvar, sem abas de item.
  [`bag_ui.gd:79`](../../scenes/bag_ui/bag_ui.gd#L79)

- Criaturas caídas aparecem como "[sem forcas]" e sem botão de troca.
  [`bag_ui.gd:230`](../../scenes/bag_ui/bag_ui.gd#L230)

- Aviso modal reaproveitado (sem empilhar).
  [`main.gd:199`](../../scenes/main/main.gd#L199)
