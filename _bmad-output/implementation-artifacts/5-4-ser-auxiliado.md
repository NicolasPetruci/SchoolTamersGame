---
baseline_commit: 3d8f323
---

# Story 5.4: Ser auxiliado

Status: done

## Story

As a jogador,
I want que uma criatura selvagem às vezes lute do meu lado,
so that o ecossistema pareça vivo.

## Acceptance Criteria

1. **Rivalidade.** Num encontro selvagem com 2 ou mais inimigos e duas espécies rivais presentes, uma delas troca de lado no começo da luta, antes do primeiro turno. Só uma por luta.
2. **Carisma.** A skill "Apaziguar" do aluno faz um teste de 1d20 + Carisma contra a CD, em rolagem visível. No sucesso, o alvo passa a ajudar; na falha, nada muda. As duas gastam a ação da rodada e o custo.
3. **Ajudante.** Luta sozinha (IA) contra as outras selvagens até o fim e depois foge, sem ser domada. Não entra no time, no banco, na troca, na cura do aluno, nas reações nem na sinergia.
4. **Fim da luta.** O ajudante não segura a luta: com a criatura do jogador fora e o banco sem substituta, é derrota ou fuga, como hoje. Sem inimigos em pé, é vitória.
5. **Recompensa.** Quem mudou de lado não dá XP nem ovo.
6. **Visual.** O ajudante se distingue da criatura do jogador e dos inimigos por cor e forma, e a HUD diz de que lado está. O desenho do sexo continua.
7. **Onde vale.** Só em luta selvagem no solo. Multiplayer, luta de aula e fumaças seguem iguais, com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).
8. **Obter a skill.** A aula de Psicologia ensina "Apaziguar".
9. Testes gdUnit4; suíte verde.

## Tasks / Subtasks

- [x] **T1. Dados: rivais, CD e a skill** (AC: 1, 2, 8)
- [x] **T2. Troca de lado e o ajudante nas regras do combate** (AC: 1, 3, 4, 5, 7)
- [x] **T3. Apaziguar no Intervir e o visual do ajudante** (AC: 2, 6)
- [x] **T4. Fechamento** (AC: 9)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Rivais provisórios: as espécies com base no lobo sombrio contra as com base na fera vermelha. O bestiário define os pares finais.
- [ASSUMPTION] A rivalidade presente sempre dispara. A raridade vem do grupo misto (20%). O sorteio decide qual das duas espécies ajuda.
- [ASSUMPTION] CD = 12 + metade do nível do alvo (`charm_dc_base`, `charm_dc_per_level`). Custo de 10 da Energia da classe, como as outras skills.
- [ASSUMPTION] Apaziguar pede 2 ou mais inimigos em pé (o GDD diz "se vira contra as outras") e um ajudante por vez. Assim ela não vence a luta sozinha.
- "Foge depois" é uma linha no log, sem tela nova.

### Teste manual (fim do Epic 5)

1. Lutar contra grupos mistos até ver uma rival mudar de lado.
2. Aprender Apaziguar em Psicologia, usar e ver a rolagem.
3. Perder a criatura com o ajudante em pé e ver a luta acabar.

### References

- [Source: epics.md#Story 5.4]; FR23; [Source: gdd.md] (Ser auxiliado); [Source: game-architecture.md] (`side_switch`, `rivals`)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead.
- Suíte: 1852 casos, 0 falhas, 0 órfãos (eram 1796). Fumaças OK com o mesmo hash.
- Todos os usos de "time do jogador" no combate foram revistos: `CombatState.is_player_creature` separa a criatura do jogador do ajudante.
- 200 lutas inteiras simuladas por IA, com sementes, sem travar.
- Par rival em 4,2% (manhã), 5,8% (tarde) e 5,9% (noite) dos encontros.
- Corrige a crista e a cauda da 5.3, que apareciam por cima do menu do Intervir.
- Conferido em captura a 640×360 e 1152×648. Teclado, controle e luta em dupla não foram testados.

### File List

- common/content_db.gd
- data/balance/balance.tres
- data/lessons/psicologia.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/skills/apaziguar.tres
- data/species/litoral/litoral_manha_2.tres
- data/species/litoral/litoral_manha_4.tres
- data/species/litoral/litoral_noite_1.tres
- data/species/litoral/litoral_noite_3.tres
- data/species/litoral/litoral_noite_4.tres
- data/species/litoral/litoral_qualquer_2.tres
- data/species/litoral/litoral_qualquer_3.tres
- data/species/litoral/litoral_tarde_1.tres
- data/species/litoral/litoral_tarde_2.tres
- data/species/litoral/litoral_tarde_3.tres
- resources/balance/balance_config.gd
- resources/creature/creature.gd
- resources/student/student_skill_data.gd
- scenes/combat/combat.gd
- scenes/combat/roll_text.gd
- scenes/main/main.gd
- systems/combat/combat_arena.gd
- systems/combat/combat_controller.gd
- systems/combat/combat_events.gd
- systems/combat/combat_state.gd
- systems/combat/combat_unit.gd
- systems/combat/reaction_system.gd
- tests/common/test_content_db.gd
- tests/fixtures/content/species_rivals/mudo.tres
- tests/fixtures/content/species_rivals/par_a.tres
- tests/fixtures/content/species_rivals/par_b.tres
- tests/fixtures/content/species_rivals/par_c.tres
- tests/fixtures/content/species_rivals/repetido.tres
- tests/fixtures/content/species_rivals/rival_de_si.tres
- tests/fixtures/content/species_rivals/rival_fantasma.tres
- tests/fixtures/content/species_rivals/sem_volta.tres
- tests/scenes/combat/test_combat_ally_scene.gd
- tests/scenes/combat/test_combat_ally_scene.gd.uid
- tests/scenes/test_region_encounters.gd
- tests/systems/combat/test_combat_ally.gd
- tests/systems/combat/test_combat_ally.gd.uid
- tests/systems/lessons/test_lesson_service.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: T1 a T4 concluídas. Status → done.
