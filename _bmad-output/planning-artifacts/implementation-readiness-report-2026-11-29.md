---
stepsCompleted: [1, 2, 3, 4, 5, 6]
status: complete
readiness: READY (após correções)
documentsIncluded:
  - gdds/gdd-school-tamers-2026-11-28/gdd.md
  - game-architecture.md
  - epics.md
  - ux-designs/ux-school-tamers-2026-11-29/DESIGN.md
  - ux-designs/ux-school-tamers-2026-11-29/EXPERIENCE.md
  - narrative-design.md (apoio)
---

# Implementation Readiness Assessment Report

**Date:** 2026-11-29
**Project:** School Tamers

## Document Inventory

| Tipo | Documento | Tamanho | Modificado |
|---|---|---|---|
| GDD | `gdds/gdd-school-tamers-2026-11-28/gdd.md` (v1.1) | 47,9 KB | 2026-11-29 00:28 |
| Arquitetura | `game-architecture.md` | 46,3 KB | 2026-11-29 00:34 |
| Épicos e histórias | `epics.md` | 67,3 KB | 2026-11-29 00:57 |
| UX | `ux-designs/ux-school-tamers-2026-11-29/DESIGN.md` + `EXPERIENCE.md` | 9,9 + 15,0 KB | 2026-11-29 00:47 |
| Apoio | `narrative-design.md` | 60,0 KB | 2026-11-29 00:13 |

- **Formato:** nenhum documento dividido em pastas; nenhum documento obrigatório faltando.
- **Épicos:** `gdds/.../epics.md` (9 KB) é o resumo de alto nível do GDD e fica como complemento. A fonte
  da avaliação é `epics.md` (67 KB), confirmado pelo designer.

## GDD Analysis

O GDD v1.1 não numera requisitos. A lista abaixo foi extraída de todas as seções do GDD (mecânicas M1–M5,
elementos de RPG e de tática, progressão, nível, arte, especificações técnicas) e conferida com as
decisões v1.1 do decision-log.

### Functional Requirements

**Combate base (regras SoH)**
FR1: O combate é por turnos numa grade quadrada sobre o overworld, gerada proceduralmente (7–20 × 5–20 células, cantos cortados de 0–4, ~14% de buracos com conectividade garantida).
FR2: A iniciativa é 1d20 + Sentidos, em ordem decrescente, e as esquivas (padrão 1 por rodada) se renovam a cada rodada.
FR3: O acerto é d20 + atributo + altura (±5) + buff contra a Classe de Esquiva (padrão 10); cada esquiva consome 1 esquiva e, sem esquivas, o golpe acerta; alvo defendendo faz teste oposto contra 1d20 + Resistência.
FR4: 20 natural dá dano ×2 sem gastar o custo; 1 natural dá contra-ataque ao alvo e o custo é gasto.
FR5: O dano aplica, em ordem: tipo arcano (mesmo tipo ×1,25; Resiste ×0,5; **Fraqueza ×2**; Anula 0), Defesas (×0,5 por Defesa da categoria; Defesa Específica anula), **matriz de tipos de criatura 11×11 (×1,5 / ×0,5 / 0 se imune)**, crítico e altura (atacante adjacente e mais alto ×2); o dano final é no mínimo 1, exceto anulado ou imune.
FR6: Atributos e equipamento entram no dano (básico = atributo, mínimo 1; Técnica = 1d(dado) + max(atributo, 0)); os modificadores atuais do protótipo continuam (reflexo 2× no Resiste, Reforço +N%, Fraqueza de categoria ×1,5, fúria do Rei do Fim).
FR7: As ações da criatura são: ataque básico, Técnica/Magia (com custo), Área (com pré-visualização), habilidade especial (encerram o turno); Defender (até o próximo turno); Bolsa (item ou troca, 1 de 3 ações bônus, não encerra o turno); Fugir (1d20 > 10 ou 20 natural; 1 natural dá ataque garantido ao inimigo).
FR8: O movimento usa distância de Chebyshev (padrão 3 células), não encerra o turno e pode ser desfeito.
FR9: O terreno tem pedra (altura +1, pisável), árvore (bloqueia, 1–5 HP, só o ataque básico a atinge com acerto garantido, ao cair causa 1d6 e empurra), buracos (intransponíveis) e escuridão (a tocha dá visão de 4 células).
FR10: Os 64 efeitos de status do SoH funcionam com escala por nível e CD.
FR11: A IA usa Técnicas e Magias, prioriza quem a provocou e depois o inimigo visível mais próximo, e busca terreno mais alto.
FR12: Vitória: todos os inimigos derrotados ou em fuga. Derrota: todas as criaturas do jogador caídas. Fuga encerra sem vitória.
FR13: Troca obrigatória: quando a criatura em campo cai e há reserva viva, o jogador escolhe a substituta (grátis, mesma célula e lugar na iniciativa), também no PvP.
FR14: A criatura que sai pelo Portal do Fim fica fora até o fim da luta e não volta por troca.
FR15: Até 4 inimigos selvagens na grade; ninhada (30% de chance de 1d6 cópias) limitada a 4; grupos podem misturar espécies.

