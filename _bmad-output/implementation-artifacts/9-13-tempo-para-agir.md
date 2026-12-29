---
baseline_commit: 0d1fc11
---

# Story 9.13: Tempo para agir e reagir

Status: done

## Story

As a jogador,
I want um botão com tempo para usar a reação do aluno e um limite por turno no multiplayer,
so that a luta tenha tensão e ninguém fique esperando.

Pedido de Nicolas em 2026-12-29: 30 segundos por turno no multiplayer; e, também no offline, a reação do aluno aparece "como se fosse um Quick Time Event", com um botão na tela para apertar a tempo ("10, 15 segundos é o suficiente").

## Acceptance Criteria

1. No solo, quando o aluno pode reagir, aparece um botão grande com a tecla ou o botão certo e um anel que esvazia em 10 s. Apertar ativa a skill; deixar acabar conta como recusa.
2. O tempo no solo não corre com o jogo pausado nem antes de o botão estar visível e sem resultado antigo na frente.
3. Com mais de uma skill, o jogador escolhe entre elas no mesmo tempo.
4. Opções → Acessibilidade tem "Tempo para reagir": Normal (10 s), Longo (20 s) e Sem limite. Vale só no solo.
5. No PvP, cada turno tem 30 s, decididos pelo host e vistos pelos dois lados, com aviso nos últimos 10 s. Ao acabar, a criatura defende, se puder, e o turno passa.
6. O tempo do turno para durante a janela de reação (15 s, como hoje) e a troca obrigatória.
7. Regras, ordem e RNG iguais: fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`). Suíte verde.

## Tasks / Subtasks

- [x] **T1. Reação com botão e tempo no solo** (AC: 1, 2, 3)
- [x] **T2. Opção de acessibilidade** (AC: 4)
- [x] **T3. Limite de turno no PvP** (AC: 5, 6)
- [x] **T4. Testes e fechamento** (AC: 7)

## Dev Notes

- O EXPERIENCE.md dizia que o solo nunca exige reflexo. A decisão de Nicolas muda o padrão; a opção "Sem limite" mantém o jogo acessível.
- [ASSUMPTION] 10 s no solo e 15 s no PvP (por causa da rede). Todos os tempos de regra ficam no BalanceConfig.

### Teste manual

1. Reagir a tempo e deixar o tempo acabar.
2. No PvP, deixar um turno acabar sozinho.

### References

- [Source: EXPERIENCE.md#Accessibility Floor]; Stories 2.5 e 8.5

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte, já com a main: 2686 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- A troca obrigatória no PvP não tinha limite: agora tem 30 s e escolhe a primeira criatura apta.
- Cada skill de reação tem uma frase curta (`..._SHORT`), porque a descrição inteira não cabia no cartão.
- `config/version` 0.9.2 (mensagem de rede nova).
- Não testado: jogo manual, controle físico, PvP em dois PCs com latência.

### File List

- _bmad-output/implementation-artifacts/9-13-tempo-para-agir.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
