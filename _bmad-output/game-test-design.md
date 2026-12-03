# Game Test Design: School Tamers — PR #2 (Derrota, troca obrigatória e monstro persistente)

**Data:** 2026-11-28 · **Nível:** targeted · **Foco:** combate e progressão
**Fonte:** [spec-derrota-troca-monstro.md](implementation-artifacts/spec-derrota-troca-monstro.md) (8 critérios de aceite) · branch `fix/derrota-troca-monstro`

---

## Overview

### Game Description

RPG de monstros com overworld isométrico (esbarrar num monstro selvagem abre a luta) e combate tático em grade por turnos. O time do jogador fica no `inventory.tamed_creatures`; dano e XP persistem entre lutas. O curandeiro cura o time inteiro.

### Target Platforms

PC Windows (Godot 4.7.1, D3D12). Coop LAN 1 host + 1 cliente (porta 8910).

### Test Scope

- **Dentro:** os três resultados da luta (vitória, fuga, derrota), a troca obrigatória (incluindo Portal do Fim), o desmaio, a recarga do monstro, o save depois do desmaio, o coop host e a tecla C.
- **Fora:** os itens adiados em [deferred-work.md](implementation-artifacts/deferred-work.md). Eles não contam como falha:
  - XP dividida com criaturas caídas;
  - Espaço abrindo a bolsa do overworld durante o combate;
  - criatura que saiu pelo Portal do Fim voltando por troca voluntária;
  - cliente coop sem remover a cópia do monstro.

---

## Risk Assessment

### High-Risk Areas

| Área | Por que | Mitigação |
|------|---------|-----------|
| Combate travado na troca obrigatória | A pausa depende de a escolha ser feita; uma bolsa que fecha sem escolher deixa o combate preso | T03–T05 |
| Resultado errado da luta | Derrota tratada como fuga (ou o contrário) decide se o monstro some e se o jogador desmaia | T06–T08, T10 |
| Save com estado ruim | Desmaio + save + recarregar precisa manter o time curado e a posição | T11 |
| Laço de lutas | Sem vida ou parado ao lado do monstro, a luta não pode recomeçar sozinha | T02, T15 |

### Risk Priority Matrix

| Prob. \ Impacto | Alto | Médio |
|---|---|---|
| **Alta** | T03, T05, T06 | T02, T15 |
| **Média** | T01, T07, T08, T11 | T09, T10, T12 |
| **Baixa** | T13 | T14, T16, T17 |

---

## Montagens de teste (temporárias, não versionar)

O jogo começa só com a Fagulha e ainda não tem captura, então a troca precisa de montagem. Claude prepara e desfaz cada uma.

- **M1 — Time com 2 criaturas:** `scenes/player/player.gd` adiciona também uma cópia de `exemplo_slime.tres` no **Novo Jogo**. Banco = Slime.
- **M2 — Fagulha fraca:** `resources/creature/exemplo_starter.tres` com `vida.current_value = 3`. Faz a queda acontecer no 1º golpe.
- **Portal do Fim:** a Fagulha já tem essa passiva (escape com d20 > 10, 50%). Nos testes **sem** Portal, se o log disser "ativa Portal do Fim e escapa", repita. Nos testes **com** Portal, repita até ele ativar.
- **Limpeza:** `git checkout -- scenes/player/player.gd resources/creature/exemplo_starter.tres`. Use um slot de save vazio.

---

## Test Categories

### 1. Core Gameplay Tests

#### 1.1 Troca obrigatória

```
SCENARIO: T03 Ativa cai no turno do inimigo com banco vivo
  GIVEN M1 + M2, luta iniciada com a Fagulha
  WHEN o inimigo derruba a Fagulha (sem Portal do Fim)
  THEN o combate pausa e abre "Escolha a proxima criatura"
  AND o Slime entra na MESMA celula da Fagulha
  AND o Slime nao tem guardas/efeitos da Fagulha (Bolsa > Slime)
  AND a luta segue na ordem normal de iniciativa
  PRIORITY: P0
  CATEGORY: gameplay
```

```
SCENARIO: T04 Ativa cai no proprio turno -> substituta nao age nesse turno
  GIVEN M1 + M2
  WHEN no turno da Fagulha voce tenta Fugir e tira natural 1 (contra-ataque garantido a derruba)
  THEN abre a escolha; depois de escolher o Slime, o PROXIMO a agir e' o inimigo
  AND o Slime so' age na vez dele na rodada seguinte
  PRIORITY: P0
  CATEGORY: gameplay
  NOTA: natural 1 e' raro; se demorar, aceite um envenenamento que mate no inicio do turno
```