**Aluno no combate**
FR16: O aluno fica fora da grade, nunca é alvo e nunca cai; tem Vida, Vigor e Energia da classe próprios, que só se recuperam por completo na escola (no campo, só com itens).
FR17: O aluno tem 1 ação por rodada (atacar, curar, defender, habilidade, magia ou item) e pode usá-la a qualquer momento pelo botão Intervir, inclusive no turno do inimigo; usar item gasta a ação **e** 1 das 3 ações bônus.
FR18: Skills de reação disparam com eventos do combate e consomem a ação da rodada; o jogador escolhe a cada rodada entre agir e guardar a ação.
FR19: O acerto do aluno é d20 + atributo contra a CE do alvo.
FR20: O aluno conhece até 10 skills e leva 4 ativas; a troca das ativas só acontece na escola.
FR21: As 4 skills iniciais de classe funcionam: Cura Rápida (10% da Vida máx., 10 Mana), Ataque Rápido (reação a erro inimigo, 1d6 + Combate, 10 Vigor), Defesa Rápida (reação a Técnica/Magia, teste oposto, anula o dano, 10 Vigor), Atrapalhar (reação a 2 acertos seguidos, −1d4 no próximo acerto, 10 Mana).
FR22: A sinergia espécie × classe dá bônus de acerto de 0 a +3 à criatura (tabela proposta no GDD).
FR23: "Ser auxiliado": uma selvagem ajuda o aluno até o fim da luta e foge depois, por rivalidade natural (2+ inimigos de espécies rivais) ou por skill do aluno (teste de Carisma contra CD).

**Criação do aluno**
FR24: O jogador define nome e aparência; escolhe uma das 8 raças do SoH (bônus +3/−1 conforme a tabela do GDD), uma das 4 classes (fixa) e uma ambição (maior domador, militar ou estudante comum).
FR25: Os atributos do aluno são rolados com 1d4 e distribuídos livremente, com uma distribuição padrão por classe, na criação e a cada nível [A9].

**Ovos e criaturas**
FR26: O jogador escolhe 1 de 4 ovos iniciais (Dragão do Fim, Lobo Negro do Mar, Serpente Basilisco de Duas Cabeças, Tartaruga de Cristal) e dá nome à criatura; o ovo inicial choca em 5 dias.
FR27: Ovos vêm de drop de fêmea derrotada (10–25% por espécie; sexo só no sprite), de ninhos no mapa e de recompensa de missão.
FR28: A chocagem leva 1–10 dias por espécie e exige clima ou uma das 11 incubadoras (uma por tipo de criatura), obtida por aluguel ou por amizade com o NPC de incubação.
FR29: Adornos opcionais (comprados, um por tipo de criatura) melhoram atributos iniciais, trocam a skill ou ajudam a chocar.
FR30: O time tem 3 criaturas, 1 em campo; as demais ficam no estábulo da escola; o jogador controla a criatura no turno dela.
FR31: As criaturas ganham XP no combate, inclusive as caídas (voltam com 1 de Vida se subirem de nível); XP por vitória = 10% de (nível do inimigo × 100) por inimigo; curva crescente 50·N·(N−1) [A10]; +2 Vida e +1 Vigor por nível e 1 ponto de atributo nos níveis 5/10/15/20/25/30; evolução automática por nível.

