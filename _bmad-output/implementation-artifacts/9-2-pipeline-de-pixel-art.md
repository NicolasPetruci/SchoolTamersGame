---
baseline_commit: f5d1e40
---

# Story 9.2: Pipeline de pixel art

Status: done

## Story

As a desenvolvedor,
I want importar tilesets e sprites de um jeito padrão,
so that toda arte nova entre sem retrabalho.

## Acceptance Criteria

1. Um atlas 16×16 e um tileset isométrico 32×16 entram seguindo o padrão de nomes e pastas da arquitetura, com filtro *nearest*, e não borram na escala inteira.
2. Uma criatura de exemplo (macho e fêmea) e um aluno de exemplo substituem a arte desenhada por código no mundo, no combate e nas telas.
3. Trocar um PNG por outro do mesmo tamanho muda o jogo sem mexer em código.
4. Quem ainda não tem arte continua com o desenho atual, sem erro.
5. Um guia curto diz a Nicolas como trocar ou acrescentar arte.
6. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Padrão de arquivos e carregamento** (AC: 1, 3, 4)
- [x] **T2. Sprites de exemplo: criatura e aluno** (AC: 2)
- [x] **T3. Tileset de exemplo** (AC: 1)
- [x] **T4. Guia de arte** (AC: 5)
- [x] **T5. Testes e fechamento** (AC: 6)

## Dev Notes

### Decisões e suposições

- A arte é provisória e feita neste projeto: Nicolas ainda não tem arte de criatura, aluno ou cenário. Nada é copiado de outro jogo.
- [ASSUMPTION] Um PNG por entidade e estado, `<entidade>_<estado>.png`: colunas são quadros; nas criaturas, a linha 0 é o macho e a linha 1 a fêmea. Isso segue "macho e fêmea em linhas separadas", e o `_f_` do exemplo da arquitetura deixa de existir.
- Pasta `assets/art/` (creatures, students, npcs, tiles, icons).
- O exemplo do tileset é um chão só; os mapas mudam na 9.3. As demais criaturas e alunos são da 9.4, e os itens (com os ícones de `tiles/`, licença MIT) são da 9.6.

### Teste manual (fim do Epic 9)

1. Trocar um PNG de exemplo e ver o jogo mudar.

### References

- [Source: epics.md#Story 9.2]; [Source: game-architecture.md] (D6, Naming Conventions, Game Assets)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2455 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Quem não tem PNG continua com o desenho por código.
- Arte provisória e original, gerada por `tools/art/build_art.gd`. Guia em `docs/guia-de-arte.md`.
- Não testado: jogo manual, exportação e retrato na criação do aluno.

### File List

- _bmad-output/implementation-artifacts/9-2-pipeline-de-pixel-art.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- assets/art/creatures/dragao_do_fim_filhote_idle.png
- assets/art/creatures/dragao_do_fim_filhote_idle.png.import
- assets/art/students/humano_espadachim_idle.png
- assets/art/students/humano_espadachim_idle.png.import
- assets/art/students/humano_espadachim_walk.png
- assets/art/students/humano_espadachim_walk.png.import
- assets/art/tiles/litoral_areia.png
- assets/art/tiles/litoral_areia.png.import
- common/art_library.gd
- common/art_library.gd.uid
- docs/guia-de-arte.md
- resources/tilesets/litoral.tres
- scenes/bag_ui/bag_ui.gd
- scenes/bag_ui/creature_sheet.gd
- scenes/character_creation/character_creation.gd
- scenes/combat/combat.gd
- scenes/combat/student_panel.gd
- scenes/common/art_sprite.gd
- scenes/common/art_sprite.gd.uid
- scenes/egg_choice/egg_choice.gd
- scenes/notebook/bag_page.gd
- scenes/notebook/creatures_page.gd
- scenes/player/player.gd
- scenes/school/creature_choice_ui.gd
- scenes/stable/stable_ui.gd
- scenes/wild_monster/wild_monster.gd
- tests/common/test_art_library.gd
- tests/common/test_art_library.gd.uid
- tests/scenes/combat/test_combat_art.gd
- tests/scenes/combat/test_combat_art.gd.uid
- tools/art/build_art.gd
- tools/art/build_art.gd.uid
- tools/art/build_tileset.gd
- tools/art/build_tileset.gd.uid
- tools/art/preview_art.gd
- tools/art/preview_art.gd.uid
- tools/art/preview_art.tscn

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
