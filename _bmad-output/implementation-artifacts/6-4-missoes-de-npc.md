---
baseline_commit: 2aef095
---

# Story 6.4: Missões de NPC

Status: done

## Story

As a jogador,
I want missões que pagam e às vezes falham,
so that eu tenha objetivos na região.

## Acceptance Criteria

1. **Autoload `Quests`** e `QuestData` com `region_id`. Sete tipos: derrotar, entregar item, achar ninho, escoltar, questionário, encontrar um lugar, falar com pessoas (FR50).
2. **Recompensa** em moedas maior que a mesada, ou em itens (ou ovo). O validador cobra.
3. **Estados** disponível → ativa → concluída, falhada ou expirada (FR51), com `quest_state_changed`.
4. **Falha.** O jogador indeniza o NPC com o próprio dinheiro; o saldo pode ficar negativo. Com dívida, as compras são recusadas e o HUD mostra o saldo negativo.
5. **Expiração.** Em `GameEvents.region_closed`, as ativas e disponíveis daquela região passam a "expirada", esteja o jogador onde estiver (FR45).
6. **Aba Missões** do Caderno: lista por estado, com objetivo, progresso, recompensa e prazo.
7. **Calendário** marca a partir de 7 dias antes as missões que vão expirar.
8. **Conteúdo.** Uma missão de cada tipo na Vila Allegria.
9. **Save** guarda estados e progresso; save antigo e dados estragados abrem com o padrão.
10. Teclado, controle e mouse, em 640×360 e 1152×648. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Dados, estado, autoload e validador** (AC: 1, 2, 3, 5, 9)
- [x] **T2. Os sete tipos** (AC: 1)
- [x] **T3. Oferta, conclusão e falha no mapa** (AC: 3, 4)
- [x] **T4. Aba Missões e Calendário** (AC: 6, 7)
- [x] **T5. Conteúdo da Vila Allegria** (AC: 8)
- [x] **T6. Fechamento** (AC: 10)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Falham: escolta (desmaiar ou sair da região no meio), questionário (acertos abaixo do mínimo) e missão com prazo vencido. As outras só expiram.
- [ASSUMPTION] Missão falhada ou expirada não volta.
- [ASSUMPTION] A dívida só bloqueia compras, porque o GDD deixa em aberto o que ela bloqueia. A mesada e as recompensas a abatem.
- [ASSUMPTION] Expirar não cobra indenização.
- O segundo ovo, da missão da Agatha (beat 7), entra na 6.7; aqui a recompensa em ovo já funciona.

### Teste manual (fim do Epic 6)

1. Aceitar e cumprir uma missão de cada tipo na Vila Allegria.
2. Falhar uma escolta sem moedas e ver o saldo negativo.
3. Deixar a região fechar com uma missão ativa e ver "expirada" no Caderno.

### References

- [Source: epics.md#Story 6.4]; FR45, FR50, FR51, FR52; [Source: game-architecture.md] (P4); [Source: gdd.md] (Missões de NPC)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2117 casos, 0 falhas. Fumaças com o mesmo hash.
- Uma missão ativa por quem dá. Falhada ou expirada não volta.
- A dívida só bloqueia compras; a mesada e as recompensas a abatem.
- Enquanto a barraca tem missão, abrir a loja pede uma escolha a mais.
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/6-4-missoes-de-npc.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- common/game_events.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/quests/barraca_recado.tres
- data/quests/menino_ninho.tres
- data/quests/menino_pedra.tres
- data/quests/moradora_passeio.tres
- data/quests/moradora_perguntas.tres
- data/quests/pescador_rede.tres
- data/quests/pescador_sede.tres
- project.godot
- resources/player/player.gd
- resources/quest/quest_data.gd
- resources/quest/quest_data.gd.uid
- resources/quest/quest_state.gd
- resources/quest/quest_state.gd.uid
- scenes/common/npc_actor.gd
- scenes/common/npc_talk_flow.gd
- scenes/common/quest_flow.gd
- scenes/common/quest_flow.gd.uid
- scenes/common/quest_mark.gd
- scenes/common/quest_mark.gd.uid
- scenes/common/quest_text.gd
- scenes/common/quest_text.gd.uid
- scenes/lessons/quiz_ui.gd
- scenes/notebook/calendar_page.gd
- scenes/notebook/notebook_ui.gd
- scenes/notebook/quests_page.gd
- scenes/notebook/quests_page.gd.uid
- scenes/region/escort_companion.gd
- scenes/region/escort_companion.gd.uid
- scenes/region/region.gd
- scenes/region/region_npc.gd
- scenes/school/school_hub.gd
- systems/economy/economy.gd
- systems/quests/quest_rules.gd
- systems/quests/quest_rules.gd.uid
- systems/quests/quests.gd
- systems/quests/quests.gd.uid
- systems/save/save_serializer.gd
- tests/scenes/test_quest_flow.gd
- tests/scenes/test_quest_flow.gd.uid
- tests/scenes/test_region_closed.gd
- tests/scenes/test_region_shop.gd
- tests/systems/economy/test_economy.gd
- tests/systems/quests/test_quests.gd
- tests/systems/quests/test_quests.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
