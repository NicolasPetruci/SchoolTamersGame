# School Tamers — Sistema de Combate

**Data:** 2026-11-28
**Fonte:** `scenes/combat/combat.gd`, `scenes/combat/combat_unit.gd`, `resources/*`

Combate tático por turnos num grid isométrico. Tudo abaixo descreve o comportamento **como está implementado**.

## 1. Montagem da luta — `start_combat(player_team, enemy_team)`

1. **Arena** (modo local): largura 7–20 × altura 5–20, cada canto cortado em 0–4 células, depois ~14% das células viram buracos, desde que a arena continue conectada (flood-fill 4 direções). Em rede: retângulo fixo 8×6.
2. **UI** é construída (`_build_ui`).
3. **Spawns:** jogador na coluna 0, inimigos na última coluna, de cima para baixo (expande para colunas vizinhas se faltar célula).
4. **Unidades:** no solo, só **1 criatura do jogador** em campo (`tamed_creatures[0]`); as demais vão para o banco (`player_bench`). Em rede, 1 unidade por peer.
5. **Terreno** (só local): 4–7 obstáculos fora dos spawns, 50% pedra (altura +1, caminhável) / 50% árvore (bloqueia, 1–5 HP).
6. **Iniciativa:** `1d20 + Sentidos` por unidade, ordem decrescente.
7. Rodada 1, 3 ações bônus do jogador, esquivas reiniciadas.

## 2. Ciclo de turno

`_start_next_turn()`:
1. Checa vitória/derrota.
2. Avança na ordem pulando mortos/fugidos; ao dar a volta, nova rodada (esquivas reiniciadas).
3. Limpa "defendendo", aplica **regeneração** e depois **veneno** (dano passa por `_deal_damage`).
4. Se **atordoado**, perde o turno.
5. Câmera centraliza na unidade; abre o menu (jogador), roda a IA (inimigo/unidade sem dono no host) ou mostra "Aguardando…".

`_end_action()`: ticks de modificadores de atributo, Guardas (reverte as expiradas) e efeito negativo (reverte o expirado) → próximo turno.

## 3. Ações do jogador

| Ação | Como | Custo |
|---|---|---|
| Mover | Arrastar a própria unidade até a célula (distância Chebyshev ≤ movimento restante); pode mover várias vezes no turno | não encerra o turno |
| Desfazer movimento | Botão no painel superior esquerdo; volta à posição do início do turno | — |
| Ataque Básico | Ataque → Básico → alvo adjacente (ou árvore adjacente) | encerra o turno |
| Técnica / Mágica | 4 slots por tipo; tooltip com custo, dano médio, alcance, tipo e efeito | recurso + turno |
| Ataque em área | Pré-visualização do raio + Confirmar/Cancelar | recurso + turno |
| Habilidade especial | Ataque → [Especial] → alvo no alcance | turno (sem custo) |
| Defesa | Ativa "defendendo" até agir de novo | turno |
| Bolsa | Usar item de cura **ou** trocar criatura do banco | 1 de 3 ações bônus/luta; não encerra o turno |
| Fugir | 1d20: 1 = falha crítica (inimigo mais próximo ganha ataque garantido); 20 ou >10 = foge | turno |

Silenciado (Mudez / Inutilização): só Básico, Defesa, Bolsa e Fugir.

## 4. Acerto

`_resolve_attack_hit(natural, atacante, alvo, atributo)`:

- Alvo com **Cegueira / Ilusório / Flutuar** → acerta automaticamente.
- Rolagem do atacante = `natural + atributo + modificador de altura + Abençoar`.
- Alvo **sem esquivas restantes** na rodada → acerta automaticamente. Caso contrário consome 1 esquiva e:
  - **Defendendo:** teste oposto contra `1d20 + Resistência` (1 natural do defensor = acerta; 20 = bloqueio perfeito).
  - **Normal:** acerta se rolagem ≥ Classe de Esquiva (`dodge_class`, padrão 10).

**Naturais do atacante:**
- **1:** falha crítica — o alvo dá um ataque garantido de volta (dano = atributo do básico, mínimo 1). Técnicas gastam o recurso mesmo assim.
- **20:** acerto garantido com dano dobrado; técnicas/área **não gastam** o recurso.

## 5. Dano

| Fonte | Fórmula base |
|---|---|
| Ataque básico | atributo (Combate; Garras do Fim usa o maior entre Combate/Fortuna/Magia), mínimo 1 |
| Técnica/Magia | `1d(damage_dice) + max(atributo_usado, 0)` |
| Área | um único dado de dano para todos os alvos; cada alvo testa esquiva com o mesmo d20 |

