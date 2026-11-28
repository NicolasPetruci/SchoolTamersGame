---
title: 'Derrota, troca obrigatória e monstro selvagem persistente'
type: 'bugfix'
created: '2026-11-28'
status: 'draft'
context:
  - '{project-root}/_bmad-output/project-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/investigations/efeitos-persistentes-e-lider-sem-vida-investigation.md'
---

> **Bloqueada:** só começar depois que a Sessão 2 (`fix/efeitos-combatunit`, `spec-efeitos-combatunit.md`) for mergeada na `main`. Então criar a branch `fix/derrota-troca-monstro` a partir da `main` atualizada e retomar o planejamento (step-02) desta spec.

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

_A preencher no step-02, depois do merge da Sessão 2 (as linhas de `combat.gd` vão mudar)._

Pontos de partida conhecidos pela investigação: `scenes/main/main.gd` (`_on_wild_monster_bumped`, `_on_combat_finished`, `_on_client_combat_finished`, `_on_heal_confirmed`, `_spawn_healer_npc`), `scenes/combat/combat.gd` (`start_combat`, `_check_victory`, `_deal_damage`, `_try_flee`, `_swap_active_creature`, `_apply_victory_xp`), `scenes/wild_monster/wild_monster.gd` (`_triggered`, `_check_player_bump`), `scenes/bag_ui/bag_ui.gd` (modo combate).

## Tasks & Acceptance

_A preencher no step-02._

## Spec Change Log
