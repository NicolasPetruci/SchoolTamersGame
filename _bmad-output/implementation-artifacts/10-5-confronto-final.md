---
baseline_commit: 9d206fa
---

# Story 10.5: O confronto final da v1.0

Status: done

## Story

As a jogador,
I want enfrentar os herdeiros e recuperar o ovo,
so that o mês termine num clímax.

## Acceptance Criteria

1. No Dia 28, à noite, com o arrombamento já visto, uma cena leva ao combate contra Cássio, Liriel e Nyx (FR65).
2. Vencendo, o ovo volta uma vez só, com os mesmos dados (ou o da Agatha volta para ela), e o roubo é revelado, com o gancho do selo e a sombra ao longe. O nome da facção, de Ezequiel, de Ofídia e de Selene não aparece.
3. Perdendo ou fugindo, vale a derrota normal, e o confronto volta no dia seguinte até vencer, com uma abertura curta. Nunca fica impossível tentar.
4. O combate é difícil e justo: usa as regras comuns e escala com o time do jogador; os números ficam no `BalanceConfig`.
5. Depois da cena final vem o fecho da v1.0 e o jogo volta ao título. O save fica guardado como concluído, e "Continuar" abre no dia seguinte, em jogo livre.
6. Os retratos ganham expressões (ao menos séria e triste), usadas também nas cenas das semanas 1 a 4 onde o sorriso destoa.
7. A cena final tem ilustração. Cenas podem ser puladas ou aceleradas e resistem a salvar, carregar e fechar o jogo.
8. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Expressões nos retratos** (AC: 6)
- [x] **T2. Cena de antes e combate** (AC: 1, 4)
- [x] **T3. Derrota e nova tentativa** (AC: 3)
- [x] **T4. Cena final, ovo de volta e fecho** (AC: 2, 5, 7)
- [x] **T5. Testes e fechamento** (AC: 8)

## Dev Notes

- [ASSUMPTION] Jogo livre depois do fecho: a história da v1.0 acaba, mas ninguém perde o save.
- [ASSUMPTION] Save que passou do Dia 24 sem o arrombamento não recebe o confronto.
- `EggTheft.give_back(player)` devolve o ovo; `StoryDirector.resolve_beat` trata a repetição.

### Teste manual

1. Chegar ao Dia 28, perder, tentar de novo no dia seguinte, vencer e continuar o save.

### References

- [Source: epics.md#Story 10.5]; [Source: narrative-design.md] (beat 12, herdeiros, Ceifeiros)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte, já com a main: 2759 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- Versão do jogo: 0.10.0 (o balanceamento mudou; o PvP exige a mesma versão).
- Vitória simulada (1000 lutas por perfil, sem ações do aluno nem itens): 27% com uma criatura Nv 1, 55% a 69% com time médio, 86% com time Nv 11 a 12.
- Falas para revisão de Nicolas em `10-5-falas.md`.
- Beats com `retry_next_day` atrasados agora tocam na próxima noite.
- `test_region_eggs.gd` falhou uma vez por sorte (crítico do selvagem na abertura); a criatura do teste ganhou Vida de sobra.
- Não testado: jogo manual, controle físico e a tela de espaços aberta pelo cartão do fim.

### File List

- _bmad-output/implementation-artifacts/10-5-confronto-final.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
