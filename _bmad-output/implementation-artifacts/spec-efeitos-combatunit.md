---
title: 'Bônus de efeitos de combate calculados no CombatUnit'
type: 'bugfix'
created: '2026-11-28'
status: 'done'
baseline_commit: '3697c31'
context:
  - '{project-root}/_bmad-output/project-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/investigations/efeitos-persistentes-e-lider-sem-vida-investigation.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Camuflagem, Aceleração, Lentidão, Sobremana e Sobrevigor escrevem no `CreatureData` persistente e só revertem na expiração; os 5 caminhos de descarte (fim da luta, troca, guarda consumida para resistir, Purificação, substituição de negativo) deixam a alteração permanente na criatura domada e no save.

**Approach:** Esses bônus passam a ser **calculados a partir das guardas e do efeito negativo ativos** no `CombatUnit`; o `CreatureData` nunca é alterado, então remover a guarda/efeito por qualquer caminho remove o bônus.

## Boundaries & Constraints

**Always:**
- Esquivas efetivas = `creature.max_dodges` + 1 por Camuflagem ativa.
- Movimento efetivo = `creature.movement` + soma das Acelerações − magnitude da Lentidão ativa, mínimo 0.
- Sobremana/Sobrevigor = **reserva temporária** de N mana/vigor por guarda: o gasto consome a reserva primeiro, o resto vem do recurso base; o que sobrar some quando a guarda sai; Energização/Revigor recarregam só o recurso base. Comentário `##` dizendo que é interpretação provisória da regra do Son of History.
- Quando uma Camuflagem sai (qualquer caminho), `dodges_remaining` é limitado ao novo máximo efetivo.
- Bolsa em combate mostra o valor efetivo com o bônus da criatura ativa: `Movimentacao: 4 (3 +1)`, idem Esquivas/rodada; reserva aparece junto da barra (`Mana: 20/30 (+10 reserva)`). Fora do combate, valor base como hoje.

**Ask First:** mudar formato de save/`.tres`; mudar regras de outros efeitos.

**Never:** escrever `movement`, `max_dodges` ou `max_value` do `CreatureData` em combate; adicionar campos de bônus armazenados à parte; mexer em derrota/troca obrigatória/monstro (Sessão 1).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fim da luta com guarda ativa | Camuflagem com 1 turno, luta termina | `creature.max_dodges` inalterado | N/A |
| Troca pela bolsa | Aceleração ativa, troca | Nova criatura sem bônus; a que saiu inalterada | N/A |
| Guarda consumida para resistir | Camuflagem é `active_guards[0]`, controle "qualquer Guarda" | bônus some; `dodges_remaining` ≤ máx. efetivo | N/A |
| Purificação / substituição | Lentidão 2 ativa (mov. 3 → 1), purificada ou substituída | movimento efetivo volta a 3 | N/A |
| Lentidão maior que movimento | mov. 3, Lentidão 5 | efetivo 0; nunca negativo; base continua 3 | N/A |
| Gasto com reserva | mana 5/30, reserva 10, custo 12 | reserva 0, mana 3/30 | sem mana+reserva suficiente → botão desabilitado / "Recursos insuficientes" |
| Reserva expira | reserva 4 restante | reserva some; mana base intacta | N/A |
| Natural 20 com reserva | reserva 10, custo 4, natural 20 (alvo único ou área) | nada consumido: reserva continua 10, recurso base intacto | N/A |
| Natural 1 com reserva | reserva 3, mana 10, custo 5, natural 1 | custo gasto normalmente, reserva primeiro: reserva 0, mana 8 | N/A |

</frozen-after-approval>

## Code Map

- `scenes/combat/combat_unit.gd` -- estado por unidade; recebe os cálculos efetivos e as remoções de guarda
- `scenes/combat/combat.gd` -- aplicação (`_apply_guard` :2591, `_apply_special_effect` :3015), reversão (`_revert_expired_guard` :2711, `_revert_expired_negative_effect` :3071), leituras de movimento (:758, :1198, :1456, :1893, :1942, :3171, :3313), esquivas (:415, :1348, :1881), recursos (`_has_enough_resource`/`_spend_resource` :3365-3372), descartes (:1874, :2600, :2766-2772, :2854, :3022), bolsa (`_open_combat_bag` :1825)
- `scenes/bag_ui/bag_ui.gd` -- detalhe da criatura (:285-294), modo combate

## Tasks & Acceptance

**Execution:**
- [x] `scenes/combat/combat_unit.gd` -- adicionar `effective_max_dodges()`, `effective_movement()`, `reserve_total(kind)`, `consume_reserve(kind, amount) -> int` (devolve o que faltou) e `remove_guard_at(i)`; fazer `remove_one_guard`, `remove_guard_at` e `tick_guards_end_of_turn` limitarem `dodges_remaining` ao máximo efetivo -- bônus derivados, um ponto de clamp
- [x] `scenes/combat/combat.gd` -- Camuflagem/Aceleração/Sobremana/Sobrevigor só registram a guarda (Camuflagem mantém `dodges_remaining += 1`); Lentidão só registra o negativo; remover `_apply_temp_max_stat` e os ramos de reversão desses 5; trocar todas as leituras de `creature.movement`/`creature.max_dodges` pelos efetivos; `_has_enough_resource`/`_spend_resource` somam/consomem a reserva (MANA↔Sobremana, VIGOR↔Sobrevigor); `_consume_any_guard_to_resist` usa `remove_guard_at(0)`; passar a `CombatUnit` ativa para a bolsa -- remove toda mutação de `CreatureData`
- [x] `scenes/bag_ui/bag_ui.gd` -- novo `active_combat_unit: CombatUnit`; no detalhe da criatura ativa em combate, mostrar movimento/esquivas efetivos com bônus e a reserva junto da barra de Mana/Vigor -- requisito de exibição

