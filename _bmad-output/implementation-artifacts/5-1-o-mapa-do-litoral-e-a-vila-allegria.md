---
baseline_commit: 4988247
---

# Story 5.1: O mapa do litoral e a Vila Allegria

Status: done

## Story

As a jogador,
I want explorar o litoral e a vila,
so that eu tenha para onde ir depois das aulas.

## Acceptance Criteria

1. **Cena.** Sair pelo cais da escola leva ao litoral (`scenes/region/region.tscn`): chão isométrico em `TileMapLayer`, com mar, areia, mato, caminhos e a Vila Allegria. O mapa é sempre o mesmo.
2. **Andar.** O avatar não entra no mar, no cânion nem nas casas. Todo lugar e NPC é alcançável a pé a partir do cais.
3. **Vila.** Tem o Xamã Tobias, pelo menos 3 moradores que falam e a barraca do comércio, que avisa que ainda está fechada (a 5.5 abre).
4. **Ponte.** O caminho para a planície de Pazienza termina na ponte interditada: não dá para passar, e interagir diz por quê.
5. **Névoa e mapa.** A área não explorada fica sob névoa, que se abre em volta do aluno e nunca bloqueia o passo. Usar o Mapa da Vila Allegria pela Bolsa do Caderno revela o litoral inteiro, para sempre. O mapa não é gasto e vale usado na escola ou na região.
6. **O que já existia continua.** Volta à escola, desmaio, Caderno, faixa, luta com os monstros visíveis e a recarga deles. Os monstros só nascem no mato, longe do aluno.
7. **Multiplayer e fumaças** seguem no `main.tscn`, com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).
8. **Save.** Chave opcional para as áreas reveladas, sem subir a versão.
9. Textos por `tr()`; interação por clique de perto e por `interact`; cabe em 640×360 e 1152×648. Testes gdUnit4, suíte verde.

## Tasks / Subtasks

- [x] **T1. Dados do mapa e tileset provisório** (AC: 1, 2)
- [x] **T2. Cena da região** (AC: 1, 2, 6, 7)
- [x] **T3. Vila, NPCs e ponte** (AC: 3, 4)
- [x] **T4. Névoa e uso do mapa** (AC: 5, 8)
- [x] **T5. Fechamento** (AC: 9)

## Dev Notes

### Decisões e suposições

- A região herda do `main.gd`, para não duplicar luta, desmaio e volta. O `main.tscn` continua para o multiplayer e as fumaças.
- Os monstros visíveis ficam até a 5.2, que os troca pelos encontros no mato.
- [ASSUMPTION] "Revelar a área" (FR44) é abrir a névoa. O que se abre andando vale só para aquela visita; o mapa abre para sempre.
- O tileset é provisório, feito em código no tamanho do `IsoGrid` (64×32). A arte final é do Epic 9.
- A Provação do Xamã, a missão da Agatha e o comércio são de outras stories.

### Teste manual (fim do Epic 5)

1. Sair da escola, andar até a vila, falar com todos e chegar à ponte.
2. Comprar o mapa na loja do Teo, usar na Bolsa e ver o litoral sem névoa.
3. Lutar, desmaiar e voltar pelo cais.

### References

- [Source: epics.md#Story 5.1]; FR42, FR44, A4; [Source: game-architecture.md] (D6, `scenes/region/`, `data/regions/`); [Source: narrative-design.md#Região 1]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead.
- Suíte: 1729 casos, 0 falhas, 0 órfãos (eram 1699). Fumaças OK com o mesmo hash.
- Fluxo menu → hub → região conferido por script: modo solo, com Caderno, faixa e chegada no cais.
- Tempo por quadro medido pelo implementador na vila (300 quadros, vsync desligado): média 1,09 ms, pior 7,00 ms, na máquina de desenvolvimento.
- Mapa inteiro, cais, praça e ponte conferidos em captura de janela real. Teclado, controle e mouse físicos ficam para o teste manual.
- Névoa: raio de 7 células (`fog_reveal_radius`), com borda meio transparente.
- O monstro que esbarra durante uma conversa ganha a recarga, em vez de travar.

### File List

- common/game_events.gd
- data/balance/balance.tres
- data/items/mapa_vila_allegria.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/regions/region_1/litoral.tres
- resources/balance/balance_config.gd
- resources/key_item/key_item.gd
- resources/player/player.gd
- resources/region/region_map_data.gd
- resources/region/region_map_data.gd.uid
- scenes/main/main.gd
- scenes/notebook/bag_page.gd
- scenes/region/region.gd
- scenes/region/region.gd.uid
- scenes/region/region.tscn
- scenes/region/region_house.gd
- scenes/region/region_house.gd.uid
- scenes/region/region_npc.gd
- scenes/region/region_npc.gd.uid
- scenes/region/region_tileset.gd
- scenes/region/region_tileset.gd.uid
- scenes/school/school_hub.gd
- scenes/school/school_place.gd
- scenes/wild_monster/wild_monster.gd
- systems/exploration/area_map.gd
- systems/exploration/area_map.gd.uid
- systems/save/save_serializer.gd
- tests/scenes/test_bag_page.gd
- tests/scenes/test_region_cells.gd
- tests/scenes/test_region_flow.gd
- tests/scenes/test_region_map.gd
- tests/scenes/test_region_map.gd.uid
- tests/scenes/test_school_hub_flow.gd
- tests/systems/exploration/test_area_map.gd
- tests/systems/exploration/test_area_map.gd.uid
- tests/systems/save/test_save_serializer.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: T1 a T5 concluídas. Status → done.