Depois, em ordem: modificadores de tipo (abaixo) → ×2 se acerto crítico → ×2 por **altura** (atacante adjacente e mais alto) → bônus de fúria (Rei do Fim) → `_deal_damage`.

### 5.1 Tipos de dano (`DamageType`)

25 tipos em 3 categorias:

| Categoria | Tipos | Interação |
|---|---|---|
| **Físico** | Dilacerante, Cortante, Perfurante, Impactante | Defesa Física corta pela metade (cada uma empilha) |
| **Mágico** | Mental, Rúnico, Sagrado, Alquímico, Impuro, Energizado, Cósmico, Espiritual | Defesa Mágica corta pela metade |
| **Arcano** | Plasmático, Químico, Ígneo, Elétrico, Sonoro, Aéreo, Lunar, Sanguíneo, Rochoso, Vegetal, Hídrico, Solar, Gélido | Matriz arcana contra as `arcane_affinities` do alvo + Defesa Arcana |

Ataque básico e ataques sem `has_damage_type` são neutros.

**Físico/Mágico** (`_apply_common_defense_modifiers`): Defesa Específica com o tipo exato → dano 0; Reforço Físico/Mágico do atacante (+N%); cada Defesa da mesma categoria ×0,5; Fraqueza Física/Mágica no alvo ×1,5.

**Arcano** (`_apply_arcane_modifiers`):
- Atacante tem o tipo nas próprias afinidades: ×1,25 ("mesmo tipo").
- Reforço Arcano: +N%.
- Relação do defensor (primeira afinidade que não seja Igualdade):
  - **Anula** → dano 0.
  - **Resiste** ou **Fraqueza** → dano ×0,5 **e** reflete 2× o dano (pré-redução) no atacante. (Fraqueza com o mesmo efeito de Resiste foi implementada literalmente como veio da fonte.)
  - **Igualdade** → sem alteração.
- Rei do Fim no defensor: Fraqueza vira Anula e soma +10% de fúria (teto 50%).
- Cada Defesa Arcana ×0,5; Fraqueza Arcana ×1,5.

Dano final mínimo 1, salvo quando anulado (0).

### 5.2 `_deal_damage` — prevenção de morte

Se o golpe seria fatal, em ordem:
1. **Ressurreição** (Guarda) → consome e volta com 50% da vida.
2. **Sobrevida** (Guarda) → consome e fica com 1 de vida.
3. **Portal do Fim** (passiva) → 1d20 > `escape_dc` (10): foge da luta vivo.

## 6. Terreno e altura

- **Pedra:** altura +1, caminhável. Atacar de baixo para cima (adjacente) dá −5 no acerto; de cima, +5 e dano dobrado.
- **Árvore:** bloqueia. Só o ataque básico a atinge, com acerto garantido e −1 HP por golpe. Ao cair, tomba no sentido oposto ao atacante, ocupando mais uma célula (tronco); quem estiver ali leva 1d6 e é empurrado (ou fica preso se não houver espaço).
- **Visão (tocha):** células além de `vision_range` (4) de qualquer unidade do jogador escurecem em faixas (0,68 / 0,42 / 0,22). É só visual — a IA e o alcance ignoram isso.

## 7. Efeitos

Duas pipelines:

- **`EffectData` (7 tipos)** — `_apply_effect`: Cura, ±Combate, ±Resistência (por `EFFECT_DURATION_TURNS`=3 ou escala de nível), Atordoar (+1 turno), Envenenar. Usado por itens de cura e habilidades sem referência ao catálogo.
- **`EffectCatalog` (64 tipos)** — `_apply_catalog_effect`, usado por `AttackData.bonus_effect` (aplicado após acerto com dano > 0) e `AbilityData` com `has_catalog_reference`.

Magnitude/duração escalam por nível via `EffectLevelScaling` quando marcado:

| Faixa de nível | Multiplicador | Turnos |
|---|---|---|
| 1–5 | ×1,0 | 2 |
| 6–10 | ×1,25 | 3 |
| 11–15 | ×1,5 | 3 |
| 16–20 | ×1,75 | 4 |
| 21–25 | ×2,0 | 4 |
| 26–30 | ×2,25 | 5 |

### 7.1 Guardas (20, positivas, empilham sem limite)

