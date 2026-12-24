---
baseline_commit: e42095e
---

# Story 8.3: Arena procedural e comandos básicos em rede

Status: done

## Story

As a jogador,
I want que o PvP use a mesma arena e as mesmas ações do solo,
so that minha estratégia funcione online.

## Acceptance Criteria

1. **Arena:** no começo da partida o host gera a arena procedural com terreno e envia a seed dela; o cliente monta a mesma arena (forma, pedras, árvores e vida delas). A arena fixa de 8×6 deixa de existir.
2. **Comandos:** na vez do cliente, ele só envia comandos. O host valida, rola os dados e resolve pelo mesmo `CombatController.submit()` do solo, e o estado volta ao cliente.
3. Ataque, Técnica/Magia, Área, habilidade, Defender, mover, desfazer movimento, atacar árvore e fugir funcionam dos dois lados.
4. **Perspectiva:** cada jogador vê a própria criatura como sua (cores, HUD, visão da tocha, menu, vitória ou derrota).
5. **Rolagens:** o cliente vê as mesmas rolagens (popup e log) que o host.
6. **Pedido inválido** (fora da vez, tipo desconhecido, índice ou célula fora do limite, tipo de dado errado) não muda nada, não derruba o host e devolve o menu ao cliente.
7. A partida não altera o save de ninguém: sem XP, sem dano, sem item gasto.
8. Testes gdUnit4; suíte verde; fumaças do solo com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`); uma partida completa entre dois processos locais.

## Tasks / Subtasks

- [x] **T1. Tirar a luta coop e o mundo sincronizado do protótipo** (AC: 1)
- [x] **T2. Partida 1v1: aperto de mão, times e arena por seed** (AC: 1, 4, 7)
- [x] **T3. Ponte de rede do combate: comandos, estado e rolagens** (AC: 2, 3, 5, 6)
- [x] **T4. Testes, fumaça de dois processos e fechamento** (AC: 8)

## Dev Notes

### Ordem do epic

A 8.3 vem antes da 8.1 e da 8.2 porque não depende do Steam. O transporte segue atrás da `MultiplayerAPI`: nesta story é o ENet local do `NetworkManager`, provisório; a 8.1 troca pelo Steam e tira o ENet do fluxo do jogo.

### Decisões e suposições

- A coop contra selvagem sai: o GDD a substitui pelo PvP (arquitetura, D1). Sai junto o overworld sincronizado (`main.gd`, `player.gd`, `wild_monster.gd`), as chaves `coop_*` do `BalanceConfig` e os textos que ficarem sem uso. O menu "Multiplayer" passa a levar direto à partida 1v1.
- **Duas seeds.** A seed da arena vai ao cliente; a seed dos dados fica só no host. Com uma só, o cliente poderia prever as rolagens. A geração da arena não pode mexer no RNG da luta em curso (guardar e devolver o estado do `Dice`).
- `systems/net/combat_net_bridge.gd` (`CombatNetBridge`, Node) leva comandos e estado. `systems/` não importa `scenes/`. A cena da partida fica em `scenes/pvp/`.
- Lado 0 = host, lado 1 = cliente, nos dois processos: índices e comandos valem igual. A cena ganha o "lado local", e o que é visual usa esse lado em vez de `TEAM_PLAYER`.
- Time pela rede: `SaveSerializer.creature_to_dict` e `creature_from_dict`. A validação completa do time é da 8.2; aqui basta recusar o que não abre.
- [ASSUMPTION] As criaturas entram com vida, vigor e energias cheios, em cópias. Assim o estado do save não dá vantagem e nada volta para ele.
- [ASSUMPTION] Fugir com sucesso é derrota de quem fugiu.
- Luta só com a primeira criatura viva de cada lado. Bolsa, troca, aluno e reações ficam desligados em rede até a 8.4 e a 8.5; a vitória, por ora, é derrubar a criatura em campo.
- Sem ajudante nem rivalidade no PvP.
- O estado enviado é completo (unidades, árvores, vez, rodada, movimento), não diferencial: mais simples, e uma mensagem perdida ou repetida não desalinha. Efeitos e guardas detalhados são da 8.4.

### Teste manual (fim do Epic 8)

1. Abrir o jogo duas vezes, hospedar em um e entrar pelo outro.
2. Conferir que a arena é igual e jogar uma partida até o fim.
3. Voltar ao save e ver que nada mudou.

### References

- [Source: epics.md#Story 8.3]; [Source: game-architecture.md] (Networking D1, D2, P1); [Source: gdd.md#M5]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2238 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Fumaça de dois processos (`tools/smoke/smoke_pvp.gd`): partida inteira com 87 estados e 20 rolagens iguais nos dois lados, com pedido fora da vez e malformado.
- Se as duas criaturas caem na mesma ação, vence quem agiu.
- Não testado: duas máquinas, queda do host vista pelo cliente e jogo manual.

### File List

- _bmad-output/implementation-artifacts/8-3-arena-procedural-e-comandos-basicos-em-rede.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/dice.gd
- common/game_state.gd
- common/network_manager.gd
- data/balance/balance.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- resources/balance/balance_config.gd
- resources/player/player.gd
- scenes/bag_ui/creature_sheet.gd
- scenes/combat/combat.gd
- scenes/common/overworld_ui.gd
- scenes/main/main.gd
- scenes/multiplayer_menu/multiplayer_menu.gd
- scenes/player/player.gd
- scenes/pvp/pvp_match.gd
- scenes/pvp/pvp_match.gd.uid
- scenes/pvp/pvp_match.tscn
- scenes/region/region.gd
- scenes/school/school_hub.gd
- scenes/wild_monster/wild_monster.gd
- systems/combat/combat_arena.gd
- systems/combat/combat_controller.gd
- systems/combat/combat_state.gd
- systems/exploration/travel_arrival.gd
- systems/net/combat_net_bridge.gd
- systems/net/combat_net_bridge.gd.uid
- tests/common/test_content_db.gd
- tests/scenes/combat/test_combat_student_scene.gd
- tests/scenes/pvp/test_pvp_combat.gd
- tests/scenes/pvp/test_pvp_combat.gd.uid
- tests/scenes/test_notebook_maps.gd
- tests/systems/combat/test_combat_ally.gd
- tests/systems/combat/test_combat_arena.gd
- tests/systems/net/test_combat_net_bridge.gd
- tests/systems/net/test_combat_net_bridge.gd.uid
- tests/systems/trials/test_trial_service.gd
- tools/smoke/README.md
- tools/smoke/run_smokes.ps1
- tools/smoke/smoke_pvp.gd
- tools/smoke/smoke_pvp.gd.uid
- tools/validate_content.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
