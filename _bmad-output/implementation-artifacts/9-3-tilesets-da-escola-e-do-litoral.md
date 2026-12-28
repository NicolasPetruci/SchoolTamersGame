---
baseline_commit: e467cb3
---

# Story 9.3: Tilesets da escola e do litoral

Status: done

## Story

As a jogador,
I want a ilha e o litoral desenhados em pixel art,
so that o mundo pareça vivo.

## Acceptance Criteria

1. O chão e o cenário da escola, do litoral, da Vila Allegria e da arena de combate usam tiles 32×16 e objetos em pixel art. Nenhum polígono desenhado por código continua visível (NFR11).
2. A luz da tocha (Lit) continua funcionando sobre os tiles, com sombra e névoa como hoje.
3. O zoom do mapa dá um número inteiro de pixels de tela por pixel de arte, sem tremer ao andar.
4. As regras não mudam: colisão, células, mato, ninhos, portas, distâncias e interação ficam iguais.
5. As placas e os nomes no mundo usam a fonte nova.
6. Cada tile e objeto é um PNG trocável, coberto pelo guia de arte.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Zoom inteiro e escala do mundo** (AC: 3)
- [x] **T2. Arte: escola** (AC: 1, 6)
- [x] **T3. Arte: litoral e Vila Allegria** (AC: 1, 6)
- [x] **T4. Arte: arena de combate e Provação** (AC: 1, 6)
- [x] **T5. Mapas nos tiles novos, com luz e regras iguais** (AC: 1, 2, 4, 5)
- [x] **T6. Testes, guia e fechamento** (AC: 6, 7)

## Dev Notes

### Decisões e suposições

- Arte provisória e original, no padrão da 9.2.
- [ASSUMPTION] O zoom inteiro muda um pouco a área visível do mapa; a escolha é a mais próxima da atual que mantenha o jogador vendo o que precisa.
- NPCs têm desenho próprio por código e retrato: a troca deles por sprite entra na 9.4. Itens ficam na 9.6.
- As marcações do combate (alcance, alvo, efeitos) são informação, não cenário: continuam por código, por cima dos tiles.

### Teste manual (fim do Epic 9)

1. Andar pela escola de dia e à noite e pelo litoral inteiro.
2. Lutar numa arena com árvores e água e conferir se dá para ler o terreno.

### References