**Escola, calendário e progressão do aluno**
FR32: O dia tem 3 períodos (manhã, tarde, noite); manhã = aulas (ou exploração em dia sem aula), tarde = exploração ou aula de combate, noite = exploração ou toque de recolher com NPCs.
FR33: No máximo 1 exploração por dia; cada exploração consome um período inteiro; sair para a região consome 1 período; em dia sem aula, a volta consome o período seguinte.
FR34: A semana tem 7 dias e 4 aulas em dias sorteados a cada semana; a cota semanal é assistir às 4; eventos aleatórios competem com as aulas.
FR35: Aulas são atividades curtas (quiz, minigame ou luta de treino); aulas de XP dão XP ao aluno; aulas de skill ensinam uma skill nova só se o aluno acertar tudo; as disciplinas são as 20 Áreas do Conhecimento do SoH.
FR36: O aluno vai do nível 1 ao 15.
FR37: Faltar a uma aula vale 1 advertência; cota não cumprida (atividades que não são aula) vale 2; a contagem zera por ano letivo.
FR38: Com 10 advertências: todas as criaturas são recolhidas, o aluno fica 10 dias em aula obrigatória, recupera 1 criatura à escolha e as demais podem ser resgatadas com 10 pontos de Provação cada.
FR39: A escola é o único lugar com cura completa, chocagem e save (3 slots).
FR40: Derrota na exploração leva o aluno de volta à escola e ele perde o resto do dia.

**Exploração e região**
FR41: Encontros são aleatórios e escondidos no mato (substituem os monstros visíveis do protótipo).
FR42: Cada região tem 2 ecossistemas com 16 espécies cada, divididas por período (4 manhã, 4 tarde, 4 noite, 4 qualquer); na v1.0 só o litoral da Região 1 (Vila Allegria) está disponível.
FR43: Ninhos ficam espalhados pelo mapa.
FR44: Comprar o mapa da cidade na loja da escola revela a área [A4].
FR45: Uma região fechada não pode mais ser visitada; o conteúdo e as missões dela expiram.

**NPCs, amizade e missões**
FR46: Amizade de 1 a 7 por NPC; cada conversa tem respostas −1/0/+1, ajustadas por aversão ou afinidade do NPC à raça e à ambição do aluno (tabela do GDD; aversão e afinidade juntas se anulam [A12]).
FR47: Os limiares por nível são 4/6/8/10/12/14 pontos; os pontos param no limiar até a missão de grau; negativos baixam o saldo até 0 sem derrubar nível; a aversão de raça some no nível 5.
FR48: Uma conversa que vale pontos por NPC por dia; até 3 NPCs no toque de recolher e 1 nos outros períodos na escola [A14].
FR49: A missão de grau libera a passagem de nível (presente, pegar algo, lutar ou passar tempo juntos); cada nível libera itens, habilidades ou serviços (ex.: incubadoras).
FR50: Missões de NPC têm 7 tipos (derrotar, entregar item, achar ninho, escoltar, questionário, encontrar um lugar, falar com pessoas); a recompensa é maior que a mesada e pode vir em itens.
FR51: Os estados de missão são disponível → ativa → concluída, falhada ou expirada; toda missão expira quando a região fecha; na falha, o jogador indeniza o NPC e o saldo pode ficar negativo.

**Economia e itens**
FR52: As moedas vêm de missões, da mesada mensal e da carta dos pais; derrotar criaturas não dá moedas.
FR53: A carta dos pais chega todo fim de mês com 25% da mesada; nas cartas dos meses pares, o jogador pede 1 item grátis (Pão caseiro, Torta da mamãe, Chá de ervas da vó, Adorno entalhado, Ninho de palha trançada), entregue na carta seguinte; no embarque, os pais dão 3 Pães caseiros.
FR54: A loja da escola vende comida (Vida), líquidos (Vigor), poções (Energia, Vigor, Vida), mapas da cidade e itens básicos; o comércio local vende armas, armaduras, itens e ovos da região.
FR55: A bolsa tem 4 abas (Criaturas, Cura, Gerais, Chave).
FR56: Equipamento: aluno com 1 armadura, 1 arma principal, 1 secundária e 2 acessórios; criatura com 1 armadura, 1 arma principal e 1 acessório.

**Provação**
FR57: A Provação é um combate contra o xamã da cidade, que usa uma criatura alfa (espécie local maior, com atributos reforçados e ataques exclusivos); itens ficam desabilitados; as skills de classe do aluno são permitidas [A3].
FR58: Maestria = derrotar todas as criaturas do xamã; rende 1d20 pontos de Provação (10 resgatam uma criatura confiscada; 15 desbloqueiam uma skill nas aulas).
FR59: A primeira tentativa é obrigatória e a história segue com derrota; a maestria pode ser tentada de novo 1 vez por semana enquanto a região estiver aberta.
FR60: A criatura alfa pode dropar um Pergaminho de Conhecimento que ensina um de seus ataques exclusivos.

