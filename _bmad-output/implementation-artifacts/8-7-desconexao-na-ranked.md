---
baseline_commit: bfa71e3
---

# Story 8.7: Desconexão na ranked

Status: done

## Story

As a jogador,
I want que desconexão não seja abusada nem me puna injustamente,
so that a ranked seja justa.

## Acceptance Criteria

1. **Quem saiu** perde 20 pontos e a sequência. A perda é aplicada na próxima abertura do PvP: "Você saiu de uma partida: −20 pts" (FR63).
2. **Quem ficou** vê "O oponente saiu. Esta partida não vale pontos para você.", volta ao lobby e nada muda para ele.
3. Fechar o jogo no meio, sair pelo menu e perder a própria conexão contam como sair. A punição vale uma vez por partida.
4. Uma partida que terminou, foi recusada ou não chegou a começar nunca pune.
5. A partida de teste local não pune.
6. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`); a fumaça de queda confere os dois lados.

## Tasks / Subtasks

- [x] **T1. Marca de partida aberta no save** (AC: 1, 3, 4)
- [x] **T2. Quem saiu e quem ficou** (AC: 2, 3, 5)
- [x] **T3. Punição e aviso na abertura do PvP** (AC: 1)
- [x] **T4. Testes e fechamento** (AC: 6)

## Dev Notes

### Decisões e suposições

- A marca fica no ranking do save (chave opcional), gravada quando a luta começa e tirada quando acaba ou quando o outro sai. Achar a marca na abertura do PvP é ter saído.
- Se a conexão cai, cada lado vê o outro sumir. Quem está sem o Steam conectado naquele momento é quem saiu; com o Steam conectado, é quem ficou. [ASSUMPTION]
- Fugir pela ação da luta segue sendo derrota normal (−1d20), não desconexão.
- Os pontos não ficam negativos. O valor (20) fica no `BalanceConfig`.
- Se a marca não puder ser gravada, a partida segue sem ela, com aviso no log.

### Teste manual (fim do Epic 8)

1. Fechar o jogo de um lado no meio da partida e abrir o PvP de novo.
2. Conferir que o outro lado voltou ao lobby sem mudança de pontos.

### References

- [Source: epics.md#Story 8.7]; [Source: gdd.md#M5]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2433 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Fumaça de queda: quem caiu foi de 50 a 30 pontos uma vez só; quem ficou não mudou.
- Não há botão de sair no meio da luta: a saída é fugir (derrota normal), fechar o jogo ou perder a conexão. Por isso não há confirmação de saída.
- Não testado: queda de rede real e fechamento real da janela.

### File List

- _bmad-output/implementation-artifacts/8-7-desconexao-na-ranked.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/network_manager.gd
- data/balance/balance.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- project.godot
- resources/balance/balance_config.gd
- resources/pvp/ranked_state.gd
- scenes/multiplayer_menu/multiplayer_menu.gd
- scenes/pvp/pvp_match.gd
- systems/net/steam_service.gd
- systems/pvp/ranked_rules.gd
- tests/scenes/pvp/test_pvp_desertion.gd
- tests/scenes/pvp/test_pvp_desertion.gd.uid
- tests/systems/pvp/test_ranked_scoring.gd
- tools/smoke/smoke_pvp.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