| Guarda | Mecânica implementada |
|---|---|
| Sobrevida / Ressurreição | evita a morte (1 HP / 50% HP), consumida |
| Purificação | remove o efeito negativo ativo |
| Energização | recupera N% de todas as energias |
| Sobremana / Sobrevigor | +N no máximo de mana/vigor (revertido ao expirar) |
| Revigor / Cura | recupera N de vigor / vida |
| Camuflagem | +1 esquiva por rodada |
| Resistência Física/Mágica/Arcana | Defesa temporária da categoria |
| Invisibilidade | a IA não mira a unidade |
| Reforço Físico/Mágico/Arcano | +N% de dano da categoria |
| Regeneração | cura N por turno |
| Proteção | bloqueia roubos (consumida) |
| Aceleração | +N de movimento |
| Abençoar | +N no acerto |

### 7.2 Controles de Grupo (26, negativos — no máximo 1 por alvo; um novo substitui o anterior)

- **Instantâneos (10, não ocupam o slot):** Roubo de Energia/Vida/Vigor/Resistências (bloqueados por Proteção), Execução Verdadeira (mata; bloqueada por Purificação), Execução Falsa (mata; teste contra a Classe de Esquiva do conjurador com todos os atributos), Justiça e Penetração/Perfuração (dano extra), Impureza (veneno de 1 turno).
- **Persistentes (16):** atordoamento (Traição, Pesadelo, Congelado, Sonho), silêncio (Mudez), acerto automático (Cegueira), dano por turno (Afogado, Radioativo, Queimadura, Epidemia, Sufocado, Envenenado), −Sentidos (Surdez), −Combate (Sedução), −Combate e −Magia (Amaldiçoar), alvo forçado da IA (Provocar).
- **Resistência:** `1d20 + atributos ≥ CD` (CDs como `5/10/15 + nível`), ou "Necessário qualquer Guarda / Guarda X" (consome a guarda). "Até fim do combate" vira 999 turnos.

### 7.3 Efeitos Especiais (18, negativos — mesmo slot único)

Atordoamento (Descarga, Prisão, Atordoamento), dano por turno (Sangramento, Anêmico, Necrose), −Combate (Loucura, Amedrontado, Desleixo), −Perícia (Emburrecido), −Resistência (Abalado), −movimento (Lentidão), silêncio (Inutilização), acerto automático (Ilusório, Flutuar), +50% de dano recebido por categoria (Fraqueza Física/Mágica/Arcana).

## 8. Passivas de evolução (`PassiveTraitData`)

| Passiva | Efeito |
|---|---|
| Portal do Fim | ao receber golpe fatal, 1d20 > 10 → foge da luta vivo |
| Garras do Fim | básico usa o maior entre Combate/Fortuna/Magia; abater com básico recupera 25% de cada energia |
| Rei do Fim | Fraqueza arcana vira Anula; cada golpe desses dá +10% de dano (teto 50%) |

## 9. IA (`_run_ai_turn`)

1. Alvo: quem a provocou (Provocar), senão o inimigo visível mais próximo (ignora Invisibilidade).
2. Se estiver mais baixa que o alvo, tenta subir numa célula adjacente ao alvo de altura ≥ à dele, alcançável no movimento.
3. Se não estiver adjacente: BFS em 8 direções até uma célula vizinha do alvo. Se o desvio passar de `distância + 2` ou não houver caminho, ataca uma árvore adjacente (preferindo uma que caia em cima do alvo).
4. Anda até `movement` passos; se ficar adjacente, ataque básico; senão encerra.

A IA só usa ataque básico — não usa técnicas, habilidades, defesa nem fuga.

## 10. Fim da luta e XP

- Sem unidade do jogador viva → derrota; sem inimiga viva → vitória. Unidades que fugiram contam como fora da luta.
- XP total = Σ (10% de `nível_inimigo × 100`) — ex.: inimigo de nível 5 = 50 XP.
- Solo: dividido igualmente entre todas as criaturas do jogador que estiveram em campo (inicial + trocadas). Rede: cada unidade sobrevivente recebe o total.
- `add_xp` pode subir vários níveis, gerar pontos de atributo e aplicar estágios de evolução; tudo vai para o log.

## 11. HUD e controles

- **Topo-esquerda:** turno atual, barra de vida da última criatura do jogador que agiu, "Desfazer Movimentação".
- **Topo-direita:** log (últimas 8 linhas), minimizável.
- **Rodapé:** barra de ações (Ataque / Defesa / Bolsa (n/3) / Fugir e submenus).
- **Inferior-esquerda:** inspeção da última célula clicada.
- Células: losango colorido + ícone por forma (quadrado = unidade, triângulo = árvore, círculo = pedra) e tingimento de alcance/alvo.
- **Câmera:** zoom inicial ajustado à arena; roda do mouse (0,6×–3×) ancorada no cursor; arrastar fora da unidade ou setas/WASD (480 px/s) fazem pan; ao começar cada turno, centraliza na unidade da vez.