**PvP rankeado**
FR61: Combate 1v1 online com matchmaking; cada jogador entra com o próprio save (aluno + 3 criaturas).
FR62: Ligas Ferro → Prata → Ouro → Esmeralda → Diamante → Infinito; vitória dá 1d10 + vitórias seguidas (sem teto); derrota tira 1d20 e zera a sequência; promoção com 100 pontos e 3 vitórias seguidas.
FR63: Quem desconecta perde 20 pontos fixos e zera a sequência; o oponente não ganha pontos e mantém a sequência.

**História e narrativa (v1.0)**
FR64: Os 12 beats da v1.0 acontecem em dias e períodos fixos do calendário, são obrigatórios e tocam ao voltar à escola se o aluno estiver explorando.
FR65: A v1.0 termina no confronto com os herdeiros (beat 12): o segundo ovo do jogador é recuperado e o roubo é revelado; se o jogador perder, a cena se repete no dia seguinte.
FR66: Diálogos com respostas escolhidas; a ambição muda algumas falas por cena-chave e a raça muda reações de NPCs; acontecimentos não mudam.
FR67: Os 10 documentos de lore são encontráveis no mundo e só dão lore.

Total FRs: 67

### Non-Functional Requirements

NFR1: 60 FPS estáveis (≤ 16,6 ms por frame) no overworld e no combate com arena de 20×20, na máquina mínima de referência (Core 2 Quad 2,7 GHz, 4 GB RAM, GTX 660).
NFR2: No máximo 20 s para iniciar o jogo, carregar um save ou entrar numa região.
NFR3: Sem queda de quadros perceptível ao abrir a arena sobre o mapa.
NFR4: Nenhum save corrompido e nenhum travamento ao longo do 1º mês jogado de ponta a ponta.
NFR5: Todo o combate, inclusive as reações do aluno, jogável só com o controle; teclado/mouse e controle com mesmo peso.
NFR6: Localização em PT-BR (principal), EN e IT; nomes italianos de lugares iguais em todos os idiomas; ~30% de folga de texto na UI.
NFR7: Rolagens sempre visíveis na tela, com a conta.
NFR8: Plataforma PC Windows, distribuído pelo Steam.
NFR9: Save local em 3 slots, só na escola; sem proteção contra trapaça na v1.0 (decisão consciente).
NFR10: Sem dublagem; no máximo sons curtos por personagem.
NFR11: Arte em pixel art 16×16 (personagens e criaturas) e tiles isométricos 32×16; sexo da criatura visível só no sprite.
NFR12: Trilha em orquestra leve, com faixas para manhã, tarde, noite, combate, Provação e PvP (mínimo 6, podem ser provisórias).

Total NFRs: 12

### Additional Requirements

- **Controles de câmera do combate:** zoom de 0,6× a 3× pela roda do mouse e pan por arrastar/setas/WASD a
  480 px/s (seção Controls). Não estão numerados como FR.
- **Decisões em aberto no GDD (não bloqueiam):** taxa de encontro, rivalidades e CD, valor da mesada e
  preços, venda de itens, viagem rápida, consequência da dívida, fórmula do NG+, bestiário.
- **Suposições do GDD:** A1, A3–A15 (sinergia, skills na Provação, mapa, máquina de referência, visual por
  classe, trilha, cota, atributos 1d4, curva de XP, grupos mistos, amizade, bônus por raça, conversas por
  dia, carta dos pais).
- **Restrições:** dev solo; v1.0 entregue de uma vez, sem fases; trapaça no PvP aceita; Android fora.

### GDD Completeness Assessment

O GDD está **completo e claro para a v1.0**: as mecânicas têm números, as suposições estão indexadas e o
escopo fora da v1.0 está explícito. As lacunas são de **balanceamento e conteúdo** (bestiário, preços,
taxa de encontro, rivalidades), não de design de sistema. Os controles de câmera do combate são o único
comportamento do GDD sem número de FR.

## Epic Coverage Validation

### Coverage Matrix