```
SCENARIO: T05 Escolha obrigatoria nao pode ser evitada
  GIVEN a escolha obrigatoria aberta (T03)
  WHEN voce procura Fechar/Salvar, clica no grid e no menu de acoes
  THEN nao ha' Fechar, Salvar nem abas de item; cliques no grid/menu nao fazem nada
  AND a Fagulha caida aparece como "[sem forcas]" sem botao de troca
  AND so' escolher o Slime fecha a bolsa e retoma a luta
  PRIORITY: P0
  CATEGORY: gameplay
```

```
SCENARIO: T09 Portal do Fim com banco vivo abre a escolha
  GIVEN M1 + M2
  WHEN um golpe fatal na Fagulha ativa o Portal do Fim ("escapa da batalha com vida")
  THEN abre a escolha obrigatoria e o Slime entra na celula
  AND a luta continua (nao termina como fuga)
  PRIORITY: P1
  CATEGORY: gameplay
```

```
SCENARIO: T12 Troca voluntaria continua como antes
  GIVEN M1, luta com a Fagulha viva e acao bonus disponivel
  WHEN voce troca pela Bolsa
  THEN a troca gasta a acao bonus (nao da' pra' trocar 2x no turno)
  AND uma criatura caida no banco nao tem botao de troca
  PRIORITY: P1
  CATEGORY: gameplay
```

#### 1.2 Resultado da luta

```
SCENARIO: T08 Vitoria
  GIVEN qualquer time vivo
  WHEN o monstro selvagem cai
  THEN XP aparece como hoje e o monstro some do mapa
  PRIORITY: P0
  CATEGORY: gameplay
```

```
SCENARIO: T07 Fuga pelo botao Fugir
  GIVEN M1 (com banco vivo)
  WHEN Fugir da' certo
  THEN a luta acaba sem abrir troca, sem XP, sem desmaio
  AND o monstro fica no mapa semitransparente por ~5 s
  PRIORITY: P0
  CATEGORY: gameplay
```

```
SCENARIO: T06 Derrota total -> desmaio
  GIVEN M1 + M2 com o Slime tambem fraco (ou so' a Fagulha, sem M1)
  WHEN todas as criaturas caem (sem Portal do Fim)
  THEN aparece "Voce desmaiou e acordou perto do curandeiro."
  AND o avatar esta' ao lado do curandeiro, sem pedra/arvore em cima
  AND Bolsa: todas as criaturas com vida/vigor/energia cheios
  AND o monstro continua no mapa (nao sumiu), em recarga
  PRIORITY: P0
  CATEGORY: gameplay
```

```
SCENARIO: T10 Portal do Fim sem banco vivo -> fuga
  GIVEN so' a Fagulha (sem M1) + M2
  WHEN o Portal do Fim ativa no golpe fatal
  THEN a luta acaba como fuga: sem desmaio, sem XP, monstro em recarga
  PRIORITY: P1
  CATEGORY: gameplay
```

```
SCENARIO: T17 Nocaute duplo conta como vitoria (opcional)
  GIVEN um ataque em area com dano refletido que derruba os dois lados
  WHEN a acao resolve
  THEN vitoria com XP e o monstro some (nao desmaia)
  PRIORITY: P3
  CATEGORY: gameplay
  NOTA: dificil de reproduzir; pular se nao surgir naturalmente
```

#### 1.3 Overworld / esbarrao

```
SCENARIO: T01 Lider caido -> luta comeca com a primeira viva
  GIVEN M1; numa luta a Fagulha cai, voce troca pro Slime e VENCE (Fagulha continua com vida 0)
  WHEN esbarra no proximo monstro
  THEN a luta comeca com o Slime em campo (nao derrota instantanea)
  PRIORITY: P0
  CATEGORY: gameplay
```

```
SCENARIO: T02 Sem criatura viva nao abre luta
  GIVEN todas as criaturas com vida 0 SEM desmaio (ex: vencer com o Slime e a Fagulha caida,
        depois perder a vida do Slime... na pratica: M2 + sobreviver por Portal/fuga com vida baixa)
        — alternativa direta: Claude zera a vida no save de teste
  WHEN esbarra num monstro
  THEN aparece "Seus monstros estao sem forcas. Procure o curandeiro." com OK
  AND nao abre combate; o monstro fica semitransparente ~5 s
  AND fechar o aviso e esbarrar de novo durante a recarga nao faz nada
  PRIORITY: P1
  CATEGORY: gameplay
```

