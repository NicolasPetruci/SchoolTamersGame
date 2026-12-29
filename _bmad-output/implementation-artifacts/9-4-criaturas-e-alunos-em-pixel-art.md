---
baseline_commit: e34ba3a
---

# Story 9.4: Criaturas e alunos em pixel art

Status: done

## Story

As a jogador,
I want ver minhas criaturas e meu aluno desenhados,
so that eu me apegue a eles.

## Acceptance Criteria

1. As 4 espécies iniciais, as 16 do litoral, as demais que já lutam no jogo e a alfa têm sprite 16×16 de macho e de fêmea.
2. Cada estágio da linha de evolução tem desenho próprio, e a troca aparece quando a criatura evolui (NFR11).
3. O aluno tem visual para as 8 raças × 4 classes, parado e andando, de frente e de costas, com o equipamento visível.
4. Os 12 NPCs com nome e os moradores da vila aparecem em sprite no mapa, com a mesma identidade do retrato.
5. Nenhuma criatura, aluno ou NPC usa mais desenho por código, a não ser como reserva quando falta o PNG.
6. Tudo entra pelo guia de arte e pela varredura de testes.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Convenção para evolução, equipamento e NPC** (AC: 2, 3, 4, 6)
- [x] **T2. Criaturas iniciais, comuns e alfa, com evolução** (AC: 1, 2)
- [x] **T3. As 16 do litoral** (AC: 1)
- [x] **T4. Alunos: raças, classes e equipamento** (AC: 3)
- [x] **T5. NPCs** (AC: 4, 5)
- [x] **T6. Testes, guia e fechamento** (AC: 6, 7)

## Dev Notes

### Decisões e suposições

- Arte provisória e original. As 16 espécies do litoral ainda são provisórias nos dados, e o bestiário é decisão de Nicolas: os sprites seguem nome, tipo e período de cada uma e serão trocados com ela.
- [ASSUMPTION] Evolução: `<especie>_<estagio>_idle.png` com o estágio a partir de 1; o estágio 0 usa o nome sem número. O sexo continua nas linhas.
- [ASSUMPTION] Alunos: corpo por raça, roupa por classe e equipamento em camadas, montados num sprite só em tempo de execução e guardados em cache. Um PNG inteiro `<raca>_<classe>` vence as camadas, para Nicolas poder desenhar um visual completo.
- [ASSUMPTION] A cor de aparência escolhida na criação do aluno pinta uma parte da roupa.
- Machos e fêmeas se distinguem pela forma, não só pela cor.

### Teste manual (fim do Epic 9)

1. Criar alunos de raças e classes diferentes e trocar o equipamento.
2. Evoluir uma criatura e ver o desenho mudar.
3. Andar no litoral de manhã, à tarde e à noite e ver espécies diferentes.

### References