| FR | Epic Coverage (histórias) | Status |
|---|---|---|
| FR1 | Story 1.6 | ✓ Covered |
| FR2 | Story 1.2 | ✓ Covered |
| FR3 | Story 1.2 | ✓ Covered |
| FR4 | Story 1.2 | ✓ Covered |
| FR5 | Story 1.3 | ✓ Covered |
| FR6 | Story 1.3 | ✓ Covered |
| FR7 | Story 1.4, 1.9 | ✓ Covered |
| FR8 | Story 1.4 | ✓ Covered |
| FR9 | Story 1.6 | ✓ Covered |
| FR10 | Story 1.7 | ✓ Covered |
| FR11 | Story 1.8 | ✓ Covered |
| FR12 | Story 1.9 | ✓ Covered |
| FR13 | Story 1.9, 8.3 | ✓ Covered |
| FR14 | Story 1.9 | ✓ Covered |
| FR15 | Story 1.10 | ✓ Covered |
| FR16 | Story 2.2, 2.3 | ✓ Covered |
| FR17 | Story 2.4 | ✓ Covered |
| FR18 | Story 2.5 | ✓ Covered |
| FR19 | Story 2.4 | ✓ Covered |
| FR20 | Story 2.6 | ✓ Covered |
| FR21 | Story 2.5 | ✓ Covered |
| FR22 | Story 2.7 | ✓ Covered |
| FR23 | Story 5.4 | ✓ Covered |
| FR24 | Story 2.1 | ✓ Covered |
| FR25 | Story 2.2 | ✓ Covered |
| FR26 | Story 3.1 | ✓ Covered |
| FR27 | Story 5.3 | ✓ Covered |
| FR28 | Story 3.2 | ✓ Covered |
| FR29 | Story 3.3 | ✓ Covered |
| FR30 | Story 3.4 | ✓ Covered |
| FR31 | Story 3.5 | ✓ Covered |
| FR32 | Story 4.2 | ✓ Covered |
| FR33 | Story 4.3 | ✓ Covered |
| FR34 | Story 4.4 | ✓ Covered |
| FR35 | Story 4.4 | ✓ Covered |
| FR36 | Story 4.4 | ✓ Covered |
| FR37 | Story 4.5 | ✓ Covered |
| FR38 | Story 4.5 | ✓ Covered |
| FR39 | Story 4.3 | ✓ Covered |
| FR40 | Story 4.3 | ✓ Covered |
| FR41 | Story 5.2 | ✓ Covered |
| FR42 | Story 5.1, 5.2 | ✓ Covered |
| FR43 | Story 5.3 | ✓ Covered |
| FR44 | Story 5.1 | ✓ Covered |
| FR45 | Story 5.7 | ✓ Covered |
| FR46 | Story 6.2 | ✓ Covered |
| FR47 | Story 6.3 | ✓ Covered |
| FR48 | Story 6.2 | ✓ Covered |
| FR49 | Story 6.3 | ✓ Covered |
| FR50 | Story 6.4 | ✓ Covered |
| FR51 | Story 6.4 | ✓ Covered |
| FR52 | Story 4.7 | ✓ Covered |
| FR53 | Story 4.8 | ✓ Covered |
| FR54 | Story 5.5 | ✓ Covered |
| FR55 | Story 4.6 | ✓ Covered |
| FR56 | Story 5.6 | ✓ Covered |
| FR57 | Story 7.1 | ✓ Covered |
| FR58 | Story 7.2 | ✓ Covered |
| FR59 | Story 7.3 | ✓ Covered |
| FR60 | Story 7.4 | ✓ Covered |
| FR61 | Story 8.2 | ✓ Covered |
| FR62 | Story 8.4 | ✓ Covered |
| FR63 | Story 8.5 | ✓ Covered |
| FR64 | Story 10.1 | ✓ Covered |
| FR65 | Story 10.2 | ✓ Covered |
| FR66 | Story 6.1 | ✓ Covered |
| FR67 | Story 10.3 | ✓ Covered |

### Missing Requirements

Nenhum FR sem cobertura. Observação: os controles de câmera do combate (zoom 0,6×–3×, pan 480 px/s), que não têm número de FR, não aparecem explicitamente em nenhuma história (prioridade média; sugerido incluir na Story 1.4 ou 9.6).

### Coverage Statistics

- Total GDD FRs: 67
- FRs covered in epics: 67
- Coverage percentage: 100%

## UX Alignment Assessment

### UX Document Status

**Encontrado:** `ux-designs/ux-school-tamers-2026-11-29/DESIGN.md` e `EXPERIENCE.md` (status final), com
mockups da HUD de combate e do Caderno.

### Alignment Issues

