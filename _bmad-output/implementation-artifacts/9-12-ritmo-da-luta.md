---
baseline_commit: 291a85a
---

# Story 9.12: Ritmo da luta

Status: done

## Story

As a jogador,
I want escolher se a luta anda devagar, em ritmo médio ou rápido,
so that eu consiga ler os textos, os números e os resultados.

Pedido de Nicolas em 2026-12-29: "as animações estão muito rápidas, n dá pra ver os textos, numeros e resultados tão claro".

## Acceptance Criteria

1. Opções (menu e Caderno) têm "Ritmo da luta": Lento, Médio e Rápido, com efeito na hora e gravado em `settings.cfg`. O padrão é Médio, mais lento que o ritmo de antes; Rápido fica perto do de antes, mas ainda legível.
2. Depois de cada ação, o resultado fica parado e legível pelo tempo do ritmo antes de o inimigo agir de novo. Nenhuma rolagem apaga outra antes desse tempo.
3. Dano, cura, erro e esquiva aparecem como número ou palavra sobre a criatura, com crítico e altura (▲×2) marcados.
4. O movimento de uma célula a outra é visível, não um salto.
5. A última ação da luta (derrota ou vitória) também fica legível antes do fim.
6. Confirmar ou clicar pula a espera, sem escolher uma ação por engano.
7. No PvP, o ritmo de um lado não muda o relógio nem atrasa o outro.
8. Regras, ordem e RNG iguais: fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`). Suíte verde.

## Tasks / Subtasks

- [x] **T1. Tempos do ritmo e opção** (AC: 1)
- [x] **T2. Espera entre ações e fila de rolagens** (AC: 2, 5, 6, 7)
- [x] **T3. Números sobre a criatura e movimento** (AC: 3, 4)
- [x] **T4. Testes e fechamento** (AC: 8)

## Dev Notes

- Causa medida: o inimigo age a cada 0,6 s (`enemy_step_delay_sec`), e o d20 leva 0,8 s só para assentar (`DIE_SPIN_SECONDS`). A rolagem nova substitui a anterior.
- [ASSUMPTION] Tempo de leitura depois de o dado assentar: Lento 2,5 s, Médio 1,5 s, Rápido 0,8 s. Ficam num lugar só, para ajustar depois de jogar.
- [ASSUMPTION] "Velocidade do dado" continua e cuida só do giro.
- A espera é da apresentação: `systems/combat` não a conhece.

### Teste manual

1. Lutar contra dois inimigos em cada ritmo e dizer se dá para ler tudo.

### References

- [Source: EXPERIENCE.md#Game Feel & Juice] (número de dano flutuante)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte, já com a main: 2641 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- Turno de 2 inimigos até o menu do jogador: antes 2,4 s; Lento 7,1 s; Médio 4,9 s; Rápido 3,3 s.
- `config/version` 0.9.1: há uma mensagem de rede nova (`rpc_mark`).
- Não testado: jogo manual, controle físico, PvP em dois PCs, números com "Reduzir efeitos".

### File List

- _bmad-output/implementation-artifacts/9-12-ritmo-da-luta.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
