---
baseline_commit: a144650
---

# Story 8.2: Procura de partida por liga

Status: done

## Story

As a jogador,
I want encontrar oponentes da minha liga,
so that as partidas sejam justas.

## Acceptance Criteria

1. **Lobby do PvP:** mostra a liga, os pontos e a sequência do save escolhido (UX-DR24).
2. **Procura:** "Procurar partida" acha um oponente da mesma liga e da mesma versão. Depois de um tempo sem achar, aceita ligas vizinhas, e a tela diz isso (FR61).
3. Dois jogadores que procuram ao mesmo tempo se encontram: ninguém fica preso esperando na própria sala.
4. Dá para cancelar a qualquer momento, sem deixar sala aberta.
5. **Times:** cada jogador envia o aluno e as até 3 criaturas do save como `Dictionary`. O host confere os ids no `ContentDB` e os limites das regras; time inválido recusa a partida, com texto claro dos dois lados.
6. Versões diferentes do jogo não jogam entre si, inclusive na conexão local.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash; a fumaça de dois processos continua passando.

## Tasks / Subtasks

- [x] **T1. Liga, pontos e sequência no save** (AC: 1)
- [x] **T2. Procura por liga** (AC: 2, 3, 4)
- [x] **T3. Envio e validação do time** (AC: 5, 6)
- [x] **T4. Tela, testes e fechamento** (AC: 1, 7)

## Dev Notes

### Decisões e suposições

- O estado do ranking (liga, pontos, sequência) entra no save numa chave opcional, com o padrão Ferro, 0 e 0. Aqui só é lido e mostrado; quem o altera é a 8.6.
- **Como dois se acham:** procura salas da liga; achou, entra. Não achou, cria a própria sala e continua procurando de tempos em tempos. Se duas salas se veem, só a de id maior larga a sua e entra na outra, para as duas não se cruzarem.
- [ASSUMPTION] A cada 20 s sem achar, a procura aceita mais uma liga de distância. Os tempos ficam no `BalanceConfig`.
- [ASSUMPTION] A lista de salas da 8.1 sai da tela: escolher o oponente permitiria combinar resultado para subir de liga. Partida com amigo, sem valer pontos, fica como ideia para depois.
- **Validação do time:** o critério é "um save legítimo sempre passa; o impossível não passa". Os limites saem das regras que já existem (nível, crescimento por nível, atributos, skills, equipamento), sem números novos. O host pode trapacear; o GDD aceita isso na v1.0.
- O aluno é enviado e validado aqui e só entra em combate na 8.5.

### Teste manual (fim do Epic 8)

1. Dois PCs: os dois clicam em "Procurar partida" ao mesmo tempo e se encontram.
2. Cancelar no meio da procura e procurar de novo.

### References

- [Source: epics.md#Story 8.2]; [Source: game-architecture.md] (Networking D1); [Source: gdd.md#M5]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2316 casos, 0 falhas. Fumaças com o mesmo hash; partida entre dois processos OK, também com queda, recusa e versão diferente.
- Dois jogadores de ligas diferentes só se enfrentam quando os dois já esperaram o bastante.
- Validação: os tetos saem do conteúdo e do BalanceConfig; na dúvida, o limite é o mais folgado.
- Não testado: procura no Steam de verdade.

### File List

- _bmad-output/implementation-artifacts/8-2-procura-de-partida-por-liga.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/game_state.gd
- common/network_manager.gd
- data/balance/balance.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- resources/balance/balance_config.gd
- resources/player/player.gd
- resources/pvp/ranked_state.gd
- resources/pvp/ranked_state.gd.uid
- scenes/multiplayer_menu/multiplayer_menu.gd
- scenes/pvp/pvp_match.gd
- systems/net/combat_net_bridge.gd
- systems/net/matchmaker.gd
- systems/net/matchmaker.gd.uid
- systems/net/steam_service.gd
- systems/net/team_validator.gd
- systems/net/team_validator.gd.uid
- systems/pvp/ranked_rules.gd
- systems/pvp/ranked_rules.gd.uid
- systems/save/save_serializer.gd
- tests/resources/test_balance_config.gd
- tests/scenes/pvp/test_multiplayer_menu.gd
- tests/scenes/pvp/test_pvp_match.gd
- tests/scenes/pvp/test_pvp_match.gd.uid
- tests/systems/net/fake_steam.gd
- tests/systems/net/fake_steam_world.gd
- tests/systems/net/fake_steam_world.gd.uid
- tests/systems/net/test_matchmaker.gd
- tests/systems/net/test_matchmaker.gd.uid
- tests/systems/net/test_steam_service.gd
- tests/systems/net/test_team_validator.gd
- tests/systems/net/test_team_validator.gd.uid
- tests/systems/pvp/test_ranked_rules.gd
- tests/systems/pvp/test_ranked_rules.gd.uid
- tools/smoke/README.md
- tools/smoke/smoke_pvp.gd
- tools/smoke/smoke_steam.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