**UX ↔ GDD**
- ✓ Os controles do GDD (Espaço abre a bolsa, arrastar a unidade, cursor na grade, zoom pela roda) se
  mantêm. As duas notas em aberto do GDD (botão do controle para a bolsa e para o zoom) foram resolvidas
  pelo UX: X para a bolsa e LT/RT para o zoom.
- ✓ A jornada de Lia segue os beats da v1.0 e as regras do GDD (ovo de 5 dias, Provação com repetição,
  roubo, confronto).
- ⚠️ **A jornada de Davi (PvP, passo 2) cita "arena de 8×6"**, mas a Story 8.3 e o épico E8 do GDD
  levam a arena procedural com terreno para a rede. O EXPERIENCE.md precisa ser corrigido.
- ℹ️ O **Caderno do Aluno como menu diegético** é uma adição do UX que não está no GDD. Não conflita, mas
  o GDD pode citá-lo na seção de NPCs e interface numa próxima atualização.

**UX ↔ Arquitetura**
- ✓ A resolução base de 640×360, o filtro *nearest*, a escala inteira, a localização por `tr()` e o
  backup `.bak` do save aparecem nos dois documentos.
- ⚠️ **Camadas de CanvasLayer para os overlays novos não estão definidas.** A arquitetura e o
  project-context fixam bolsa 10, diálogo 15, combate 20, bolsa em combate 25 e save slots 30. O UX
  acrescenta o Caderno, o prompt de reação, o popup do dado, os banners e o overlay de debug, sem valor.
  O prompt de reação e o popup do dado precisam ficar acima do combate (> 20).
- ⚠️ **Pausa por controle desconectado no PvP** ("só o timer de reação continua") não aparece na
  arquitetura de rede. Está coberta pela Story 9.6, mas o `CombatNetBridge` precisa tratar o caso.
- ✓ O desempenho do UX (animações de dado ~0,8 s, barras ~0,3 s, banners ~1,2 s) cabe na meta de
  16,6 ms. A opção de reduzir efeitos não tem custo.

### Warnings

- **Fonte pixel com licença comercial e Latin Extended** ainda não escolhida (suposição do DESIGN.md).
  Bloqueia a Story 9.1 e influencia a 4.10.
- **Contraste** das cores do DESIGN.md ainda não conferido com ferramenta.
- **Telas dos minigames de aula** estão fora do UX ("design de conteúdo"). A Story 4.4 depende delas.

## Epic Quality Review

### Best Practices Compliance

| Épico | Valor ao jogador | Independente | Tamanho das histórias | Sem dependência futura | Dados criados quando preciso | ACs claros | Rastreável a FR |
|---|---|---|---|---|---|---|---|
| E1 | ✓ (1.1 é história de dev, aceitável em brownfield) | ✓ | ⚠️ 1.4 grande | ✓ | ✓ | ⚠️ 1.8 vago | ✓ |
| E2 | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| E3 | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| E4 | ✓ | ✓ | ⚠️ 4.6 grande | ❌ 4.4 → 4.9; ⚠️ 4.2 → 4.4/4.5 | ✓ | ⚠️ 4.4 (minigames) | ✓ |
| E5 | ✓ | ❌ 5.7 depende do E6 | ✓ | ✓ | ✓ | ✓ | ✓ |
| E6 | ✓ | ✓ | ⚠️ 6.5 grande (conteúdo) | ✓ | ✓ | ✓ | ✓ |
| E7 | ✓ | ⚠️ 7.3 cita o beat 9 do E10 | ✓ | ✓ | ✓ | ✓ | ✓ |
| E8 | ✓ | ✓ | ❌ 8.3 do tamanho de um épico | ✓ | ✓ | ✓ | ✓ |
| E9 | ✓ (limítrofe: apresentação) | ✓ | ❌ 9.2 é produção de arte inteira | ✓ | ✓ | ⚠️ 9.2 subjetivo | ✓ |
| E10 | ✓ | ✓ | ❌ 10.1 do tamanho de um épico | ✓ | ✓ | ✓ | ✓ |

### 🔴 Critical Violations

1. **Story 8.3 (Combate completo em rede) é do tamanho de um épico.** Sincroniza comandos, efeitos,
   guardas, terreno procedural, bolsa, troca obrigatória e janela de reação num item só.
   **Correção:** dividir em 8.3a (arena procedural e comandos básicos na rede), 8.3b (efeitos, guardas e
   bolsa) e 8.3c (troca obrigatória e janela de reação de 15 s).
