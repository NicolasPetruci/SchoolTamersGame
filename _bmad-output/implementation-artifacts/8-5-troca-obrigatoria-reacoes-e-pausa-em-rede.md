---
baseline_commit: 991a2c1
---

# Story 8.5: Troca obrigatória, reações e pausa em rede

Status: done

## Story

As a jogador,
I want troca obrigatória e reações do aluno no PvP,
so that a dupla aluno + criatura valha online.

## Acceptance Criteria

1. **Troca obrigatória:** a criatura de um jogador cai com reserva viva, e ele escolhe a substituta, como no solo. O outro vê que está esperando. A partida só acaba quando um lado não tem mais quem lutar (FR13).
2. **Intervir:** o aluno de cada jogador age pelo Intervir, uma vez por rodada, como no solo: ataque, skill ativa e item.
3. **Reações:** a janela abre só para o dono do aluno, com anel de 15 s (`BalanceConfig.reaction_window_sec`). Se estourar, conta como recusa. O relógio que vale é o do host.
4. **Controle desconectado:** o jogo daquele jogador pausa só na tela dele ("Reconecte o controle"). O host não para, e o relógio da reação continua.
5. O solo não muda: a janela sem limite de tempo, as mesmas regras e o mesmo hash das fumaças (`4cb816d1e1483524064681b25e8dac9c`).
6. Testes gdUnit4; suíte verde; a fumaça de dois processos cobre troca obrigatória, Intervir e reação dos dois lados.

## Tasks / Subtasks

- [x] **T1. Aluno e reações por lado no combate** (AC: 2, 3, 5)
- [x] **T2. Troca obrigatória em rede** (AC: 1)
- [x] **T3. Janela de reação e Intervir em rede** (AC: 2, 3)
- [x] **T4. Pausa por controle desconectado** (AC: 4)
- [x] **T5. Testes e fechamento** (AC: 6)

## Dev Notes

### Decisões e suposições

- O aluno já chega validado à partida (8.2). Entra com recursos cheios, como as criaturas, em cópia: nada volta ao save.
- Se o mesmo golpe dá reação aos dois lados, as janelas abrem uma de cada vez, primeiro a de quem sofreu o golpe. [ASSUMPTION]
- O adversário vê só "Aguardando o outro jogador", sem saber qual reação está disponível.
- Encanto (trazer criatura para o seu lado) continua só contra selvagens.
- Sem limite de tempo para o turno e para a troca obrigatória: foi sugerido a Nicolas (60 s) e aguarda resposta.

### Teste manual (fim do Epic 8)

1. Perder a primeira criatura e escolher a substituta.
2. Reagir com o aluno, deixar uma reação estourar e usar o Intervir na vez do outro.
3. Desligar o controle no meio da partida.

### References

- [Source: epics.md#Story 8.5]; [Source: game-architecture.md] (P1, janela de reação; controle desconectado no PvP)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2371 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Partida entre dois processos com reação aceita, recusada e estourada, Intervir fora da vez e troca obrigatória, dos dois lados.
- Se a criatura de quem não está na vez cai, a luta espera a escolha na hora.
- Não testado: controle físico, latência real e jogo manual.

### File List

- _bmad-output/implementation-artifacts/8-5-troca-obrigatoria-reacoes-e-pausa-em-rede.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/controller_pause.gd
- common/controller_pause.gd.uid
- data/balance/balance.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- project.godot
- resources/balance/balance_config.gd
- scenes/combat/combat.gd
- scenes/combat/reaction_prompt.gd
- scenes/pvp/pvp_match.gd
- systems/combat/combat_controller.gd
- systems/combat/combat_state.gd
- systems/combat/reaction_system.gd
- systems/net/combat_net_bridge.gd
- tests/common/test_controller_pause.gd
- tests/common/test_controller_pause.gd.uid
- tests/scenes/pvp/test_pvp_student_scene.gd
- tests/scenes/pvp/test_pvp_student_scene.gd.uid
- tests/systems/combat/test_combat_ally.gd
- tests/systems/combat/test_combat_end.gd
- tests/systems/combat/test_combat_reactions.gd
- tests/systems/combat/test_combat_student_action.gd
- tests/systems/net/test_pvp_student.gd
- tests/systems/net/test_pvp_student.gd.uid
- tools/smoke/smoke_pvp.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
