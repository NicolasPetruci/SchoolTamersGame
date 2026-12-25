---
baseline_commit: 5152683
---

# Story 8.6: Ligas e pontuação

Status: done

## Story

As a jogador,
I want subir de liga de Ferro a Infinito,
so that eu tenha um objetivo competitivo.

## Acceptance Criteria

1. **Vitória:** 1d10 + vitórias seguidas, sem teto. **Derrota:** −1d20 e a sequência zera. As rolagens aparecem para os dois (FR62).
2. **Promoção:** com 100 pontos e 3 vitórias seguidas, sobe de liga (Ferro → Prata → Ouro → Esmeralda → Diamante → Infinito), com banner.
3. **Tela de resultado:** vitória ou derrota, o dado, a conta, os pontos antes e depois, a sequência e o que falta para a próxima liga (UX-DR24).
4. **Gravação:** os pontos vão para o save escolhido, e só eles: nada mais do save muda. Gravados antes da animação, não se perdem nem se repetem.
5. **Leaderboard do Steam:** a pontuação é enviada com `ForceUpdate`. Se falhar, a cópia do save vale e o envio é refeito depois.
6. A partida de teste local mostra a conta, mas não grava pontos.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`); a fumaça de dois processos confere a conta dos dois lados.

## Tasks / Subtasks

- [x] **T1. Regra da pontuação e da promoção** (AC: 1, 2)
- [x] **T2. Resultado pela rede e gravação no save** (AC: 1, 4, 6)
- [x] **T3. Leaderboard** (AC: 5)
- [x] **T4. Tela de resultado e banner** (AC: 2, 3)
- [x] **T5. Testes e fechamento** (AC: 7)

## Dev Notes

### Decisões e suposições

- O host rola os dois dados e manda só as rolagens. Cada jogador aplica a conta com a própria sequência: ninguém recebe pontos prontos do outro.
- "Vitórias seguidas" na conta inclui a vitória atual: a primeira dá 1d10 + 1. [ASSUMPTION]
- [ASSUMPTION] Os pontos não ficam negativos, e perder não rebaixa de liga.
- [ASSUMPTION] A promoção gasta 100 pontos e o excedente segue para a próxima liga; a sequência continua. Em Infinito não há promoção e os pontos se acumulam.
- Se os 100 pontos vêm antes da sequência de 3, o jogador sobe assim que as duas condições valem.
- Leaderboard: um número só, liga × 1.000.000 + pontos, para a ordem respeitar a liga.
- Os valores (dados, 100, 3) ficam no `BalanceConfig`.
- A regra de quem desconecta é da 8.7; aqui a partida interrompida não muda pontos.

### Teste manual (fim do Epic 8)

1. Ganhar e perder uma partida pelo Steam e conferir a conta.
2. Voltar ao menu e ver os pontos; abrir o save e ver que o resto está igual.

### References

- [Source: epics.md#Story 8.6]; [Source: gdd.md#M5]; [Source: game-architecture.md] (Ligas)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2409 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- A gravação troca só o ranking no arquivo do save; o resto fica byte a byte igual.
- Uma promoção por partida; o excedente fica para as próximas.
- Não testado: leaderboard e partida valendo pontos no Steam real.

### File List

- _bmad-output/implementation-artifacts/8-6-ligas-e-pontuacao.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/game_state.gd
- common/network_manager.gd
- common/save_manager.gd
- data/balance/balance.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- project.godot
- resources/balance/balance_config.gd
- resources/pvp/ranked_state.gd
- scenes/multiplayer_menu/multiplayer_menu.gd
- scenes/pvp/pvp_match.gd
- scenes/pvp/pvp_result_screen.gd
- scenes/pvp/pvp_result_screen.gd.uid
- systems/net/steam_service.gd
- systems/pvp/ranked_rules.gd
- systems/pvp/ranked_uploader.gd
- systems/pvp/ranked_uploader.gd.uid
- systems/save/json_splice.gd
- systems/save/json_splice.gd.uid
- systems/save/save_service.gd
- tests/scenes/pvp/test_multiplayer_menu.gd
- tests/scenes/pvp/test_pvp_result.gd
- tests/scenes/pvp/test_pvp_result.gd.uid
- tests/systems/net/fake_steam.gd
- tests/systems/pvp/test_ranked_scoring.gd
- tests/systems/pvp/test_ranked_scoring.gd.uid
- tests/systems/pvp/test_ranked_uploader.gd
- tests/systems/pvp/test_ranked_uploader.gd.uid
- tests/systems/save/test_ranked_save.gd
- tests/systems/save/test_ranked_save.gd.uid
- tools/smoke/smoke_pvp.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
