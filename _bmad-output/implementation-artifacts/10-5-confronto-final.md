---
baseline_commit: 9d206fa
---

# Story 10.5: O confronto final da v1.0

Status: in-progress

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

- [ ] **T1. Expressões nos retratos** (AC: 6)
- [ ] **T2. Cena de antes e combate** (AC: 1, 4)
- [ ] **T3. Derrota e nova tentativa** (AC: 3)
- [ ] **T4. Cena final, ovo de volta e fecho** (AC: 2, 5, 7)
- [ ] **T5. Testes e fechamento** (AC: 8)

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

### File List

### Change Log

- 2026-12-29: Story criada.