**Acceptance Criteria:**
- Given qualquer combate, when ele termina por qualquer motivo, then nenhum `movement`, `max_dodges` ou `max_value` de criatura do jogador mudou.
- Given o código final, when se busca escrita nesses campos em `scenes/combat/`, then não há nenhuma.
- Given o modo cliente, when o host aplica esses efeitos, then o cliente continua funcionando só com o estado sincronizado (nada novo a sincronizar).

## Design Notes

Reserva guardada na própria entrada da guarda: `{"kind": SOBREMANA, "turns_left": t, "magnitude": restante}`. `reserve_total` = `guard_magnitude_sum`; `consume_reserve` debita das entradas mais antigas primeiro. Guardas com reserva 0 continuam até expirar (ainda contam para "qualquer Guarda").

## Verification

**Commands:**
- `"D:/Guardar/Godot_v4.7.1-stable_win64.exe/Godot_v4.7.1-stable_win64_console.exe" --headless --path . --check-only --script res://scenes/combat/combat.gd` -- expected: sem erros de parse (idem `combat_unit.gd`, `bag_ui.gd`)
- Script SceneTree temporário (scratchpad, não versionado) cobrindo as linhas da matriz em `CombatUnit` + `_spend_resource` -- expected: todas as asserções passam

**Manual checks:**
- Reproduções R3–R5 do relatório: depois da luta, a bolsa mostra os valores base e o save não muda.
  - **Executado em 2026-11-28 no jogo, todos aprovados:** R3 Camuflagem (esquivas 3 (2 +1) em combate → 2 após fuga), R4 Aceleração (movimento 5 (3 +2) → 3), R4 Sobremana (30/30 (+10 reserva), Fogo Draconico gasta a reserva primeiro → 30/30 após a luta), R5 Lentidão (movimento 1 (3 -2) → 3). Habilidade de teste no `exemplo_starter.tres` revertida.

## Review Notes (step-04)

- Revisores: blind hunter (8 achados), edge case hunter (8), acceptance auditor (3).
- **Patch aplicados:** 2 comentários `##` desatualizados (`_revert_expired_negative_effect`, `active_guards`); Roubo de Energia/Vigor passam a levar a reserva primeiro (mesma regra do gasto — antes da mudança, o bônus de Sobremana era roubável).
- **Defer:** 5 itens pré-existentes em [deferred-work.md](deferred-work.md).
- **Reject:** limite de esquivas ao expirar Camuflagem (pedido explícito); reserva zerada contando como guarda (Design Notes); `vida.max_value` em `rpc_apply_state` (sync de vida do cliente, fora dos 5 efeitos); demais achados não se confirmaram no código.
- Verificação: overworld headless sem erros; script temporário 25/25 asserções passando.

## Suggested Review Order

**Bônus derivados no CombatUnit**

- Entrada: comentário que explica por que nada mais escreve no CreatureData.
  [`combat_unit.gd:108`](../../scenes/combat/combat_unit.gd#L108)

- Esquivas e movimento efetivos a partir de guardas e Lentidão.
  [`combat_unit.gd:117`](../../scenes/combat/combat_unit.gd#L117)

- Reserva temporária: soma e débito na própria entrada da guarda.
  [`combat_unit.gd:147`](../../scenes/combat/combat_unit.gd#L147)

- Ponto único de remoção fora da expiração, com limite de esquivas.
  [`combat_unit.gd:104`](../../scenes/combat/combat_unit.gd#L104)

- Expiração por índice e limite de esquivas ao final.
  [`combat_unit.gd:203`](../../scenes/combat/combat_unit.gd#L203)

**Aplicação sem mutação**

- Sobremana vira reserva; Camuflagem só libera a esquiva da rodada.
  [`combat.gd:2614`](../../scenes/combat/combat.gd#L2614)

- Aceleração só registra a guarda.
  [`combat.gd:2677`](../../scenes/combat/combat.gd#L2677)

- Lentidão só registra o negativo.
  [`combat.gd:3046`](../../scenes/combat/combat.gd#L3046)

- Reversão reduzida às defesas temporárias.
  [`combat.gd:2711`](../../scenes/combat/combat.gd#L2711)

**Custos e roubos**

- Reserva gasta antes do recurso base.
  [`combat.gd:3384`](../../scenes/combat/combat.gd#L3384)

- Roubo de Energia leva a reserva primeiro.
  [`combat.gd:2886`](../../scenes/combat/combat.gd#L2886)

**Leituras de movimento/esquivas e descarte**

- Guarda consumida para resistir passa pelo ponto único.
  [`combat.gd:2757`](../../scenes/combat/combat.gd#L2757)

- IA não salta com movimento efetivo 0.
  [`combat.gd:3171`](../../scenes/combat/combat.gd#L3171)

- Recarga de esquivas por rodada usa o máximo efetivo.
  [`combat.gd:1348`](../../scenes/combat/combat.gd#L1348)

**Bolsa em combate**

- Bolsa recebe a unidade ativa.
  [`combat.gd:1833`](../../scenes/combat/combat.gd#L1833)

- Valores efetivos só para a criatura ativa em combate.
  [`bag_ui.gd:290`](../../scenes/bag_ui/bag_ui.gd#L290)

- Formato "4 (3 +1)".
  [`bag_ui.gd:398`](../../scenes/bag_ui/bag_ui.gd#L398)
