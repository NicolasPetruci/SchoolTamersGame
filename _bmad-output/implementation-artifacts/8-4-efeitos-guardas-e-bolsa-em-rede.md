---
baseline_commit: 6977767
---

# Story 8.4: Efeitos, guardas e bolsa em rede

Status: done

## Story

As a jogador,
I want status e itens funcionando no PvP,
so that nenhuma parte do combate fique de fora online.

## Acceptance Criteria

1. **Efeitos:** o cliente vê os mesmos efeitos, guardas e durações que o host, nos dois lados da luta, com a mesma apresentação do solo.
2. **Item:** na própria vez, cada jogador usa item da bolsa do save dele. Gasta a ação bônus, e o resultado aparece nos dois lados.
3. **Troca:** na própria vez, cada jogador troca a criatura em campo por uma do banco. Gasta a ação bônus, e os dois lados veem quem entrou.
4. O adversário não vê o conteúdo da bolsa do outro nem a vida das criaturas do banco dele.
5. O item usado não sai do save: a partida continua sem mexer nele.
6. As ações bônus são de cada jogador, na quantidade do solo.
7. O solo não muda: mesmas regras e mesmo hash das fumaças (`4cb816d1e1483524064681b25e8dac9c`).
8. Testes gdUnit4; suíte verde; a fumaça de dois processos usa item e troca.

## Tasks / Subtasks

- [x] **T1. Estado de cada lado** (AC: 3, 6, 7)
- [x] **T2. Efeitos e guardas completos no estado enviado** (AC: 1)
- [x] **T3. Bolsa em rede: item e troca** (AC: 2, 3, 4, 5)
- [x] **T4. Testes e fechamento** (AC: 7, 8)

## Dev Notes

### Decisões e suposições

- O `CombatState` guarda banco, criaturas usadas, fuga, saídas pelo Portal do Fim e ações bônus só do lado do jogador. Passa a guardar por lado (0 e 1). O solo continua no lado 0, com a mesma ordem de rolagens.
- Os itens vão junto do time, só id e quantidade, e o host os valida como o resto. O host é dono da conta da bolsa durante a luta.
- [ASSUMPTION] Itens usados no PvP não são gastos do save. O limite é o de ações bônus por combate, igual para os dois.
- Estado privado: cada lado recebe a própria bolsa e o próprio banco; do outro, só quantas criaturas restam. O host sabe de tudo, por ser o host.
- Até a 8.5, a criatura em campo que cai encerra a partida mesmo com banco vivo.

### Teste manual (fim do Epic 8)

1. Numa partida, usar uma poção e trocar de criatura dos dois lados.
2. Aplicar um efeito e uma guarda e comparar as durações nas duas telas.

### References

- [Source: epics.md#Story 8.4]; [Source: game-architecture.md] (Networking D1, D2)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2339 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Partida entre dois processos com item e troca dos dois lados: 108 estados e 25 rolagens iguais.
- A bolsa e o banco de um jogador não vão ao outro; a fumaça falha se aparecerem no fio.
- A versão do jogo subiu para 0.8.4: builds com protocolos diferentes não jogam entre si.

### File List

- _bmad-output/implementation-artifacts/8-4-efeitos-guardas-e-bolsa-em-rede.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- project.godot
- scenes/bag_ui/bag_ui.gd
- scenes/combat/combat.gd
- scenes/pvp/pvp_match.gd
- systems/combat/combat_controller.gd
- systems/combat/combat_events.gd
- systems/combat/combat_state.gd
- systems/combat/combat_unit.gd
- systems/net/combat_net_bridge.gd
- systems/net/team_validator.gd
- tests/scenes/pvp/test_pvp_bag_scene.gd
- tests/scenes/pvp/test_pvp_bag_scene.gd.uid
- tests/scenes/pvp/test_pvp_match.gd
- tests/systems/combat/test_combat_actions.gd
- tests/systems/combat/test_combat_ally.gd
- tests/systems/combat/test_combat_end.gd
- tests/systems/net/test_pvp_bag.gd
- tests/systems/net/test_pvp_bag.gd.uid
- tests/systems/net/test_steam_service.gd
- tools/smoke/README.md
- tools/smoke/smoke_pvp.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