2. **Story 10.1 (beats 1 a 11 e cutscenes) é do tamanho de um épico.** São 11 beats com cenas próprias.
   **Correção:** uma história por semana (10.1a semana 1: beats 1–5; 10.1b semana 2: beats 6–8;
   10.1c semana 3: beat 9; 10.1d semana 4: beats 10–11).
3. **Story 9.2 (mundo em pixel art) é produção de arte inteira.** Tilesets, 20 espécies × 2 sexos e
   8 × 4 visuais do aluno. **Correção:** separar o *pipeline* (importar atlas e tilesets, uma criatura e
   um aluno de exemplo) do *conteúdo* (uma história por lote de assets: tilesets da escola, do litoral,
   criaturas iniciais, criaturas do litoral, visuais do aluno).

### 🟠 Major Issues

4. **Dependência futura dentro do E4:** a Story 4.4 (aulas sorteadas) evita "períodos bloqueados por
   beats", mas o agendador de beats só nasce na Story 4.9. **Correção:** mover a 4.9 para antes da 4.4,
   ou tirar o critério da 4.4 e colocá-lo na 4.9.
5. **Dependência entre épicos:** a Story 5.7 expira as missões da região, mas as missões (`Quests`) só
   existem no E6. **Correção:** a 5.7 fecha a região e os ninhos; a expiração das missões vai para a
   Story 6.4, ouvindo `region_closed`.
6. **E7 cita conteúdo do E10:** a Story 7.3 usa "o beat 9", que é escrito na 10.1. **Correção:** a 7.3
   cria o próprio `StoryBeatData` da Provação (semana 3), e a 10.1 apenas o reaproveita.
7. **Histórias grandes:** a 1.4 (desmontar ~3.400 linhas de `combat.gd`) e a 4.6 (Caderno com 8 abas) e
   a 6.5 (12 NPCs) podem estourar uma sessão de agente. **Correção:** 1.4 em duas (estado + controlador;
   depois ações e movimento); 4.6 em duas (moldura e navegação; depois Calendário e Bolsa); 6.5 por grupo
   de NPCs (escola; colegas; vila).
8. **Critérios vagos:** 1.8 ("quando valem mais que o ataque básico") precisa de regra mensurável
   (ex.: dano esperado maior, alvo no alcance e recurso suficiente); 4.4 depende das telas de minigame,
   que não estão especificadas; 9.2 ("parecer pronto") não é verificável.

### 🟡 Minor Concerns

9. **Story 4.2** mostra a "cota semanal" na faixa do calendário, mas a cota só existe na 4.4/4.5.
   **Correção:** a 4.2 mostra o campo vazio e a 4.4 o preenche.
10. **Controles de câmera do combate** (zoom 0,6×–3×, pan 480 px/s) não aparecem em nenhuma história.
    **Correção:** acrescentar à Story 1.4 (manter o comportamento atual) e à 9.6 (mapa de controle).
11. **Camadas de CanvasLayer dos overlays novos** sem valor definido (ver UX Alignment).

### Brownfield Checks

- ✓ A Story 1.1 integra o projeto existente (upgrade para 4.7.2 e testes).
- ✓ A 1.4 exige "sem regressão" contra o protótipo nos modos solo.
- ✓ A 4.1 troca o save por JSON; o protótipo não tem jogadores, então não há migração dos `.tres`.
- ✓ A 8.1 substitui o ENet LAN pelo Steam de forma explícita.

## Summary and Recommendations

### Overall Readiness Status

**NEEDS WORK**: a cobertura está completa (67/67 FRs, 12/12 NFRs, 25/25 UX-DRs) e os documentos estão
alinhados no essencial, mas há 3 histórias do tamanho de um épico e 3 dependências para frente que
quebram a regra de independência. **O Epic 1 pode começar já**: nenhuma das falhas críticas está nele, e
os ajustes do E1 (dividir a 1.4, tornar a 1.8 mensurável, incluir a câmera) são pequenos.

### Critical Issues Requiring Immediate Action

1. **Dividir as histórias do tamanho de um épico:** 8.3 (combate em rede), 10.1 (beats do mês) e 9.2
   (produção de arte).
2. **Remover as dependências para frente:** 4.4 → 4.9 (reordenar), 5.7 → E6 (mover a expiração das
   missões para a 6.4), 7.3 → E10 (o beat da Provação nasce na 7.3).
3. **Corrigir o EXPERIENCE.md:** a jornada de Davi cita a arena de 8×6; o PvP usa a arena procedural.

### Recommended Next Steps