- [Source: epics.md#Story 9.4]; [Source: gdd.md] (E9, espécies); [Source: docs/guia-de-arte.md]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2469 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- 32 folhas de criatura, 8 raças × 4 classes em camadas, 6 equipamentos visíveis e 16 NPCs.
- A varredura reprova espécie, estágio, raça, classe ou NPC sem desenho.
- Não testado: jogo manual, evolução no meio de uma luta real e criatura evoluída na tela do PvP.

### File List

- _bmad-output/implementation-artifacts/9-4-criaturas-e-alunos-em-pixel-art.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- assets/art/creatures/dragao_do_fim_filhote_1_idle.png
- assets/art/creatures/dragao_do_fim_filhote_1_idle.png.import
- assets/art/creatures/dragao_do_fim_filhote_2_idle.png
- assets/art/creatures/dragao_do_fim_filhote_2_idle.png.import
- assets/art/creatures/dragao_do_fim_filhote_idle.png
- assets/art/creatures/fera_vermelha_idle.png
- assets/art/creatures/fera_vermelha_idle.png.import
- assets/art/creatures/litoral_manha_1_idle.png
- assets/art/creatures/litoral_manha_1_idle.png.import
- assets/art/creatures/litoral_manha_2_idle.png
- assets/art/creatures/litoral_manha_2_idle.png.import
- assets/art/creatures/litoral_manha_3_idle.png
- assets/art/creatures/litoral_manha_3_idle.png.import
- assets/art/creatures/litoral_manha_4_idle.png
- assets/art/creatures/litoral_manha_4_idle.png.import
- assets/art/creatures/litoral_noite_1_idle.png
- assets/art/creatures/litoral_noite_1_idle.png.import
- assets/art/creatures/litoral_noite_2_idle.png
- assets/art/creatures/litoral_noite_2_idle.png.import
- assets/art/creatures/litoral_noite_3_idle.png
- assets/art/creatures/litoral_noite_3_idle.png.import
- assets/art/creatures/litoral_noite_4_idle.png
- assets/art/creatures/litoral_noite_4_idle.png.import
- assets/art/creatures/litoral_qualquer_1_idle.png
- assets/art/creatures/litoral_qualquer_1_idle.png.import
- assets/art/creatures/litoral_qualquer_2_idle.png
- assets/art/creatures/litoral_qualquer_2_idle.png.import
- assets/art/creatures/litoral_qualquer_3_idle.png
- assets/art/creatures/litoral_qualquer_3_idle.png.import
- assets/art/creatures/litoral_qualquer_4_idle.png
- assets/art/creatures/litoral_qualquer_4_idle.png.import
- assets/art/creatures/litoral_tarde_1_idle.png
- assets/art/creatures/litoral_tarde_1_idle.png.import
- assets/art/creatures/litoral_tarde_2_idle.png
- assets/art/creatures/litoral_tarde_2_idle.png.import
- assets/art/creatures/litoral_tarde_3_idle.png
- assets/art/creatures/litoral_tarde_3_idle.png.import
- assets/art/creatures/litoral_tarde_4_idle.png
- assets/art/creatures/litoral_tarde_4_idle.png.import
- assets/art/creatures/lobo_negro_do_mar_1_idle.png
- assets/art/creatures/lobo_negro_do_mar_1_idle.png.import
- assets/art/creatures/lobo_negro_do_mar_2_idle.png
- assets/art/creatures/lobo_negro_do_mar_2_idle.png.import
- assets/art/creatures/lobo_negro_do_mar_idle.png
- assets/art/creatures/lobo_negro_do_mar_idle.png.import
- assets/art/creatures/lobo_sombrio_idle.png
- assets/art/creatures/lobo_sombrio_idle.png.import
- assets/art/creatures/serpente_basilisco_1_idle.png
- assets/art/creatures/serpente_basilisco_1_idle.png.import
- assets/art/creatures/serpente_basilisco_2_idle.png
- assets/art/creatures/serpente_basilisco_2_idle.png.import
- assets/art/creatures/serpente_basilisco_idle.png
- assets/art/creatures/serpente_basilisco_idle.png.import
- assets/art/creatures/slime_idle.png
- assets/art/creatures/slime_idle.png.import
- assets/art/creatures/tartaruga_de_cristal_1_idle.png
- assets/art/creatures/tartaruga_de_cristal_1_idle.png.import
- assets/art/creatures/tartaruga_de_cristal_2_idle.png
- assets/art/creatures/tartaruga_de_cristal_2_idle.png.import
- assets/art/creatures/tartaruga_de_cristal_idle.png
- assets/art/creatures/tartaruga_de_cristal_idle.png.import
- assets/art/creatures/tubarao_alfa_idle.png
- assets/art/creatures/tubarao_alfa_idle.png.import
- assets/art/npcs/agatha_belvedere_idle.png
- assets/art/npcs/agatha_belvedere_idle.png.import
- assets/art/npcs/aurelio_montclair_idle.png
- assets/art/npcs/aurelio_montclair_idle.png.import
- assets/art/npcs/boy_idle.png
- assets/art/npcs/boy_idle.png.import
- assets/art/npcs/cassio_valmont_idle.png
- assets/art/npcs/cassio_valmont_idle.png.import
- assets/art/npcs/dabih_idle.png
- assets/art/npcs/dabih_idle.png.import
- assets/art/npcs/fisher_idle.png
- assets/art/npcs/fisher_idle.png.import
- assets/art/npcs/guto_pedreira_idle.png
- assets/art/npcs/guto_pedreira_idle.png.import
- assets/art/npcs/icaro_penna_idle.png
- assets/art/npcs/icaro_penna_idle.png.import
- assets/art/npcs/marina_lume_idle.png
- assets/art/npcs/marina_lume_idle.png.import
- assets/art/npcs/moradora_passeio_idle.png
- assets/art/npcs/moradora_passeio_idle.png.import
- assets/art/npcs/moradora_passeio_walk.png
- assets/art/npcs/moradora_passeio_walk.png.import
- assets/art/npcs/resident_idle.png
- assets/art/npcs/resident_idle.png.import
- assets/art/npcs/sadal_idle.png
- assets/art/npcs/sadal_idle.png.import
- assets/art/npcs/shaula_idle.png
- assets/art/npcs/shaula_idle.png.import
- assets/art/npcs/teo_malaquias_idle.png
- assets/art/npcs/teo_malaquias_idle.png.import
- assets/art/npcs/tessalia_ceres_idle.png
- assets/art/npcs/tessalia_ceres_idle.png.import
- assets/art/npcs/tobias_brisamar_idle.png
- assets/art/npcs/tobias_brisamar_idle.png.import
- assets/art/student_layers/arma_curandeiro_idle.png
- assets/art/student_layers/arma_curandeiro_idle.png.import
- assets/art/student_layers/arma_curandeiro_walk.png
- assets/art/student_layers/arma_curandeiro_walk.png.import
- assets/art/student_layers/arma_defensor_idle.png
- assets/art/student_layers/arma_defensor_idle.png.import
- assets/art/student_layers/arma_defensor_walk.png
- assets/art/student_layers/arma_defensor_walk.png.import
- assets/art/student_layers/arma_espadachim_idle.png
- assets/art/student_layers/arma_espadachim_idle.png.import
- assets/art/student_layers/arma_espadachim_walk.png
- assets/art/student_layers/arma_espadachim_walk.png.import
- assets/art/student_layers/arma_mago_idle.png
- assets/art/student_layers/arma_mago_idle.png.import
- assets/art/student_layers/arma_mago_walk.png
- assets/art/student_layers/arma_mago_walk.png.import
- assets/art/student_layers/corpo_amaldicoado_idle.png
- assets/art/student_layers/corpo_amaldicoado_idle.png.import
- assets/art/student_layers/corpo_amaldicoado_walk.png
- assets/art/student_layers/corpo_amaldicoado_walk.png.import
- assets/art/student_layers/corpo_anao_idle.png
- assets/art/student_layers/corpo_anao_idle.png.import
- assets/art/student_layers/corpo_anao_walk.png
- assets/art/student_layers/corpo_anao_walk.png.import
- assets/art/student_layers/corpo_elfo_idle.png
- assets/art/student_layers/corpo_elfo_idle.png.import
- assets/art/student_layers/corpo_elfo_walk.png
- assets/art/student_layers/corpo_elfo_walk.png.import
- assets/art/student_layers/corpo_fada_idle.png
- assets/art/student_layers/corpo_fada_idle.png.import
- assets/art/student_layers/corpo_fada_walk.png
- assets/art/student_layers/corpo_fada_walk.png.import
- assets/art/student_layers/corpo_goblinoide_idle.png
- assets/art/student_layers/corpo_goblinoide_idle.png.import
- assets/art/student_layers/corpo_goblinoide_walk.png
- assets/art/student_layers/corpo_goblinoide_walk.png.import
- assets/art/student_layers/corpo_humano_idle.png
- assets/art/student_layers/corpo_humano_idle.png.import
- assets/art/student_layers/corpo_humano_walk.png
- assets/art/student_layers/corpo_humano_walk.png.import
- assets/art/student_layers/corpo_orc_idle.png
- assets/art/student_layers/corpo_orc_idle.png.import
- assets/art/student_layers/corpo_orc_walk.png
- assets/art/student_layers/corpo_orc_walk.png.import
- assets/art/student_layers/corpo_semi_criatura_idle.png
- assets/art/student_layers/corpo_semi_criatura_idle.png.import
- assets/art/student_layers/corpo_semi_criatura_walk.png
- assets/art/student_layers/corpo_semi_criatura_walk.png.import
- assets/art/student_layers/equip_anel_da_mare_idle.png
- assets/art/student_layers/equip_anel_da_mare_idle.png.import
- assets/art/student_layers/equip_anel_da_mare_walk.png
- assets/art/student_layers/equip_anel_da_mare_walk.png.import
- assets/art/student_layers/equip_arpao_de_pesca_idle.png
- assets/art/student_layers/equip_arpao_de_pesca_idle.png.import
- assets/art/student_layers/equip_arpao_de_pesca_walk.png
- assets/art/student_layers/equip_arpao_de_pesca_walk.png.import
- assets/art/student_layers/equip_broquel_de_concha_idle.png
- assets/art/student_layers/equip_broquel_de_concha_idle.png.import
- assets/art/student_layers/equip_broquel_de_concha_walk.png
- assets/art/student_layers/equip_broquel_de_concha_walk.png.import
- assets/art/student_layers/equip_cajado_de_coral_idle.png
- assets/art/student_layers/equip_cajado_de_coral_idle.png.import
- assets/art/student_layers/equip_cajado_de_coral_walk.png
- assets/art/student_layers/equip_cajado_de_coral_walk.png.import
- assets/art/student_layers/equip_colar_de_buzios_idle.png
- assets/art/student_layers/equip_colar_de_buzios_idle.png.import
- assets/art/student_layers/equip_colar_de_buzios_walk.png
- assets/art/student_layers/equip_colar_de_buzios_walk.png.import
- assets/art/student_layers/equip_colete_de_couro_de_arraia_idle.png
- assets/art/student_layers/equip_colete_de_couro_de_arraia_idle.png.import
- assets/art/student_layers/equip_colete_de_couro_de_arraia_walk.png
- assets/art/student_layers/equip_colete_de_couro_de_arraia_walk.png.import
- assets/art/student_layers/mao2_defensor_idle.png
- assets/art/student_layers/mao2_defensor_idle.png.import
- assets/art/student_layers/mao2_defensor_walk.png
- assets/art/student_layers/mao2_defensor_walk.png.import
- assets/art/student_layers/roupa_curandeiro_idle.png
- assets/art/student_layers/roupa_curandeiro_idle.png.import
- assets/art/student_layers/roupa_curandeiro_walk.png
- assets/art/student_layers/roupa_curandeiro_walk.png.import
- assets/art/student_layers/roupa_defensor_idle.png
- assets/art/student_layers/roupa_defensor_idle.png.import
- assets/art/student_layers/roupa_defensor_walk.png
- assets/art/student_layers/roupa_defensor_walk.png.import
- assets/art/student_layers/roupa_espadachim_idle.png
- assets/art/student_layers/roupa_espadachim_idle.png.import
- assets/art/student_layers/roupa_espadachim_walk.png
- assets/art/student_layers/roupa_espadachim_walk.png.import
- assets/art/student_layers/roupa_mago_idle.png
- assets/art/student_layers/roupa_mago_idle.png.import
- assets/art/student_layers/roupa_mago_walk.png
- assets/art/student_layers/roupa_mago_walk.png.import
- assets/art/student_layers/tracos_amaldicoado_idle.png
- assets/art/student_layers/tracos_amaldicoado_idle.png.import
- assets/art/student_layers/tracos_amaldicoado_walk.png
- assets/art/student_layers/tracos_amaldicoado_walk.png.import
- assets/art/student_layers/tracos_anao_idle.png
- assets/art/student_layers/tracos_anao_idle.png.import
- assets/art/student_layers/tracos_anao_walk.png
- assets/art/student_layers/tracos_anao_walk.png.import
- assets/art/student_layers/tracos_elfo_idle.png
- assets/art/student_layers/tracos_elfo_idle.png.import
- assets/art/student_layers/tracos_elfo_walk.png
- assets/art/student_layers/tracos_elfo_walk.png.import
- assets/art/student_layers/tracos_fada_idle.png
- assets/art/student_layers/tracos_fada_idle.png.import
- assets/art/student_layers/tracos_fada_walk.png
- assets/art/student_layers/tracos_fada_walk.png.import
- assets/art/student_layers/tracos_goblinoide_idle.png
- assets/art/student_layers/tracos_goblinoide_idle.png.import
- assets/art/student_layers/tracos_goblinoide_walk.png
- assets/art/student_layers/tracos_goblinoide_walk.png.import
- assets/art/student_layers/tracos_orc_idle.png
- assets/art/student_layers/tracos_orc_idle.png.import
- assets/art/student_layers/tracos_orc_walk.png
- assets/art/student_layers/tracos_orc_walk.png.import
- assets/art/student_layers/tracos_semi_criatura_idle.png
- assets/art/student_layers/tracos_semi_criatura_idle.png.import
- assets/art/student_layers/tracos_semi_criatura_walk.png
- assets/art/student_layers/tracos_semi_criatura_walk.png.import
- assets/art/students/humano_espadachim_idle.png
- assets/art/students/humano_espadachim_walk.png
- common/art_library.gd
- common/student_art.gd
- common/student_art.gd.uid
- docs/guia-de-arte.md
- scenes/character_creation/character_creation.gd
- scenes/common/npc_actor.gd
- scenes/common/person_sprite.gd
- scenes/common/person_sprite.gd.uid
- scenes/player/player.gd
- scenes/region/escort_companion.gd
- scenes/region/region_npc.gd
- tests/common/test_art_library.gd
- tests/scenes/combat/test_combat_art.gd
- tests/ui/test_ui_theme.gd
- tools/art/art_canvas.gd
- tools/art/build_art.gd
- tools/art/build_creatures.gd
- tools/art/build_creatures.gd.uid
- tools/art/build_npcs.gd
- tools/art/build_npcs.gd.uid
- tools/art/build_students.gd
- tools/art/build_students.gd.uid
- tools/art/creature_coast.gd
- tools/art/creature_coast.gd.uid
- tools/art/creature_common.gd
- tools/art/creature_common.gd.uid
- tools/art/creature_starters.gd
- tools/art/creature_starters.gd.uid
- tools/art/npc_drawings.gd
- tools/art/npc_drawings.gd.uid
- tools/art/sheet_tools.gd
- tools/art/sheet_tools.gd.uid
- tools/art/student_gear.gd
- tools/art/student_gear.gd.uid
- tools/art/student_races.gd
- tools/art/student_races.gd.uid

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