- [Source: epics.md#Story 9.3]; [Source: docs/guia-de-arte.md]; [Source: game-architecture.md] (D6)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2464 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Regras iguais: células, colisões e interações não mudaram.
- Zoom do combate em níveis: 0,5×, 1×, 1,5× e 2×. A arena usa o chão do lugar da luta.
- Tempo de quadro igual ou menor que o da 9.1.
- Não testado: jogo manual, ordem de desenho em volta de cada fachada, mar em movimento.

### File List

- _bmad-output/implementation-artifacts/9-3-tilesets-da-escola-e-do-litoral.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- assets/art/props/arena_arvore_caida.png
- assets/art/props/arena_arvore_caida.png.import
- assets/art/props/arena_pedra.png
- assets/art/props/arena_pedra.png.import
- assets/art/props/arena_tronco.png
- assets/art/props/arena_tronco.png.import
- assets/art/props/comum_embrulho.png
- assets/art/props/comum_embrulho.png.import
- assets/art/props/escola_arenas.png
- assets/art/props/escola_arenas.png.import
- assets/art/props/escola_biblioteca.png
- assets/art/props/escola_biblioteca.png.import
- assets/art/props/escola_cais.png
- assets/art/props/escola_cais.png.import
- assets/art/props/escola_cantina.png
- assets/art/props/escola_cantina.png.import
- assets/art/props/escola_direcao.png
- assets/art/props/escola_direcao.png.import
- assets/art/props/escola_dormitorio.png
- assets/art/props/escola_dormitorio.png.import
- assets/art/props/escola_estabulo.png
- assets/art/props/escola_estabulo.png.import
- assets/art/props/escola_incubadora.png
- assets/art/props/escola_incubadora.png.import
- assets/art/props/escola_loja.png
- assets/art/props/escola_loja.png.import
- assets/art/props/escola_nuvem.png
- assets/art/props/escola_nuvem.png.import
- assets/art/props/escola_observatorio.png
- assets/art/props/escola_observatorio.png.import
- assets/art/props/escola_patio.png
- assets/art/props/escola_patio.png.import
- assets/art/props/escola_salas.png
- assets/art/props/escola_salas.png.import
- assets/art/props/litoral_arvore.png
- assets/art/props/litoral_arvore.png.import
- assets/art/props/litoral_barco.png
- assets/art/props/litoral_barco.png.import
- assets/art/props/litoral_ninho_cheio.png
- assets/art/props/litoral_ninho_cheio.png.import
- assets/art/props/litoral_ninho_vazio.png
- assets/art/props/litoral_ninho_vazio.png.import
- assets/art/props/litoral_pedra.png
- assets/art/props/litoral_pedra.png.import
- assets/art/props/vila_barraca.png
- assets/art/props/vila_barraca.png.import
- assets/art/props/vila_barreira.png
- assets/art/props/vila_barreira.png.import
- assets/art/props/vila_casa_1.png
- assets/art/props/vila_casa_1.png.import
- assets/art/props/vila_casa_2.png
- assets/art/props/vila_casa_2.png.import
- assets/art/props/vila_casa_3.png
- assets/art/props/vila_casa_3.png.import
- assets/art/tiles/arena_abismo.png
- assets/art/tiles/arena_abismo.png.import
- assets/art/tiles/arena_grade.png
- assets/art/tiles/arena_grade.png.import
- assets/art/tiles/arena_provacao.png
- assets/art/tiles/arena_provacao.png.import
- assets/art/tiles/arena_terra.png
- assets/art/tiles/arena_terra.png.import
- assets/art/tiles/escola_beira.png
- assets/art/tiles/escola_beira.png.import
- assets/art/tiles/escola_borda_gramado.png
- assets/art/tiles/escola_borda_gramado.png.import
- assets/art/tiles/escola_ceu.png
- assets/art/tiles/escola_ceu.png.import
- assets/art/tiles/escola_gramado.png
- assets/art/tiles/escola_gramado.png.import
- assets/art/tiles/escola_madeira.png
- assets/art/tiles/escola_madeira.png.import
- assets/art/tiles/escola_pedra.png
- assets/art/tiles/escola_pedra.png.import
- assets/art/tiles/escola_penhasco.png
- assets/art/tiles/escola_penhasco.png.import
- assets/art/tiles/litoral_borda_canion.png
- assets/art/tiles/litoral_borda_canion.png.import
- assets/art/tiles/litoral_borda_grama.png
- assets/art/tiles/litoral_borda_grama.png.import
- assets/art/tiles/litoral_cais.png
- assets/art/tiles/litoral_cais.png.import
- assets/art/tiles/litoral_caminho.png
- assets/art/tiles/litoral_caminho.png.import
- assets/art/tiles/litoral_canion.png
- assets/art/tiles/litoral_canion.png.import
- assets/art/tiles/litoral_espuma.png
- assets/art/tiles/litoral_espuma.png.import
- assets/art/tiles/litoral_grama.png
- assets/art/tiles/litoral_grama.png.import
- assets/art/tiles/litoral_mar.png
- assets/art/tiles/litoral_mar.png.import
- assets/art/tiles/litoral_mato.png
- assets/art/tiles/litoral_mato.png.import
- assets/art/tiles/litoral_mato_alto.png
- assets/art/tiles/litoral_mato_alto.png.import
- assets/art/tiles/litoral_nevoa.png
- assets/art/tiles/litoral_nevoa.png.import
- assets/art/tiles/litoral_ponte.png
- assets/art/tiles/litoral_ponte.png.import
- assets/art/tiles/vila_borda.png
- assets/art/tiles/vila_borda.png.import
- assets/art/tiles/vila_calcamento.png
- assets/art/tiles/vila_calcamento.png.import
- common/art_library.gd
- docs/guia-de-arte.md
- scenes/combat/arena_scenery.gd
- scenes/combat/arena_scenery.gd.uid
- scenes/combat/combat.gd
- scenes/common/iso_map.gd
- scenes/common/mission_object.gd
- scenes/common/npc_actor.gd
- scenes/common/training_fight.gd
- scenes/common/trial_flow.gd
- scenes/common/world_label.gd
- scenes/common/world_label.gd.uid
- scenes/main/incubator_station.gd
- scenes/main/main.gd
- scenes/main/scenery_prop.gd
- scenes/main/stable_station.gd
- scenes/player/player.gd
- scenes/region/escort_companion.gd
- scenes/region/region.gd
- scenes/region/region_house.gd
- scenes/region/region_nest.gd
- scenes/region/region_npc.gd
- scenes/region/region_tileset.gd
- scenes/school/school_ground.gd
- scenes/school/school_ground.gd.uid
- scenes/school/school_hub.gd
- scenes/school/school_place.gd
- tests/common/test_art_library.gd
- tests/scenes/combat/test_combat_camera.gd
- tests/scenes/test_iso_map.gd
- tests/scenes/test_region_map.gd
- tests/scenes/test_scenery_art.gd
- tests/scenes/test_scenery_art.gd.uid
- tests/ui/test_ui_theme.gd
- tools/art/art_canvas.gd
- tools/art/art_canvas.gd.uid
- tools/art/build_scenery.gd
- tools/art/build_scenery.gd.uid
- tools/art/ground_tools.gd
- tools/art/ground_tools.gd.uid
- tools/art/scenery_arena.gd
- tools/art/scenery_arena.gd.uid
- tools/art/scenery_coast.gd
- tools/art/scenery_coast.gd.uid
- tools/art/scenery_school.gd
- tools/art/scenery_school.gd.uid

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
