---
baseline_commit: 172ead8
---

# Story 6.7: Os colegas

Status: done

## Story

As a jogador,
I want ter amigos e rivais entre os alunos,
so that a rivalidade e a amizade pesem.

## Acceptance Criteria

1. **Agatha Belvedere, Guto "Bolacha", Ícaro Penna e Cássio Valmont** têm `NpcData` com as atitudes da tabela da narrativa, retrato e diálogos dos níveis 1 a 3.
2. **Conteúdo por NPC:** 3 conversas por nível, papo, missões de grau 1→2 e 2→3 e recompensas dos níveis 2 e 3, com variantes por ambição e por raça em cada nível.
3. **Cássio** só abre a amizade depois do confronto final da v1.0 (beat 12). Antes, ele está na escola e provoca, sem pontos, sem balão e sem entrar na aba Amizades.
4. **Missão da Agatha** (beat 7): da semana 2 em diante, cumprida na Vila Allegria, com um ovo como recompensa.
5. Falas fiéis às vozes da narrativa, sem adiantar acontecimentos.
6. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Agatha e a missão do segundo ovo** (AC: 1, 2, 4, 5)
- [x] **T2. Guto** (AC: 1, 2, 5)
- [x] **T3. Ícaro** (AC: 1, 2, 5)
- [x] **T4. Cássio e a trava** (AC: 1, 2, 3, 5)
- [x] **T5. Fechamento** (AC: 6)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] O confronto do beat 12 ainda não existe (Epic 10). A trava usa o id `confronto_final` em `fired_beats`; quem criar o beat usa esse id.
- [ASSUMPTION] A missão da Agatha não pode falhar, só expirar com a região.
- [ASSUMPTION] As conversas da Agatha são só de amizade; o romance da narrativa fica para o Nicolas decidir.
- [ASSUMPTION] As falas são uma primeira versão no tom do documento de narrativa, para o Nicolas revisar.

### Teste manual (fim do Epic 6)

1. Conversar com Agatha, Guto e Ícaro; fazer a missão da Agatha e ver o ovo na incubadora.
2. Falar com o Cássio e ver que a amizade não abre.

### References

- [Source: epics.md#Story 6.7]; [Source: narrative-design.md] (Supporting Characters, Antagonistas, Atitudes, beats 3, 7 e 12)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2147 casos, 0 falhas. Fumaças com o mesmo hash.
- Missão da Agatha: do dia 8 em diante; dá 210 moedas e um ovo da espécie comum do litoral.
- Cássio trancado pelo beat `confronto_final`, que ainda não existe (Epic 10).
- Lutas simuladas com uma inicial sozinha: Guto cerca de 75% a 83% de vitória; Cássio cerca de 63% a 75%, com o lobo em 6 de 20 no nível 3.
- A partitura do Ícaro fica na praia da vila: a grade da escola encheu.
- Falas revisadas na sessão principal; são uma primeira versão para o Nicolas ajustar.
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/6-7-os-colegas.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- data/dialogue/npcs/agatha_belvedere.dialogue
- data/dialogue/npcs/agatha_belvedere.dialogue.import
- data/dialogue/npcs/cassio_valmont.dialogue
- data/dialogue/npcs/cassio_valmont.dialogue.import
- data/dialogue/npcs/guto_pedreira.dialogue
- data/dialogue/npcs/guto_pedreira.dialogue.import
- data/dialogue/npcs/icaro_penna.dialogue
- data/dialogue/npcs/icaro_penna.dialogue.import
- data/localization/dialogue.csv
- data/localization/dialogue.pt_BR.translation
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/npcs/agatha_belvedere.tres
- data/npcs/cassio_valmont.tres
- data/npcs/guto_pedreira.tres
- data/npcs/icaro_penna.tres
- data/quests/agatha_segundo_ovo.tres
- project.godot
- resources/npc/npc_data.gd
- resources/quest/quest_data.gd
- resources/school/school_layout.gd
- scenes/common/npc_actor.gd
- scenes/common/npc_talk_flow.gd
- scenes/dialogue/npc_portrait.gd
- scenes/notebook/friends_page.gd
- systems/quests/quests.gd
- systems/social/dialogue_catalog.gd
- systems/social/friendship.gd
- tests/common/test_school_npcs.gd
- tests/scenes/test_closed_friendship.gd
- tests/scenes/test_closed_friendship.gd.uid
- tests/scenes/test_school_hub_npcs.gd
- tests/systems/quests/test_agatha_quest.gd
- tests/systems/quests/test_agatha_quest.gd.uid
- tests/systems/quests/test_quests.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
