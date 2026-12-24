---
baseline_commit: 534ea50
---

# Story 5.3: Ninhos e drop de ovo

Status: done

## Story

As a jogador,
I want achar ovos na natureza,
so that meu time cresça.

## Acceptance Criteria

1. **Ninhos.** O litoral tem 4 ninhos fixos, alcançáveis a pé. Interagir com um que tem ovo dá o ovo, que entra na lista da incubadora da escola, com o texto dizendo isso.
2. **Ninho vazio.** Depois de colhido, o ninho aparece vazio e volta a ter ovo depois de `nest_refill_days`. O texto diz quantos dias faltam. O estado vai para o save, sem subir a versão; save antigo abre com os ninhos cheios.
3. **Sexo.** Cada criatura do encontro escondido é macho ou fêmea. A diferença aparece só no desenho dela no combate: nenhum texto, ficha ou log diz o sexo.
4. **Drop.** Na vitória, cada fêmea derrotada rola 1d100 contra a chance da espécie (10 a 25%), numa rolagem visível. No sucesso, o ovo da espécie entra na lista da incubadora. Fuga e derrota não rolam.
5. **Conteúdo.** As 16 espécies provisórias põem ovo, com dias de choco (1 a 10) e chance (10 a 25%) no `.tres`, conferidos pelo validador. O ovo delas choca pelo caminho que já existe.
6. **O que já existia continua.** Multiplayer, `main.tscn` e fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).
7. Testes gdUnit4; suíte verde.

## Tasks / Subtasks

- [x] **T1. Dados: sexo, chance de drop e ovos das 16 espécies** (AC: 3, 5)
- [x] **T2. Ninhos: regra, save e cena** (AC: 1, 2)
- [x] **T3. Sexo no desenho e drop com rolagem visível** (AC: 3, 4, 6)
- [x] **T4. Fechamento** (AC: 7)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Ninho volta a ter ovo em 7 dias (`nest_refill_days`). Os documentos não definem; a narrativa diz "tirar só o que o ninho pode dar".
- [ASSUMPTION] O ovo do ninho é sorteado entre as 16 espécies do ecossistema, com o mesmo peso.
- [ASSUMPTION] Metade das criaturas é fêmea (`wild_female_chance = 0.5`).
- [ASSUMPTION] Provisório por base: slime 3 dias e 25%; fera vermelha 5 dias e 15%; lobo sombrio 7 dias e 10%.
- O ovo entra na hora na lista da incubadora ("registrado na incubadora da escola"), sem item na Bolsa. O jogador ainda precisa alugar a incubadora do tipo.
- A criatura nasce no nível do modelo da espécie, que nas provisórias é 2, 3 ou 5. O bestiário resolve.
- Recompensa de missão (FR27) é do Epic 6; o fechamento da região é da 5.7.

### Teste manual (fim do Epic 5)

1. Achar os 4 ninhos, pegar os ovos e vê-los na incubadora.
2. Vencer fêmeas e machos, ver a rolagem só nas fêmeas e reconhecer o sexo pelo desenho.
3. Passar uma semana e ver o ninho cheio de novo.

### References

- [Source: epics.md#Story 5.3]; FR27, FR43; [Source: gdd.md] (origem dos ovos); [Source: narrative-design.md] (coleta regulada)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead.
- Suíte: 1796 casos, 0 falhas, 0 órfãos (eram 1764), duas rodadas completas. Fumaças OK com o mesmo hash.
- Bug da 5.2 corrigido aqui: quando o inimigo vencia dentro do start_combat, o encontro escondido ainda não estava marcado e o aluno não desmaiava. Medido antes: 3 de 1321 lutas, 0 desmaios. Depois: 3 de 1120, 3 desmaios. Apareceu como falha intermitente de teste.
- Ninhos nas células (1,7), (30,5), (1,20) e (30,20).
- Sexo: crista no macho e cauda na fêmea, só no desenho do combate.
- Ninho, diálogo, sexo e rolagem conferidos em captura. Teclado, controle e luta em dupla não foram testados.

### File List

- common/content_db.gd
- common/dice.gd
- common/game_events.gd
- data/balance/balance.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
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
- resources/creature/creature.gd
- resources/player/player.gd
- resources/region/region_map_data.gd
- scenes/combat/combat.gd
- scenes/combat/dice_popup.gd
- scenes/combat/roll_text.gd
- scenes/main/main.gd
- scenes/region/region.gd
- scenes/region/region_nest.gd
- scenes/region/region_nest.gd.uid
- systems/exploration/egg_drop.gd
- systems/exploration/egg_drop.gd.uid
- systems/exploration/nest_spawner.gd
- systems/exploration/nest_spawner.gd.uid
- systems/save/save_serializer.gd
- tests/common/test_content_eggs.gd
- tests/common/test_content_eggs.gd.uid
- tests/fixtures/content/species_egg/chance_alta.tres
- tests/fixtures/content/species_egg/chance_baixa.tres
- tests/fixtures/content/species_egg/limite_alto.tres
- tests/fixtures/content/species_egg/limite_baixo.tres
- tests/fixtures/content/species_egg/sem_choco.tres
- tests/fixtures/scenes/stub_combat.gd
- tests/fixtures/scenes/stub_combat.gd.uid
- tests/scenes/test_region_eggs.gd
- tests/scenes/test_region_eggs.gd.uid
- tests/scenes/test_region_encounters.gd
- tests/systems/exploration/test_egg_drop.gd
- tests/systems/exploration/test_egg_drop.gd.uid
- tests/systems/exploration/test_encounter_table.gd
- tests/systems/exploration/test_nest_spawner.gd
- tests/systems/exploration/test_nest_spawner.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: T1 a T4 concluídas; desmaio da 5.2 corrigido. Status → done.