1. **Aplicar as correções do relatório no `epics.md`:** dividir 1.4, 4.6, 6.5, 8.3, 9.2 e 10.1;
   reordenar 4.9 antes de 4.4; mover a expiração para a 6.4; criar o beat da Provação na 7.3; tornar
   mensuráveis a 1.8 e a 9.2; incluir a câmera do combate na 1.4 e na 9.6; ajustar a 4.2.
2. **Fechar as lacunas de documento:** valores de CanvasLayer para os overlays novos na arquitetura e no
   project-context; pausa por controle desconectado no `CombatNetBridge`; jornada de Davi no
   EXPERIENCE.md.
3. **Resolver as dependências de conteúdo antes dos épicos que as usam:** fonte pixel com licença (antes
   do E9 e idealmente da 4.10), telas dos minigames de aula (antes da 4.4), bestiário do litoral (antes
   do E5).
4. **Seguir para o `gds-sprint-planning`** com o Epic 1 como primeiro sprint.

### Final Note

Esta avaliação encontrou **14 problemas em 2 categorias** (11 de qualidade dos épicos e 3 de alinhamento
de UX), mais 3 avisos de conteúdo pendente. Resolva os problemas críticos antes de implementar os épicos
afetados. As conclusões podem ser usadas para melhorar os documentos, ou você pode seguir como está.

**Avaliado em:** 2026-11-29 · **Avaliador:** gds-check-implementation-readiness (Game Producer / Scrum Master)

## Resolution (2026-11-29)

Correções aplicadas a pedido do designer, depois da avaliação:

| # | Problema | Correção | Onde |
|---|---|---|---|
| 1 | 8.3 do tamanho de um épico | Dividida em 8.3 (arena e comandos), 8.4 (efeitos, guardas e bolsa) e 8.5 (troca, reações e pausa) | epics.md |
| 2 | 10.1 do tamanho de um épico | Dividida em 4 histórias, uma por semana (10.1–10.4) | epics.md |
| 3 | 9.2 era produção de arte inteira | Dividida em pipeline (9.2), tilesets (9.3) e criaturas e alunos (9.4), com critérios verificáveis | epics.md |
| 4 | 4.4 dependia do agendador de beats | O agendador virou a Story 4.4, antes das aulas (agora 4.5) | epics.md |
| 5 | 5.7 dependia das missões do E6 | A 5.7 fecha a região, os ninhos e os encontros; a expiração das missões foi para a 6.4 | epics.md |
| 6 | 7.3 citava conteúdo do E10 | A 7.3 cria o beat da Provação; a 10.3 o reaproveita | epics.md |
| 7 | Histórias grandes (1.4, 4.6, 6.5) | 1.4 dividida em 1.4 e 1.5; Caderno em 4.7 (moldura) e 4.8 (Calendário e Bolsa); NPCs em 6.5, 6.6 e 6.7 | epics.md |
| 8 | Critérios vagos (1.8, 4.4, 9.2) | IA com regra mensurável (agora 1.9); aulas com a especificação de conteúdo como pré-condição (agora 4.5); arte com critério verificável | epics.md |
| 9 | Cota semanal antes de existir | A faixa reserva o campo; as aulas o preenchem | epics.md (4.2) |
| 10 | Câmera do combate sem história | Incluída na 1.5 (mouse/teclado) e na 9.8 (controle) | epics.md |
| 11 | Camadas de CanvasLayer sem valor | Tabela "UI Layer Map" na arquitetura e linha atualizada no project-context | game-architecture.md, project-context.md |
| 12 | Davi citava arena de 8×6 | Trocada por arena procedural com terreno | EXPERIENCE.md |
| 13 | Pausa por controle no PvP | Regra no "UI Layer Map" da arquitetura e AC na Story 8.5 | game-architecture.md, epics.md |
| 14 | Caderno ausente do GDD | Não corrigido: não conflita; fica para a próxima atualização do GDD | — |

**Resultado:** 10 épicos e **78 histórias** (antes 67), com a cobertura mantida: 67/67 FRs, 12/12 NFRs e
25/25 UX-DRs. As histórias foram renumeradas dentro de cada épico, e as referências internas atualizadas.

**Status atualizado:** **READY** para o `gds-sprint-planning`. Continuam pendentes, sem bloquear o E1:
fonte pixel com licença (antes do E9 e da 4.11), especificação dos minigames de aula (antes da 4.5) e
bestiário do litoral (antes do E5).