```
SCENARIO: T15 Recarga nao emenda luta com o jogador parado
  GIVEN depois de uma fuga (T07), voce fica parado ao lado do monstro
  WHEN passam os 5 s (monstro volta a opacidade normal)
  THEN nenhuma luta nova comeca enquanto voce estiver encostado
  AND se voce se afastar e voltar a esbarrar, a luta comeca
  PRIORITY: P2
  CATEGORY: gameplay
```

```
SCENARIO: T16 Curandeiro funciona depois do desmaio
  GIVEN logo apos T06
  WHEN interage com o curandeiro sem andar
  THEN o dialogo de cura abre (esta' dentro do alcance)
  PRIORITY: P2
  CATEGORY: gameplay
```

### 2. Progression Tests

#### 2.1 Save/Load System

```
SCENARIO: T11 Save depois do desmaio
  GIVEN logo apos T06
  WHEN salva num slot vazio, volta ao menu e carrega
  THEN time curado, avatar perto do curandeiro, monstro que venceu ainda no mapa (ou respawnado)
  PRIORITY: P1
  CATEGORY: progression
```

### 3. Multiplayer Tests

```
SCENARIO: T13 Coop host — derrota/fuga mantem o monstro
  GIVEN host + cliente (127.0.0.1), luta coop iniciada pelo host
  WHEN a luta termina sem vitoria (fuga ou derrota)
  THEN no host o monstro continua no mapa, semitransparente ~5 s
  AND nao aparece escolha de troca nem desmaio em nenhum dos dois
  AND numa luta vencida o monstro some no host
  PRIORITY: P1
  CATEGORY: multiplayer
  NOTA: no cliente a copia do monstro nunca some e nao fica transparente (adiado, nao e' falha)
```

### 4. Platform Tests

```
SCENARIO: T14 Combate de debug (tecla C) inalterado
  GIVEN overworld solo
  WHEN aperta C e perde ou vence
  THEN comportamento igual ao de antes: sem desmaio, sem recarga, sem aviso
  PRIORITY: P2
  CATEGORY: platform
```

---

## Coverage Matrix

| Feature | P0 | P1 | P2 | P3 |
|---------|----|----|----|----|
| Troca obrigatória | 3 (T03, T04, T05) | 2 (T09, T12) | — | — |
| Resultado da luta | 3 (T06, T07, T08) | 1 (T10) | — | 1 (T17) |
| Esbarrão / recarga | 1 (T01) | 1 (T02) | 2 (T15, T16) | — |
| Save | — | 1 (T11) | — | — |
| Coop | — | 1 (T13) | — | — |
| Debug | — | — | 1 (T14) | — |
| **Total (17)** | **7** | **6** | **3** | **1** |

Ordem sugerida, que aproveita a montagem: M1 + M2 → T03, T05, T09, T12, T04 → T01 → T07, T15 → T06, T16, T11 → sem M1: T10, T02 → T14 → coop T13.

---

## Automation Strategy

### Recommended for Automation (Unit/Integration)

- `combat.gd:_first_living_creature` (static): escolha do líder com mortas no começo e no meio da lista.
- `_check_victory` / `Outcome`: vitória antes de derrota; fuga quando `has_fled`.
- `_needs_forced_swap`: solo, banco vivo, inimigo vivo, fuga por escolha.
- `wild_monster.gd:start_cooldown`: alpha, fim da recarga, re-arme só depois que o jogador sai do raio.

Hoje não há framework de testes. Os scripts SceneTree temporários do PR cobriram parte disso. Adotar GUT ou gdUnit4 só se você pedir (`gds-test-framework`).

### Manual Testing Required

- Tudo que tem UI e fluxo de turno: T01–T16 acima.

---

## Resultados (2026-11-28)

- **Aprovados no jogo (relato do usuário):** T03, T05, T12, T01 (troca obrigatória, bolsa sem saída, troca voluntária, líder caído). Montagens M1/M2 desfeitas.
- **Não executados:** T04, T06, T07, T09, T10, T11, T13, T14, T15, T16, T17. O PR #2 foi mergeado sem eles; rodar numa próxima sessão de playtest.

## Next Steps

1. Rodar os cenários P0 e P1 no jogo com as montagens M1/M2 (Claude prepara e desfaz).
2. Falha → corrigir com `gds-quick-dev` na mesma branch. Tudo passando → merge do PR #2.
3. Depois: itens adiados (`gds-quick-dev`) e, para features novas, `gds-gdd`.

---

**Validação (checklist.md):** cenários em GIVEN/WHEN/THEN com prioridade e categoria; P0 cobre os riscos que travam o jogo; há matriz de cobertura e estratégia de automação. Certificação de plataforma, economia, conquistas e latência não se aplicam a este PR.
