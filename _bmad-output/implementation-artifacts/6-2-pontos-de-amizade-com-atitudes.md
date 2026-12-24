---
baseline_commit: acf5ee5
---

# Story 6.2: Pontos de amizade com atitudes

Status: done

## Story

As a jogador,
I want que a minha raça e a minha ambição pesem nas amizades,
so that cada NPC reaja a quem eu sou.

## Acceptance Criteria

1. **Tabela (FR46).** `FriendshipRules.points_for(tier, aversions, affinities)` segue o GDD: base −1/0/+1; 1 aversão −2/−1/+1; 1 afinidade −1/+1/+2; 2 aversões −4/−2/+1; 2 afinidades −1/+2/+4; aversão + afinidade se anulam. Teste de cada linha; números no `BalanceConfig`.
2. **Atitudes.** Raça e ambição do aluno contra o `NpcData`; a aversão de raça some a partir do nível 5.
3. **Conversas por dia (FR48).** Só 1 conversa por NPC por dia vale pontos; no toque de recolher até 3 NPCs, nos outros períodos 1.
4. **Conversa que não vale pontos** é um papo curto, sem escolha: não gasta as conversas do nível nem ilude o jogador.
5. **Sinal discreto.** O NPC cuja conversa ainda vale tem um balãozinho sobre a cabeça. O ícone no retrato segue o sinal dos pontos ganhos, sem número.
6. **Saldo** nunca abaixo de 0.
7. **Save.** Saldo, conversas do dia e rodízio voltam; save antigo e dados estragados abrem com o padrão.
8. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Regras e balança** (AC: 1, 2, 6)
- [x] **T2. `FriendshipState`, autoload `Friendship` e save** (AC: 3, 6, 7)
- [x] **T3. Papo sem pontos** (AC: 4)
- [x] **T4. Balão e ícone** (AC: 5)
- [x] **T5. Fechamento** (AC: 8)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] A conversa só gasta o limite quando o jogador responde.
- [ASSUMPTION] O limite por período vale também para NPC fora da escola.
- [ASSUMPTION] Uma resposta neutra que rende ou tira pontos por causa das atitudes mostra o ícone correspondente.
- Limiares, trava e subida de nível são da 6.3; aqui todo mundo está no nível 1.

### Teste manual (fim do Epic 6)

1. Conversar com o Teo e ver o balão sumir; falar de novo e ver só o papo curto.
2. Virar o dia e ver o balão voltar. À noite, conversar com 3 NPCs e ver o quarto sem balão.
3. Salvar, carregar e conferir que o limite do dia continua.

### References

- [Source: epics.md#Story 6.2]; FR46, FR47, FR48; [Source: game-architecture.md] (P3); [Source: narrative-design.md] (Atitudes)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2034 casos, 0 falhas. Fumaças com o mesmo hash.
- O ícone do retrato segue o sinal dos pontos; a caixa não conhece a amizade.
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/6-2-pontos-de-amizade-com-atitudes.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- common/game_events.gd
- data/balance/balance.tres
- data/dialogue/npcs/teo_malaquias.dialogue
- data/localization/dialogue.csv
- data/localization/dialogue.pt_BR.translation
- project.godot
- resources/balance/balance_config.gd
- resources/player/player.gd
- resources/social/friendship_state.gd
- resources/social/friendship_state.gd.uid
- resources/social/npc_friendship_state.gd
- resources/social/npc_friendship_state.gd.uid
- scenes/common/npc_actor.gd
- scenes/dialogue/dialogue_box.gd
- scenes/dialogue/npc_portrait.gd
- scenes/school/school_hub.gd
- systems/save/save_serializer.gd
- systems/social/dialogue_catalog.gd
- systems/social/dialogue_context.gd
- systems/social/friendship.gd
- systems/social/friendship.gd.uid
- systems/social/friendship_rules.gd
- systems/social/friendship_rules.gd.uid
- tests/common/test_content_db.gd
- tests/scenes/test_dialogue_box.gd
- tests/scenes/test_school_hub_npcs.gd
- tests/systems/social/test_dialogue_catalog.gd
- tests/systems/social/test_friendship.gd
- tests/systems/social/test_friendship.gd.uid
- tests/systems/social/test_friendship_rules.gd
- tests/systems/social/test_friendship_rules.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
