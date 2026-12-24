---
baseline_commit: f8793e1
---

# Story 5.2: Encontros escondidos por período

Status: done

## Story

As a jogador,
I want encontrar criaturas diferentes de manhã, de tarde e de noite,
so that explorar em cada período valha a pena.

## Acceptance Criteria

1. **Ecossistema.** `EcosystemData` do litoral com 16 espécies: 4 da manhã, 4 da tarde, 4 da noite e 4 de qualquer período, sem repetição.
2. **Encontro.** Andar no mato pode começar uma luta sem aviso visível antes. A espécie sai das 8 possíveis no período atual (4 dele e 4 de qualquer). Os acompanhantes do grupo misto saem do mesmo sorteio.
3. **Sem monstros visíveis** na região solo.
4. **Taxa.** A chance por célula de mato e as células de folga ficam no `BalanceConfig`. A folga vale na chegada e depois de cada luta. Parado não há encontro; fora do mato também não.
5. **Espécies provisórias.** As 16 existem no ContentDB com ids estáveis, para o bestiário trocar o conteúdo sem quebrar save.
6. **O que já existia continua.** Vitória, fuga, derrota com desmaio, XP, conversa, Caderno e viagem. Nenhum encontro começa com tela, conversa ou viagem abertas.
7. **Multiplayer e fumaças** seguem com o monstro visível do `main.tscn`, com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).
8. Testes gdUnit4; suíte verde.

## Tasks / Subtasks

- [x] **T1. EcosystemData e as 16 espécies provisórias** (AC: 1, 5)
- [x] **T2. Sorteio do encontro** (AC: 2, 4)
- [x] **T3. Encontros na região, sem monstros visíveis** (AC: 2, 3, 6, 7)
- [x] **T4. Fechamento** (AC: 8)

## Dev Notes

### Decisões e suposições

- O Project Lead aprovou usar as criaturas atuais no lugar do bestiário, com ids fixos (2026-12-24).
- Ids: `litoral_manha_1` a `_4`, `litoral_tarde_*`, `litoral_noite_*`, `litoral_qualquer_*`. O nome mostra que é provisória.
- [ASSUMPTION] Chance de 4% por célula nova de mato e folga de 8 células (o plano dizia 8% e 4; ver Completion Notes). As 8 espécies do período têm o mesmo peso.
- O `main.tscn` guarda o monstro visível porque a luta em dupla do multiplayer só começa pelo esbarrão.
- Ninhos e ovos são da 5.3.

### Teste manual (fim do Epic 5)

1. Andar no mato de manhã, de tarde e de noite e ver os nomes do período.
2. Fugir e ver que a próxima luta não começa em seguida.
3. Sentir se a taxa está boa e ajustar no `balance.tres`.

### References

- [Source: epics.md#Story 5.2]; FR41, FR42, FR15; [Source: game-architecture.md] (`resources/region/`, `systems/exploration/EncounterTable`)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead.
- Suíte: 1764 casos, 0 falhas, 0 órfãos (eram 1729). Fumaças OK com o mesmo hash.
- Taxa: com 8% e folga 4, a simulação deu um encontro a cada 16 células, ou 3,7 s andando no mato. Ficou em 4% e folga 8: média calculada de 33 células, ou cerca de 7 s.
- Espécies provisórias: cópias do slime (Nv 3), do lobo sombrio (Nv 5) e da fera vermelha (Nv 2).
- A derrota no encontro escondido desmaia, como no esbarrão.
- O começo da luta do main.gd foi reorganizado. A luta em dupla não foi testada com duas instâncias.

### File List

- common/content_db.gd
- data/balance/balance.tres
- data/regions/region_1/ecosystem_litoral.tres
- data/regions/region_1/litoral.tres
- data/species/litoral/litoral_manha_1.tres
- data/species/litoral/litoral_manha_2.tres
- data/species/litoral/litoral_manha_3.tres
- data/species/litoral/litoral_manha_4.tres
- data/species/litoral/litoral_noite_1.tres
- data/species/litoral/litoral_noite_2.tres
- data/species/litoral/litoral_noite_3.tres
- data/species/litoral/litoral_noite_4.tres
- data/species/litoral/litoral_qualquer_1.tres
- data/species/litoral/litoral_qualquer_2.tres
- data/species/litoral/litoral_qualquer_3.tres
- data/species/litoral/litoral_qualquer_4.tres
- data/species/litoral/litoral_tarde_1.tres
- data/species/litoral/litoral_tarde_2.tres
- data/species/litoral/litoral_tarde_3.tres
- data/species/litoral/litoral_tarde_4.tres
- resources/balance/balance_config.gd
- resources/region/ecosystem_data.gd
- resources/region/ecosystem_data.gd.uid
- resources/region/region_map_data.gd
- scenes/main/main.gd
- scenes/region/region.gd
- scenes/wild_monster/wild_monster.gd
- systems/exploration/encounter_builder.gd
- systems/exploration/encounter_table.gd
- systems/exploration/encounter_table.gd.uid
- tests/scenes/test_region_encounters.gd
- tests/scenes/test_region_encounters.gd.uid
- tests/scenes/test_region_map.gd
- tests/systems/exploration/test_encounter_table.gd
- tests/systems/exploration/test_encounter_table.gd.uid
- tools/validate_content.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: T1 a T4 concluídas. Status → done.
