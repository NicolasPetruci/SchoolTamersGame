---
stepsCompleted: [1, 2, 3, 4]
status: complete
inputDocuments:
  - _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md
  - _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/epics.md
  - _bmad-output/planning-artifacts/game-architecture.md
  - _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/DESIGN.md
  - _bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/EXPERIENCE.md
  - _bmad-output/planning-artifacts/narrative-design.md
  - _bmad-output/project-context.md
---

# School Tamers - Epic Breakdown

## Overview

This document provides the complete epic and story breakdown for School Tamers, decomposing the requirements from the GDD, UX Design if it exists, and Architecture requirements into implementable stories.

Escopo: **v1.0** (primeiro mês do ano letivo). Itens do jogo completo aparecem só quando a v1.0 precisa
da base deles.

## Requirements Inventory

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

### NonFunctional Requirements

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

### Additional Requirements

**Base técnica (arquitetura)**
- Sem template inicial: projeto brownfield. A primeira história do E1 atualiza o projeto para Godot **4.7.2** e instala o **gdUnit4** com a pasta `tests/`.
- Desmontar o `combat.gd` em `CombatRules` (puro), `CombatState`, `CombatController`, `CombatEvents`, `ReactionSystem`, `CombatAI`, `CombatView` e `CombatNetBridge`; toda ação é um comando `Dictionary`.
- `Dice` com RNG por combate (seed no host); proibido `randi()` fora dele.
- Novos autoloads: `GameEvents`, `GameMode`, `Log`, `ContentDB`, `Settings`, `MusicDirector`, `Calendar`, `StoryDirector`, `Quests`, `Friendship`, `Economy`; estado salvo nos `*State` do `PlayerData`.
- Conteúdo por id (`StringName`) em `data/`, com validador do `ContentDB` no editor; números de balanceamento no `BalanceConfig`.
- Save em JSON versionado (`save_version`, migrações, `to_dict`/`from_dict`); conteúdo no save só por id; backup `.bak`.
- Localização via `TranslationServer` (CSV para UI + exportação do Dialogue Manager); fonte com acentos.
- Dialogue Manager 4 para diálogos e cutscenes como dados (**spike antes do E6**).
- PvP: GodotSteam + `SteamMultiplayerPeer`, lobbies com metadados de liga e versão, leaderboard do Steam para as ligas, SteamID como identidade, AppID 480 no desenvolvimento (**spike antes do E8**).
- Render: `TileMapLayer` isométrico 32×16, atlas de sprites, filtro *nearest*, escala inteira a partir de 640×360; renderer Compatibility se o Lit funcionar nele (**spike no início do E9**).
- Estrutura de pastas `resources/`, `systems/`, `scenes/`, `data/`, `assets/`, `tests/`; mover arquivos só pelo editor.
- Erros: retorno `{ok, value, error}`; `Log` com categorias fixas e arquivo em `user://logs/`.
- Ferramentas de debug (console F1, overlay F3) só em build de debug.
- `ConfigFile` para preferências do jogador (`user://settings.cfg`).
- Export preset Windows Desktop x86_64 no E10; distribuição por SteamPipe.
- MCPs GoPeak e Context7 configurados no ambiente de desenvolvimento.

**Narrativa (conteúdo de v1.0 que exige implementação)**
- Agendador de beats por dia e período, com beats pendentes e reagendamento do confronto.
- Cutscenes no motor (~6 maiores) com câmera roteirizada; pular e acelerar.
- Caixa de diálogo com retrato e nome; variantes por marcador de ambição e raça.
- 12 NPCs principais com atitudes de raça e ambição (tabela no narrative-design), amizade com Cássio só depois do beat 12.

### UX Design Requirements

UX-DR1: Tokens do DESIGN.md (cores `night-*`, `paper`, `ink`, `star-gold`, `serpent-red`, barras `health`/`vigor`/`energy`, `reaction`, críticos) implementados como tema único reutilizável no código de UI.
UX-DR2: Fonte pixel com Latin Extended e licença comercial, nos 5 papéis (título 16, corpo 11, rótulo 9, numérico mono 11, dado 24) na base 640×360.
UX-DR3: Grade de 4 px, margem segura de 16 px e âncoras fixas da HUD (iniciativa no alto, criatura do jogador embaixo à esquerda, inimigo no alto à direita, aluno embaixo à direita, d20 no centro, log à esquerda).
UX-DR4: Caderno do Aluno (pausa diegética) com 8 abas navegáveis por LB/RB ou Q/E, lembrando a posição do cursor: Calendário, Bolsa, Criaturas, Bestiário, Amizades, Missões, Biblioteca, Opções.
UX-DR5: Faixa do calendário no overworld com data, dia da semana, ícone do período, cota semanal (●●○○), moedas e ícone de beat pendente.
UX-DR6: Painel de criatura com nome, nível, sexo, barras de Vida/Vigor/Energia com rótulo e número; Vida abaixo de 25% em `health-low` piscando; animação da barra em ~0,3 s.
UX-DR7: Painel do aluno com retrato, recursos, gema de ação (acesa/apagada) e botão Intervir com glifo do dispositivo.
UX-DR8: Prompt de reação: cartão com brilho `reaction`, skill, custo e efeito; várias opções lado a lado; aceitar/recusar com um botão; anel de 15 s no PvP; grade visível e resto da HUD escurecido 30%.
UX-DR9: Popup do d20: dado girando ~0,8 s com a conta completa; 20 natural com flash, parada ~80 ms e tremor; 1 natural com dado torto e tom grave; testes opostos com 2 dados lado a lado.
UX-DR10: Log de rolagens recolhível com as últimas 20 rolagens e contas.
UX-DR11: Barra de iniciativa com ícones em ordem e o turno atual destacado.
UX-DR12: Caixa de diálogo de papel com retrato, plaqueta de nome e 3 respostas sem mostrar pontos; ícone discreto de amizade subindo/descendo depois.
UX-DR13: Itens desenhados como objetos reais (pergaminhos, poções, selas, espadas, varinhas); bolsa como mochila de couro com 4 bolsos.
UX-DR14: Banners com corte diagonal (estilo Persona) para "NOVA SEMANA", "PROVAÇÃO!", "OVO CHOCOU!", início de combate e vitória (~1,2 s).
UX-DR15: Transições de carregamento diegéticas (página virando, ilha planando), nunca spinner solto.
UX-DR16: Mapa de controles do EXPERIENCE.md (Start/Tab Caderno, X/Espaço Bolsa, Y/R Intervir, Select/L log, LB/RB ou Q/E abas, segurar A/Enter acelera), com glifos por dispositivo detectado.
UX-DR17: Tela de remapeamento completa por esquema, com detecção de conflito e restaurar padrão.
UX-DR18: Confirmação por segurar o botão em ações destrutivas (desistir da Provação, soltar criatura, sair do PvP).
UX-DR19: Vibração leve/média/forte para acerto, crítico recebido e 20 natural.
UX-DR20: Opções de acessibilidade: modos de daltonismo (3), tamanho de texto (3 níveis), reduzir efeitos (zera tremor/flash/parada), velocidade do dado (normal/rápida/instantânea), legendas de sons importantes, segurar ou alternar, avanço do diálogo manual ou automático.
UX-DR21: Estados de UI: criatura caída com escolha imediata da substituta; ação do aluno gasta; beat pendente; avisos de advertência em 5 e 8; aviso de região fechando (7/3/1 dias); save corrompido como "Página rasgada" com backup; desconexão no PvP com as mensagens definidas; controle desconectado pausa o jogo.
UX-DR22: Telas de criação do aluno (nome/aparência → raça com bônus → classe com skill inicial → ambição → confirmação).
UX-DR23: Tela de escolha de ovo (cartões de papel com sinergia por classe em estrelas) e tela de incubadora (ovo → incubadora/clima → adorno → contagem de dias) com animação de nascimento em 3 tempos.
UX-DR24: Telas de PvP: lobby (liga, pontos, sequência), procura, resultado com o d10 da pontuação e banner de promoção.
UX-DR25: Voz do microtexto conforme o EXPERIENCE.md (caderno em primeira pessoa, rolagens explícitas, erros com solução, `serpent-red` só para o vilão).

### FR Coverage Map

| FR | Épico | Resumo |
|---|---|---|
| FR1–FR12 | Epic 1 | Grade, iniciativa, acerto, críticos, dano, ações, movimento, terreno, efeitos, IA, vitória/derrota |
| FR13 | Epic 1 (solo) + Epic 8 (PvP) | Troca obrigatória |
| FR14–FR15 | Epic 1 | Portal do Fim; até 4 selvagens |
| FR16–FR22 | Epic 2 | Aluno fora da grade, Intervir, reações, acerto, repertório 10/4, skills iniciais, sinergia |
| FR23 | Epic 5 | Ser auxiliado (rivalidade e Carisma) |
| FR24–FR25 | Epic 2 | Criação do aluno, atributos 1d4 |
| FR26 | Epic 3 | Ovo inicial |
| FR27 | Epic 5 | Drop de ovo, ninhos, recompensa de missão |
| FR28–FR31 | Epic 3 | Chocagem, adornos, time de 3 e estábulo, XP e evolução |
| FR32–FR40 | Epic 4 | Períodos, exploração por dia, semana e aulas, níveis do aluno, advertências, confisco, escola como local seguro, derrota na exploração |
| FR41–FR45 | Epic 5 | Encontros escondidos, 2 ecossistemas (v1.0: litoral), ninhos, mapa, região fechada |
| FR46–FR51 | Epic 6 | Amizade com atitudes, limiares, conversas por dia, missões de grau, 7 tipos e estados de missão |
| FR52–FR53 | Epic 4 | Fontes de moeda, carta dos pais |
| FR54 | Epic 5 | Loja da escola e comércio local |
| FR55 | Epic 4 | Bolsa com 4 abas |
| FR56 | Epic 5 | Equipamento |
| FR57–FR60 | Epic 7 | Provação, maestria, repetição semanal, Pergaminho |
| FR61–FR63 | Epic 8 | PvP, ligas, desconexão |
| FR64–FR65 | Epic 10 | Beats do 1º mês, confronto final (o agendador nasce no Epic 4) |
| FR66 | Epic 6 | Diálogo com variantes por ambição e raça |
| FR67 | Epic 10 | 10 documentos de lore |

## Epic List

**Ordem:** E1 → E2 → E3 → E4 → E5 → E6 → E7 → E10. O E8 depende só de E1–E3. O E9 corre em paralelo a
partir do E3.

### Epic 1: Combate fiel ao Son of History, com dados à vista
O jogador luta numa grade tática com as regras corretas do SoH e vê todas as rolagens e contas na tela. O
`combat.gd` é desmontado em módulos testados, sem regressão.
**FRs covered:** FR1–FR12, FR13 (solo), FR14, FR15 · **NFR:** NFR7 · **Base técnica:** Godot 4.7.2,
gdUnit4, `Dice` com seed, `Log`, `ContentDB`, `BalanceConfig`.

### Epic 2: O aluno luta junto
O jogador cria o aluno (nome, raça, classe, ambição) e apoia a criatura com Intervir e reações fora do
turno.
**FRs covered:** FR16–FR22, FR24, FR25 · **UX:** UX-DR7, UX-DR8, UX-DR22.

### Epic 3: Toda criatura nasce com você
O jogador escolhe o ovo inicial, choca criaturas (incubadora, clima, adornos), monta o time de 3 com
estábulo e vê as criaturas crescerem e evoluírem.
**FRs covered:** FR26, FR28–FR31 · **UX:** UX-DR23.

### Epic 4: A vida na escola
O jogador vive a semana letiva no hub da ilha (períodos, aulas sorteadas, cota, advertências, confisco,
loja, carta dos pais, save e cura só no dormitório), tudo pelo Caderno do Aluno.
**FRs covered:** FR32–FR40, FR52, FR53, FR55 · **Base técnica:** save JSON versionado, `Calendar`,
`GameEvents`, `GameMode`, agendador de beats, localização por chaves · **UX:** UX-DR4, UX-DR5, UX-DR14,
UX-DR15, UX-DR21, UX-DR25.

### Epic 5: Primeira região, o litoral de Vila Allegria
O jogador explora o litoral por período (encontros escondidos, ninhos, drop de ovo, ser auxiliado,
comércio local, equipamento).
**FRs covered:** FR23, FR27, FR41–FR45, FR54, FR56 · **Pendência:** bestiário das 16 espécies do litoral.

### Epic 6: NPCs, amizades e missões
O jogador conversa com escolhas, sobe amizades de 1 a 7 com atitudes de raça e ambição, faz missões de grau
e os 7 tipos de missão.
**FRs covered:** FR46–FR51, FR66 · **UX:** UX-DR12 · **Spike antes:** Dialogue Manager 4 na 4.7.2.

### Epic 7: A Provação do Xamã Tobias
O jogador enfrenta o tubarão alfa sem itens, busca a maestria (com nova tentativa semanal), ganha pontos de
Provação e o Pergaminho de Conhecimento.
**FRs covered:** FR57–FR60.

### Epic 8: PvP rankeado no Steam
O jogador enfrenta outros jogadores pelo Steam com o próprio time, sobe de liga de Ferro a Infinito e perde
20 pontos se desconectar.
**FRs covered:** FR13 (PvP), FR61–FR63 · **UX:** UX-DR24 · **Spike antes:** GodotSteam na 4.7.2.

### Epic 9: Identidade, áudio, controles e acessibilidade
O jogo ganha a cara e o som finais (pixel art 16×16, tiles 32×16, tema do DESIGN.md, trilha por
período), remapeamento e opções de acessibilidade.
**FRs covered:** — (NFR10–NFR12) · **UX:** UX-DR1, UX-DR2, UX-DR3, UX-DR6, UX-DR9–UX-DR11, UX-DR13,
UX-DR16–UX-DR20 · **Spike no início:** Lit no renderer Compatibility.

### Epic 10: O primeiro mês e o lançamento da v1.0
O jogador vive a história do 1º mês, do embarque ao confronto com os herdeiros (12 beats, cutscenes,
10 documentos, traduções EN/IT); a v1.0 sai com 60 FPS, carregamento de até 20 s e export pelo Steam.
**FRs covered:** FR64, FR65, FR67 · **NFR:** NFR1–NFR4, NFR6, NFR8.

---

## Epic 1: Combate fiel ao Son of History, com dados à vista

O jogador luta numa grade tática com as regras corretas do SoH e vê todas as rolagens e contas na tela. O
`combat.gd` é desmontado em módulos testados, sem regressão.

### Story 1.1: Projeto na 4.7.2 com testes e ferramentas base

As a desenvolvedor,
I want o projeto na Godot 4.7.2 com gdUnit4, `Log` e `BalanceConfig`,
So that as próximas histórias tenham testes e números centralizados.

**Acceptance Criteria:**

**Given** o projeto atual na 4.7
**When** ele é aberto na 4.7.2
**Then** reimporta sem erros e o combate de debug roda como antes
**And** o `config/features` indica 4.7

**Given** o gdUnit4 6.x instalado em `addons/`
**When** a CLI de testes roda
**Then** um teste de exemplo em `tests/` passa
**And** o addon fica fora do export

**Given** o autoload `Log`
**When** um sistema chama `Log.info("combat", …)`
**Then** a linha sai no console e em `user://logs/latest.log` no formato `[HH:MM:SS.mmm][NÍVEL][categoria] msg`, com rotação de 5 arquivos

**Given** `data/balance/balance.tres` (`BalanceConfig`)
**When** o jogo inicia
**Then** os números de regra já existentes passam a ser lidos dele, sem mudar o comportamento

### Story 1.2: Dados com seed e regras de acerto testáveis

As a jogador,
I want acerto, esquiva, defesa, iniciativa e críticos seguindo o SoH,
So that eu possa confiar no dado.

**Acceptance Criteria:**

**Given** o `Dice` com RNG por combate
**When** o mesmo seed é usado duas vezes
**Then** as rolagens são idênticas
**And** nenhum código fora do `Dice` chama `randi()`/`randf()`

**Given** o `CombatRules` puro
**When** um acerto é calculado
**Then** vale d20 + atributo + altura (±5) + buff contra a CE (padrão 10); cada tentativa de esquiva consome 1 esquiva; sem esquivas o golpe acerta; um alvo defendendo faz teste oposto contra 1d20 + Resistência (FR3)

**Given** um 20 natural
**When** o golpe resolve
**Then** o dano é ×2 e o custo não é gasto
**And** com um 1 natural o alvo ganha um contra-ataque e o custo é gasto (FR4)

**Given** o início do combate
**When** a ordem é montada
**Then** a iniciativa é 1d20 + Sentidos em ordem decrescente e as esquivas (padrão 1) se renovam a cada rodada (FR2)
**And** testes gdUnit4 com seed fixo cobrem cada caso

### Story 1.3: Dano completo, com Fraqueza ×2 e matriz de tipos

As a jogador,
I want tipos e defesas pesando como no SoH,
So that a escolha de criatura e de ataque importe.

**Acceptance Criteria:**

**Given** um ataque que acertou
**When** o dano é resolvido
**Then** a ordem é: tipo arcano (mesmo tipo ×1,25; Resiste ×0,5; Fraqueza ×2; Anula 0) → Defesas (×0,5 por Defesa da categoria; Defesa Específica anula) → matriz 11×11 (×1,5 / ×0,5 / 0 se imune) → crítico → altura (adjacente e mais alto ×2) (FR5)
**And** o dano final é no mínimo 1, exceto anulado ou imune

**Given** dano básico ou de Técnica
**When** calculado
**Then** básico = atributo (mínimo 1) e Técnica = 1d(dado) + max(atributo, 0), com bônus de equipamento somados ao atributo (FR6)
**And** continuam valendo o reflexo 2× no Resiste, o Reforço +N%, a Fraqueza de categoria ×1,5 e a fúria do Rei do Fim

**Given** a suíte de testes
**When** ela roda
**Then** há um teste por modificador e testes de combinação (Fraqueza + crítico + altura; alvo imune)

### Story 1.4: Estado e controlador de combate por comandos

As a jogador,
I want o combate rodando pelo novo controlador sem perder nada do que já funciona,
So that ele fique estável e pronto para o aluno e para a rede.

**Acceptance Criteria:**

**Given** `CombatState`, `CombatController` e `CombatEvents`
**When** o jogador ou a IA agem
**Then** toda ação é um comando `Dictionary` passado por `CombatController.submit()`
**And** a view não aplica regra

**Given** a fase do controlador
**When** o turno avança
**Then** segue a máquina de estados `TURN_START → AWAITING_COMMAND → RESOLVING → TURN_END`, com transições inválidas barradas por `assert`

**Given** o combate de debug e um encontro no overworld
**When** jogados no modo solo com o ataque básico
**Then** o resultado é igual ao do protótipo
**And** `CombatEvents` emite `attack_missed`, `technique_used`, `hit_landed`, `unit_fell` e `turn_started`

### Story 1.5: Ações, movimento e câmera no controlador

As a jogador,
I want todas as ações, o movimento e a câmera funcionando pelo controlador,
So that eu jogue o combate completo como antes.

**Acceptance Criteria:**

**Given** o turno de uma criatura
**When** o jogador escolhe uma ação
**Then** funcionam: ataque básico, Técnica/Magia (com custo), Área (com pré-visualização) e habilidade especial (encerram o turno); Defender (até o próximo turno); Bolsa (item ou troca, 1 de 3 ações bônus, não encerra o turno) (FR7)

**Given** o movimento
**When** a criatura se move
**Then** usa distância de Chebyshev (padrão 3), não encerra o turno e pode ser desfeito (FR8)

**Given** a câmera do combate
**When** o jogador usa a roda do mouse ou arrasta/setas/WASD
**Then** o zoom vai de 0,6× a 3× e o pan anda a 480 px/s, como no protótipo

### Story 1.6: Rolagens visíveis com a conta

As a jogador,
I want ver cada rolagem com a conta,
So that eu sinta a mesa de RPG.

**Acceptance Criteria:**

**Given** uma rolagem relevante (acerto, teste oposto, iniciativa, fuga)
**When** ela acontece
**Then** um popup mostra o d20 e a conta completa ("d20 (14) + Combate 3 = 17 vs CE 15: acerto!") (NFR7)
**And** 20 e 1 naturais aparecem diferenciados

**Given** o log de rolagens
**When** o jogador o abre
**Then** ele lista as últimas 20 rolagens com as contas
**And** os textos ficam centralizados em chaves prontas para tradução (a localização completa é da Story 4.11; o visual final é do Epic 9)

### Story 1.7: Arena procedural e terreno no novo módulo

As a jogador,
I want arenas variadas com altura, árvores, buracos e escuridão,
So that o posicionamento importe.

**Acceptance Criteria:**

**Given** um combate solo
**When** a arena é gerada
**Then** ela tem 7–20 × 5–20 células, cantos cortados de 0–4 e ~14% de buracos com conectividade garantida (FR1)

**Given** o terreno gerado
**When** as unidades interagem com ele
**Then** pedra dá altura +1 e é pisável; árvore bloqueia, tem 1–5 HP, só o ataque básico a atinge (acerto garantido) e ao cair causa 1d6 e empurra; buracos são intransponíveis; a escuridão limita a visão a 4 células pela tocha (FR9)

**Given** 100 arenas geradas com seeds diferentes
**When** o teste roda
**Then** todas têm conectividade entre as áreas jogáveis

### Story 1.8: Os 64 efeitos do SoH no estado de combate

As a jogador,
I want status funcionando e sumindo no fim da luta,
So that nada vaze para a criatura salva.

**Acceptance Criteria:**

**Given** o `EffectCatalog` com 64 efeitos
**When** um efeito é aplicado
**Then** ele escala por nível e CD (FR10)
**And** vive só em `CombatUnit`/`CombatState`

**Given** um combate que termina com efeitos ativos
**When** o combate fecha
**Then** nenhum campo do `CreatureData` fica alterado

**Given** efeitos negativos e guardas
**When** aplicados
**Then** há no máximo 1 negativo por alvo (o novo substitui) e as guardas empilham
**And** o `EffectData` antigo continua funcionando

### Story 1.9: IA que usa Técnicas, Magias e terreno

As a jogador,
I want inimigos que joguem de verdade,
So that o combate desafie.

**Acceptance Criteria:**

**Given** um inimigo com Técnicas/Magias e recurso
**When** é o turno dele
**Then** ele as usa quando o dano esperado (média do dado + atributo, com os modificadores de tipo) é maior que o do ataque básico, o alvo está no alcance e há recurso (FR11)

**Given** um aliado que provocou o inimigo
**When** a IA escolhe o alvo
**Then** prioriza quem provocou; senão, o inimigo visível mais próximo
**And** busca terreno mais alto quando alcançável

**Given** a decisão da IA
**When** executada
**Then** ela produz comandos pelo mesmo `submit()`

### Story 1.10: Fim de luta, troca obrigatória, fuga e Portal do Fim

As a jogador,
I want regras claras de vitória, derrota, troca e fuga,
So that eu nunca perca por bug.

**Acceptance Criteria:**

**Given** todos os inimigos derrotados ou em fuga
**When** o estado é checado
**Then** é vitória; com todas as criaturas do jogador caídas, é derrota (FR12)

**Given** a criatura em campo caída e reserva viva
**When** ela cai
**Then** o jogador escolhe a substituta, grátis, na mesma célula e no mesmo lugar da iniciativa (FR13, solo)

**Given** a ação Fugir
**When** rolada
**Then** tem sucesso com 1d20 > 10 ou 20 natural; com 1 natural o inimigo ganha um ataque garantido (FR7)

**Given** uma criatura que sai pelo Portal do Fim
**When** a luta continua
**Then** ela fica fora até o fim e não volta por troca (FR14)

### Story 1.11: Encontros selvagens pelo ContentDB

As a jogador,
I want encontros com até 4 inimigos, ninhadas e grupos mistos,
So that as lutas variem.

**Acceptance Criteria:**

**Given** o autoload `ContentDB` com espécies por id
**When** um encontro é gerado
**Then** usa o `CreatureFactory` (cópia + nível), nunca `load()` espalhado

**Given** um encontro
**When** os inimigos são sorteados
**Then** são no máximo 4; a ninhada (30%, 1d6 cópias) é limitada a 4; grupos podem misturar espécies (FR15)

**Given** o validador do `ContentDB`
**When** roda no editor
**Then** acusa ids inválidos ou duplicados
**And** as listas paralelas de `main.gd` deixam de existir

---

## Epic 2: O aluno luta junto

O jogador cria o aluno (nome, raça, classe, ambição) e apoia a criatura com Intervir e reações fora do
turno.

### Story 2.1: Criar o aluno

As a jogador,
I want definir nome, aparência, raça, classe e ambição do meu aluno,
So that ele seja meu desde o começo.

**Acceptance Criteria:**

**Given** "Novo Jogo"
**When** a criação abre
**Then** o fluxo é Nome e aparência → Raça (com bônus +3/−1 mostrados) → Classe (com a skill inicial) → Ambição → Confirmação, com voltar em cada passo (FR24, UX-DR22)

**Given** a confirmação
**When** o jogador confirma
**Then** um `StudentData` é criado com raça, classe, ambição e os bônus de raça aplicados
**And** a classe não pode ser trocada depois

### Story 2.2: Atributos e recursos do aluno

As a jogador,
I want rolar os atributos do aluno e ter recursos próprios,
So that a build seja minha.

**Acceptance Criteria:**

**Given** a criação e cada subida de nível
**When** os pontos são gerados
**Then** o aluno rola 1d4 e distribui livremente, com uma distribuição padrão da classe como sugestão (FR25)

**Given** o aluno
**When** o estado é criado
**Then** ele tem Vida, Vigor e Energia da classe separados das criaturas, guardados no save (FR16)

### Story 2.3: O aluno fora da grade

As a jogador,
I want ver o aluno no combate sem que ele seja alvo,
So that ele aja como suporte.

**Acceptance Criteria:**

**Given** um combate
**When** ele começa
**Then** o aluno não ocupa célula, nunca é alvo e nunca cai (FR16)
**And** o painel do aluno mostra retrato, Vida, Vigor, Energia, a gema de ação e o botão Intervir com o rótulo do botão (glifos por dispositivo vêm na Story 9.8) (UX-DR7)

**Given** o início de cada rodada
**When** a rodada começa
**Then** a gema de ação acende

### Story 2.4: Intervir a qualquer momento

As a jogador,
I want usar a ação do aluno quando eu quiser, até no turno inimigo,
So that a dupla lute junto.

**Acceptance Criteria:**

**Given** a ação da rodada disponível
**When** o jogador aperta Intervir (Y/R)
**Then** abre o menu das 4 skills ativas e itens, e a ação escolhida é enfileirada e executada no próximo ponto de interrupção (antes/depois de cada comando) (FR17)

**Given** uma ação ofensiva do aluno
**When** resolvida
**Then** o acerto é d20 + atributo do aluno contra a CE do alvo (FR19)

**Given** o uso de item pelo aluno
**When** executado
**Then** gasta a ação da rodada **e** 1 das 3 ações bônus da bolsa
**And** a gema apaga e o Intervir desabilita até a próxima rodada

### Story 2.5: Janela de reação e as 4 skills iniciais

As a jogador,
I want reagir a eventos do combate com as skills da minha classe,
So that eu sinta o pilar 3 do jogo.

**Acceptance Criteria:**

**Given** uma skill com `trigger` e a ação disponível
**When** o evento gatilho acontece
**Then** o `ReactionSystem` abre a janela: o combate pausa, a grade continua visível, o resto da HUD escurece 30% e o prompt mostra skill, custo e efeito (FR18, UX-DR8)
**And** no solo a janela espera sem limite

**Given** vários gatilhos no mesmo evento
**When** a janela abre
**Then** as opções aparecem lado a lado e o jogador escolhe uma ou recusa

**Given** as 4 skills iniciais
**When** usadas
**Then** funcionam como no GDD: Cura Rápida (10% da Vida máx., 10 Mana), Ataque Rápido (reação a erro inimigo, 1d6 + Combate, 10 Vigor), Defesa Rápida (reação a Técnica/Magia, teste oposto, anula o dano, 10 Vigor), Atrapalhar (reação a 2 acertos seguidos, −1d4 no próximo acerto, 10 Mana) (FR21)
**And** há testes de cada gatilho

### Story 2.6: Repertório de 10 skills e 4 ativas

As a jogador,
I want escolher quais 4 skills levo para a luta,
So that eu monte a minha estratégia.

**Acceptance Criteria:**

**Given** o aluno com até 10 skills conhecidas
**When** o jogador abre o repertório fora de combate
**Then** pode escolher 4 ativas (FR20)

**Given** um combate em andamento
**When** o jogador tenta trocar as ativas
**Then** não é permitido
**And** a regra "troca só na escola" é aplicada pelo Epic 4, quando o hub existir

### Story 2.7: Sinergia espécie × classe

As a jogador,
I want que minha criatura renda mais com a minha classe,
So that a combinação importe.

**Acceptance Criteria:**

**Given** a tabela de sinergia no `BalanceConfig` (0 a +3)
**When** a criatura ataca
**Then** recebe o bônus de acerto da sua espécie para a classe do aluno (FR22)
**And** o bônus aparece na conta da rolagem

---

## Epic 3: Toda criatura nasce com você

O jogador escolhe o ovo inicial, choca criaturas, monta o time de 3 com estábulo e vê as criaturas
crescerem e evoluírem.

### Story 3.1: Escolher o ovo inicial

As a jogador,
I want escolher 1 de 4 ovos e dar nome à criatura,
So that o laço comece desde o ovo.

**Acceptance Criteria:**

**Given** o fim da criação do aluno
**When** a escolha de ovo abre
**Then** os 4 ovos (Dragão do Fim, Lobo Negro do Mar, Serpente Basilisco de Duas Cabeças, Tartaruga de Cristal) aparecem como cartões com a sinergia por classe em estrelas (FR26, UX-DR23)

**Given** os 3 ovos novos
**When** o conteúdo é criado
**Then** Lobo Negro do Mar, Serpente Basilisco e Tartaruga de Cristal existem como espécies no `ContentDB` (`CreatureData` em `data/species/<id>.tres`, que é o "SpeciesData" da arquitetura) com linha de evolução
**And** o ovo inicial substitui a Fagulha como criatura de partida e choca em 5 dias (a contagem de dias vem do `Hatchery` da Story 3.2)
**And** as 3 linhas novas da tabela de sinergia (GDD M2) entram no `BalanceConfig.species_class_synergy` com os ids das espécies (Story 2.7)

### Story 3.2: Chocagem por dias, clima e incubadora

As a jogador,
I want chocar ovos na incubadora certa,
So that eu ganhe criaturas novas.

**Acceptance Criteria:**

**Given** o autoload `GameEvents` com o sinal `day_advanced`, criado nesta story junto com um contador de dia mínimo (só o número do dia, no save)
**When** um dia passa (ou o comando de debug `day next` é usado)
**Then** o `Hatchery` avança a contagem de cada ovo incubado
**And** o calendário completo (períodos, semanas) é da Story 4.2, que passa a emitir o mesmo `day_advanced` sem mudar o `Hatchery` (retro do Epic 2)

> Pergunta aberta para a criação da 3.2: ainda não existe sistema de clima. Decidir se o clima
> mínimo é um valor fixo/de debug ou se, até existir clima, só a incubadora choca.

**Given** um ovo de espécie com 1–10 dias de chocagem
**When** colocado
**Then** exige o clima certo ou a incubadora do seu tipo (11 tipos), obtida por aluguel (o acesso por amizade vem no Epic 6) (FR28)

**Given** a contagem chegando a zero
**When** o ovo choca
**Then** a casca racha em 3 tempos, aparece o banner "OVO CHOCOU!" e o jogador dá o nome (UX-DR23)

### Story 3.3: Adornos de ovo

As a jogador,
I want usar adornos opcionais,
So that eu molde a criatura.

**Acceptance Criteria:**

**Given** um adorno do tipo da criatura
**When** aplicado ao ovo
**Then** pode melhorar atributos iniciais, trocar a skill ou ajudar a chocar, conforme o adorno (FR29)
**And** o ovo choca sem adorno se o clima ou a incubadora estiverem certos

### Story 3.4: Time de 3 e estábulo

As a jogador,
I want levar 3 criaturas e guardar as outras,
So that eu monte o meu time.

**Acceptance Criteria:**

**Given** mais de 3 criaturas
**When** o jogador abre o estábulo
**Then** escolhe as 3 do time; as demais ficam guardadas (FR30)

**Given** um combate
**When** começa
**Then** 1 criatura fica em campo e as outras 2 são a reserva

### Story 3.5: XP, níveis e evolução

As a jogador,
I want que minhas criaturas cresçam lutando,
So that eu veja o progresso.

**Acceptance Criteria:**

**Given** uma vitória
**When** o XP é distribuído
**Then** cada inimigo derrotado dá 10% de (nível × 100), dividido entre as que lutaram, inclusive as caídas (FR31)
**And** uma caída que sobe de nível volta com 1 de Vida

**Given** a curva 50·N·(N−1) no `BalanceConfig`
**When** a criatura sobe de nível
**Then** ganha +2 Vida e +1 Vigor, 1 ponto de atributo nos níveis 5/10/15/20/25/30 e evolui automaticamente no nível da linha (ex.: Dragão do Fim nos níveis 9 e 16)
**And** há testes da curva e da evolução

---

## Epic 4: A vida na escola

O jogador vive a semana letiva no hub da ilha, tudo pelo Caderno do Aluno.

### Story 4.1: Save em JSON versionado

As a jogador,
I want um save que nunca corrompa,
So that eu não perca o meu mês.

**Acceptance Criteria:**

**Given** o `SaveService`
**When** o jogo salva
**Then** grava `user://saves/slot_N.json` com `save_version`, `saved_at` e o `PlayerData` via `to_dict`, com conteúdo só por id
**And** mantém um `.bak` do save anterior
**And** são 3 slots locais, sem proteção contra trapaça na v1.0 (NFR9)

**Given** um save de versão antiga
**When** carregado
**Then** as migrações `migrate_vN_to_vN+1` rodam em ordem

**Given** um JSON inválido
**When** o slot é listado
**Then** aparece como "Página rasgada" e oferece o backup (UX-DR21)
**And** há testes de ida e volta (`to_dict`/`from_dict`) e de migração

### Story 4.2: Calendário com dias, períodos e semanas

As a jogador,
I want que o tempo passe por manhã, tarde e noite,
So that a rotina tenha ritmo.

**Acceptance Criteria:**

**Given** o autoload `Calendar` com o estado em `CalendarState`
**When** uma atividade termina
**Then** o período avança (manhã → tarde → noite → próximo dia) e `GameEvents.period_changed` é emitido (FR32)

**Given** o overworld
**When** ele está visível
**Then** a faixa do calendário mostra data, dia da semana, ícone do período e moedas, com o campo da cota semanal reservado (preenchido pela história das aulas) (UX-DR5)

**Given** uma nova semana
**When** ela começa
**Then** aparece o banner "NOVA SEMANA" (UX-DR14)

### Story 4.3: Hub da escola, saída e volta

As a jogador,
I want andar pela ilha e sair para a região,
So that a escola seja o meu lar.

**Acceptance Criteria:**

**Given** o hub da escola
**When** o jogador anda nele
**Then** acessa salas, incubadoras, estábulo, loja, cantina, dormitório, observatório, biblioteca, pátio, arenas e direção

**Given** a saída para a região
**When** usada
**Then** consome 1 período; só é possível 1 exploração por dia; em dia sem aula a volta consome o período seguinte (FR33)

**Given** o dormitório
**When** o jogador interage
**Then** é o único lugar que cura tudo e salva (FR39)
**And** a troca das skills ativas passa a exigir estar na escola

**Given** uma derrota na exploração
**When** ela acontece
**Then** o aluno volta à escola e perde o resto do dia (FR40)
**And** a transição é diegética, sem spinner (UX-DR15)

### Story 4.4: Agendador de beats da história

As a jogador,
I want que a história aconteça em dias certos,
So that a semana tenha eventos marcantes.

**Acceptance Criteria:**

**Given** o autoload `StoryDirector` e `StoryBeatData` (dia, período, cena, condições)
**When** `period_changed` corresponde a um beat não disparado
**Then** a cena toca se o aluno está na escola, ou fica pendente com o ícone de carta na faixa do calendário se ele está explorando, tocando na volta (UX-DR21)

**Given** um beat com `retry_next_day`
**When** a condição de vitória falha
**Then** o beat é reagendado para o dia seguinte

**Given** os beats disparados
**When** o jogo salva
**Then** `fired_beats` vai no save

### Story 4.5: Aulas sorteadas e progressão do aluno

As a jogador,
I want ter aulas que me ensinem e me façam subir de nível,
So that a escola faça o aluno.

**Acceptance Criteria:**

**Given** o início de uma semana
**When** o `ScheduleGenerator` roda
**Then** sorteia 4 aulas em 7 dias, evitando períodos bloqueados por beats (FR34)

**Given** a especificação de cada atividade de aula (quiz, minigame, luta de treino), definida no design de conteúdo antes desta história
**When** o jogador comparece a uma aula
**Then** joga uma atividade curta (quiz, minigame ou luta de treino); aulas de XP dão XP; aulas de skill ensinam a skill só se ele acertar tudo; as disciplinas vêm das 20 Áreas do Conhecimento (FR35)

**Given** o XP do aluno
**When** ele sobe
**Then** o nível vai de 1 a 15 e cada nível dispara a rolagem de atributos da Story 2.2 (FR36)

**Given** um evento aleatório na semana
**When** ele coincide com uma aula
**Then** o jogador escolhe entre o evento e a aula

### Story 4.6: Advertências, cota e confisco

As a jogador,
I want consequências por faltar,
So that a rotina pese.

**Acceptance Criteria:**

**Given** uma aula perdida
**When** o período passa
**Then** soma 1 advertência; a cota de atividades não-aula não cumprida soma 2; a contagem zera no ano letivo (FR37)
**And** um aviso aparece antes de faltar, e o contador muda de cor em 5 e em 8 (UX-DR21)

**Given** 10 advertências
**When** a décima chega
**Then** todas as criaturas são recolhidas, o aluno fica 10 dias em aula obrigatória sem explorar, recupera 1 criatura à escolha e as demais ficam confiscadas, resgatáveis por 10 pontos de Provação cada (FR38)

### Story 4.7: A moldura do Caderno do Aluno

As a jogador,
I want um caderno que seja o meu menu,
So that tudo fique a um botão.

**Acceptance Criteria:**

**Given** o overworld
**When** o jogador aperta Start/Tab
**Then** o Caderno abre com as 8 abas (Calendário, Bolsa, Criaturas, Bestiário, Amizades, Missões, Biblioteca, Opções), ciclando com LB/RB ou Q/E e lembrando o cursor (UX-DR4)
**And** o mundo escurece 60% e nenhum modal empilha

**Given** abas cujo conteúdo vem de outras histórias
**When** abertas antes delas
**Then** mostram um estado vazio coerente ("Nenhuma anotação ainda")

### Story 4.8: Calendário e mochila no Caderno

As a jogador,
I want ver a minha semana e a minha mochila no caderno,
So that eu planeje os dias.

**Acceptance Criteria:**

**Given** a aba Calendário
**When** aberta
**Then** mostra a semana atual com as aulas sorteadas (✓ assistida, ✗ faltada), a cota, as advertências e os beats já revelados, como no mockup `key-notebook.html`

**Given** a aba Bolsa
**When** aberta
**Then** é a mochila de couro com 4 bolsos (Criaturas, Cura, Gerais, Chave) (FR55)
**And** usar um item fora do combate funciona a partir da bolsa

### Story 4.9: Moedas, mesada e loja da escola

As a jogador,
I want ganhar e gastar moedas,
So that eu me prepare para explorar.

**Acceptance Criteria:**

**Given** o autoload `Economy`
**When** o mês vira
**Then** a mesada da escola é creditada (FR52)
**And** derrotar criaturas não dá moedas

**Given** a loja do Teo
**When** o jogador compra
**Then** encontra comida (Vida), líquidos (Vigor), poções (Energia, Vigor, Vida), mapas da cidade e itens básicos, com preços no `BalanceConfig`

### Story 4.10: A carta dos pais

As a jogador,
I want receber cartas dos meus pais,
So that eu sinta de onde vim.

**Acceptance Criteria:**

**Given** o embarque
**When** a cena acaba
**Then** os pais entregam um bilhete e 3 Pães caseiros (FR53)

**Given** o fim de cada mês
**When** o dia vira
**Then** chega a carta com 25% da mesada e a mensagem de saudade

**Given** uma carta de mês par
**When** lida
**Then** o jogador escolhe 1 item grátis (Pão caseiro, Torta da mamãe, Chá de ervas da vó, Adorno entalhado, Ninho de palha trançada), entregue na carta seguinte
**And** a carta vai para a Biblioteca do Caderno

### Story 4.11: Textos por chave e voz do caderno

As a jogador,
I want textos claros e com acento,
So that o jogo fale comigo do jeito certo.

**Acceptance Criteria:**

**Given** a UI nova
**When** exibe texto
**Then** usa `tr("CHAVE")` com chaves `DOMINIO.CHAVE` em `data/localization/ui.csv` (pt_BR preenchido; en e it com colunas prontas) (NFR6)
**And** nenhuma string literal aparece em UI nova

**Given** o microtexto
**When** escrito
**Then** segue a voz do EXPERIENCE.md: caderno em primeira pessoa, rolagens explícitas, erros com solução, `serpent-red` só para o vilão (UX-DR25)

---

## Epic 5: Primeira região, o litoral de Vila Allegria

O jogador explora o litoral por período, com encontros escondidos, ninhos, drop de ovo, ser auxiliado,
comércio local e equipamento.

### Story 5.1: O mapa do litoral e a Vila Allegria

As a jogador,
I want explorar o litoral e a vila,
So that eu tenha para onde ir depois das aulas.

**Acceptance Criteria:**

**Given** a saída da escola
**When** o aluno chega à Região 1
**Then** anda num mapa isométrico em `TileMapLayer` com a Vila Allegria (xamã, NPCs, comércio) e os arredores de praia (FR42)
**And** a planície de Pazienza aparece bloqueada pela ponte interditada

**Given** o mapa da cidade comprado na loja
**When** o jogador o usa
**Then** a área é revelada, sem bloquear o acesso a ela (FR44)

### Story 5.2: Encontros escondidos por período

As a jogador,
I want encontrar criaturas diferentes de manhã, de tarde e de noite,
So that explorar em cada período valha a pena.

**Acceptance Criteria:**

**Given** o `EcosystemData` do litoral com 16 espécies (4 manhã, 4 tarde, 4 noite, 4 qualquer)
**When** o aluno anda no mato
**Then** os encontros são aleatórios e escondidos, sorteados pelo período atual (FR41, FR42)
**And** os monstros visíveis do protótipo deixam de existir

**Given** a taxa de encontro
**When** configurada
**Then** fica no `BalanceConfig` [taxa a definir no balanceamento]

**Given** o bestiário ainda pendente
**When** as 16 espécies não estiverem desenhadas
**Then** a história usa espécies provisórias com ids estáveis

### Story 5.3: Ninhos e drop de ovo

As a jogador,
I want achar ovos na natureza,
So that meu time cresça.

**Acceptance Criteria:**

**Given** ninhos espalhados pelo mapa
**When** o aluno interage com um
**Then** pega o ovo, que é registrado na incubadora da escola (FR43, FR27)

**Given** uma fêmea selvagem derrotada (sexo só no sprite)
**When** o combate acaba
**Then** ela solta um ovo com a chance da espécie (10–25%), mostrada numa rolagem visível (FR27)

### Story 5.4: Ser auxiliado

As a jogador,
I want que uma criatura selvagem às vezes lute do meu lado,
So that o ecossistema pareça vivo.

**Acceptance Criteria:**

**Given** um encontro com 2+ inimigos de espécies rivais (`SpeciesData.rivals`)
**When** a rivalidade é detectada
**Then** uma delas troca de lado (comando `side_switch`), ajuda até o fim e foge depois, sem ser domada (FR23)

**Given** a skill de Carisma do aluno
**When** usada contra uma selvagem
**Then** um teste de Carisma contra a CD decide se ela passa a ajudar [tabela de rivalidades e CD a definir no balanceamento]

### Story 5.5: Comércio local

As a jogador,
I want comprar o que só existe na região,
So that cada lugar tenha algo próprio.

**Acceptance Criteria:**

**Given** o comércio da Vila Allegria
**When** o jogador compra
**Then** encontra armas, armaduras, itens e ovos da região, com preços próprios (FR54)

### Story 5.6: Equipamento do aluno e da criatura

As a jogador,
I want equipar o aluno e as criaturas,
So that eu fique mais forte.

**Acceptance Criteria:**

**Given** os slots de equipamento
**When** o jogador equipa
**Then** o aluno tem 1 armadura, 1 arma principal, 1 secundária e 2 acessórios, e a criatura tem 1 armadura, 1 arma principal e 1 acessório (FR56)
**And** os bônus de atributo entram no `CombatRules`

### Story 5.7: A região que fecha

As a jogador,
I want saber que a região vai fechar,
So that eu aproveite o tempo.

**Acceptance Criteria:**

**Given** uma região perto da data de fechamento
**When** faltam 7, 3 e 1 dias
**Then** o Calendário avisa e marca as missões que vão expirar (UX-DR21)

**Given** `GameEvents.region_closed`
**When** a região fecha
**Then** ela não pode mais ser visitada e seus ninhos e encontros deixam de existir (FR45)
**And** o sinal fica disponível para outros sistemas (as missões o usam no Epic 6)

---

## Epic 6: NPCs, amizades e missões

O jogador conversa com escolhas, sobe amizades de 1 a 7 e cumpre missões.

### Story 6.1: Diálogos com escolhas e variantes

As a jogador,
I want conversar com os NPCs e escolher respostas,
So that eu os conheça.

**Acceptance Criteria:**

**Given** o spike do Dialogue Manager 4 na 4.7.2
**When** ele passa
**Then** o addon é instalado; se falhar, a decisão D4 é revista antes de seguir

**Given** um arquivo `.dialogue` de um NPC
**When** a conversa abre
**Then** a caixa de papel mostra retrato, plaqueta de nome e até 3 respostas, sem mostrar pontos (UX-DR12)
**And** depois da escolha um ícone discreto sobe ou desce no rosto do NPC

**Given** marcadores de ambição e raça
**When** a fala tem variante
**Then** a variante certa aparece; os acontecimentos não mudam (FR66)
**And** as falas são exportáveis para tradução

### Story 6.2: Pontos de amizade com atitudes

As a jogador,
I want que a minha raça e a minha ambição pesem nas amizades,
So that cada NPC reaja a quem eu sou.

**Acceptance Criteria:**

**Given** o `FriendshipRules.points_for(tier, aversions, affinities)`
**When** uma resposta é escolhida
**Then** os pontos seguem a tabela do GDD (base −1/0/+1; 1 aversão −2/−1/+1; 1 afinidade −1/+1/+2; 2 aversões −4/−2/+1; 2 afinidades −1/+2/+4; aversão + afinidade se anulam) (FR46)
**And** há testes de cada linha

**Given** a regra de conversas por dia
**When** o jogador conversa
**Then** só 1 conversa por NPC por dia vale pontos; no toque de recolher até 3 NPCs, nos outros períodos 1 (FR48)

### Story 6.3: Níveis e missões de grau

As a jogador,
I want subir de nível com cada NPC,
So that eu ganhe o que ele oferece.

**Acceptance Criteria:**

**Given** os limiares 4/6/8/10/12/14
**When** o saldo do nível chega ao limiar
**Then** os pontos travam e o NPC libera a missão de grau (presente, pegar algo, lutar ou passar tempo juntos) (FR47, FR49)

**Given** a missão de grau concluída
**When** o nível sobe
**Then** o saldo zera e o NPC libera itens, habilidades ou serviços do novo nível (ex.: a Madre Tessália passa a fornecer incubadoras)
**And** pontos negativos nunca derrubam um nível; a aversão de raça some no nível 5

**Given** a aba Amizades do Caderno
**When** aberta
**Then** mostra os rostos, o nível, o progresso até o limiar e a missão de grau pendente

### Story 6.4: Missões de NPC

As a jogador,
I want missões que pagam e às vezes falham,
So that eu tenha objetivos na região.

**Acceptance Criteria:**

**Given** o autoload `Quests`
**When** uma missão é oferecida
**Then** é de um dos 7 tipos (derrotar, entregar item, achar ninho, escoltar, questionário, encontrar um lugar, falar com pessoas) e a recompensa é maior que a mesada ou vem em itens (FR50)

**Given** a máquina de estados da missão
**When** o jogador age
**Then** ela passa por disponível → ativa → concluída, falhada ou expirada (FR51)
**And** na falha o jogador indeniza o NPC e o saldo pode ficar negativo

**Given** `GameEvents.region_closed`
**When** uma região fecha
**Then** as missões ativas ou disponíveis daquela região passam a "expirada" (FR45, FR51)

**Given** a aba Missões do Caderno
**When** aberta
**Then** lista as missões por estado

### Story 6.5: NPCs principais da escola

As a jogador,
I want conhecer o diretor, a incubadora, a loja e a monitora,
So that a escola seja um lugar social.

**Acceptance Criteria:**

**Given** Diretor Montclair, Madre Tessália, Teo Malaquias e Irmã Marina
**When** o conteúdo é criado
**Then** cada um tem `NpcData` com as atitudes de raça e ambição da tabela do documento de narrativa, retrato e diálogos dos níveis 1 a 3

### Story 6.6: Professores principais e o xamã

As a jogador,
I want me aproximar dos professores que marcam a história e do xamã,
So that a crítica e o cuidado da história ganhem rosto.

**Acceptance Criteria:**

**Given** Profa. Shaula, Prof. Dabih, Prof. Sadal e o Xamã Tobias
**When** o conteúdo é criado
**Then** cada um tem `NpcData` com atitudes, retrato e diálogos dos níveis 1 a 3

### Story 6.7: Os colegas

As a jogador,
I want ter amigos e rivais entre os alunos,
So that a rivalidade e a amizade pesem.

**Acceptance Criteria:**

**Given** Agatha Belvedere, Guto "Bolacha", Ícaro Penna e Cássio Valmont
**When** o conteúdo é criado
**Then** cada um tem `NpcData` com atitudes, retrato e diálogos dos níveis 1 a 3
**And** a amizade com Cássio só abre depois do confronto final da v1.0

---

## Epic 7: A Provação do Xamã Tobias

O jogador enfrenta o tubarão alfa sem itens, busca a maestria e ganha pontos de Provação e o Pergaminho.

### Story 7.1: A arena de Provação e a criatura alfa

As a jogador,
I want desafiar o xamã e o seu tubarão alfa,
So that eu tenha o pico de desafio do mês.

**Acceptance Criteria:**

**Given** o Xamã Tobias na Vila Allegria
**When** o jogador aceita a Provação
**Then** o banner "PROVAÇÃO!" entra e o combate começa contra a criatura alfa (espécie local maior, atributos reforçados, ataques exclusivos) (FR57)
**And** a IA da alfa usa os ataques exclusivos dela

**Given** a Provação em andamento
**When** o jogador abre a bolsa
**Then** os itens aparecem riscados e não podem ser usados; as skills de classe do aluno são permitidas

### Story 7.2: Maestria e pontos de Provação

As a jogador,
I want ser recompensado por vencer com maestria,
So that eu possa desbloquear skills e resgatar criaturas.

**Acceptance Criteria:**

**Given** todas as criaturas do xamã derrotadas
**When** a Provação acaba
**Then** é maestria e rende 1d20 pontos de Provação, numa rolagem visível (FR58)

**Given** pontos de Provação
**When** gastos
**Then** 10 resgatam uma criatura confiscada e 15 desbloqueiam uma skill nas aulas

### Story 7.3: Tentativa obrigatória e repetição semanal

As a jogador,
I want poder tentar de novo,
So that eu não perca a maestria por um dado ruim.

**Acceptance Criteria:**

**Given** o `StoryBeatData` da Provação (semana 3), criado nesta história e reaproveitado pela história do mês no Epic 10
**When** chega a semana 3
**Then** a primeira tentativa é obrigatória e a história segue mesmo com derrota (FR59)

**Given** uma Provação sem maestria
**When** passa uma semana com a região aberta
**Then** o jogador pode tentar de novo, e o Calendário anota "Nova tentativa: próxima semana"

### Story 7.4: O Pergaminho de Conhecimento

As a jogador,
I want ensinar à minha criatura um ataque da alfa,
So that a vitória deixe marca.

**Acceptance Criteria:**

**Given** a alfa derrotada
**When** o drop é rolado
**Then** ela pode soltar um Pergaminho de Conhecimento (FR60)

**Given** um Pergaminho na bolsa
**When** usado numa criatura compatível
**Then** ela aprende um dos ataques exclusivos da alfa, respeitando o limite de 6 ataques

---

## Epic 8: PvP rankeado no Steam

O jogador enfrenta outros pelo Steam com o próprio time e sobe de liga.

### Story 8.1: Conexão pelo Steam

As a jogador,
I want conectar com outro jogador pelo Steam,
So that eu possa jogar PvP online.

**Acceptance Criteria:**

**Given** o spike do GodotSteam + `SteamMultiplayerPeer` na 4.7.2
**When** ele passa
**Then** o addon é instalado; se falhar, compila-se o módulo ou a D1 é revista

**Given** dois clientes com Steam aberto (AppID 480 no desenvolvimento)
**When** um cria um lobby e o outro entra
**Then** a conexão usa `SteamMultiplayerPeer`, quem criou o lobby é o host e os `@rpc` existentes funcionam
**And** o ENet LAN deixa de ser usado no fluxo de jogo

### Story 8.2: Procura de partida por liga

As a jogador,
I want encontrar oponentes da minha liga,
So that as partidas sejam justas.

**Acceptance Criteria:**

**Given** o lobby do PvP mostrando liga, pontos e sequência
**When** o jogador procura partida
**Then** a busca filtra lobbies pela mesma liga e versão do jogo e afrouxa para ligas vizinhas depois de um tempo (FR61, UX-DR24)

**Given** a partida encontrada
**When** começa
**Then** cada jogador envia o time do próprio save (aluno + 3 criaturas) como `Dictionary`, e o host valida ids no `ContentDB` e os limites das regras

### Story 8.3: Arena procedural e comandos básicos em rede

As a jogador,
I want que o PvP use a mesma arena e as mesmas ações do solo,
So that minha estratégia funcione online.

**Acceptance Criteria:**

**Given** uma partida PvP
**When** o combate começa
**Then** o host gera a arena procedural com terreno e envia a seed ao cliente, que monta a mesma arena (substituindo a arena fixa de 8×6 do protótipo)

**Given** um turno
**When** o cliente age
**Then** só envia comandos; o host rola os dados e executa as regras pelas mesmas funções do solo, e o estado volta ao cliente
**And** ataque, Técnica/Magia, Área, habilidade, Defender, movimento e fuga funcionam em rede

### Story 8.4: Efeitos, guardas e bolsa em rede

As a jogador,
I want status e itens funcionando no PvP,
So that nenhuma parte do combate fique de fora online.

**Acceptance Criteria:**

**Given** efeitos e guardas ativos
**When** o host os aplica
**Then** o cliente vê os mesmos efeitos, guardas e durações

**Given** a bolsa no PvP
**When** um jogador usa item ou troca
**Then** gasta a ação bônus e o resultado aparece nos dois lados

### Story 8.5: Troca obrigatória, reações e pausa em rede

As a jogador,
I want troca obrigatória e reações do aluno no PvP,
So that a dupla aluno + criatura valha online.

**Acceptance Criteria:**

**Given** a criatura de um jogador caída com reserva viva
**When** ela cai
**Then** aquele jogador escolhe a substituta, como no solo (FR13 no PvP)

**Given** uma reação disponível
**When** a janela abre
**Then** tem anel de 15 s e, ao estourar, conta como recusa

**Given** um controle desconectado durante o PvP
**When** a conexão do controle cai
**Then** o jogo daquele jogador pausa localmente, mas o timer de reação continua no host

### Story 8.6: Ligas e pontuação

As a jogador,
I want subir de liga de Ferro a Infinito,
So that eu tenha um objetivo competitivo.

**Acceptance Criteria:**

**Given** o fim da partida
**When** o host calcula o resultado
**Then** a vitória dá 1d10 + vitórias seguidas e a derrota tira 1d20 e zera a sequência, em rolagens visíveis (FR62)

**Given** os pontos atualizados
**When** gravados
**Then** vão para o leaderboard do Steam (`ForceUpdate`) e para uma cópia no save
**And** com 100 pontos e 3 vitórias seguidas o jogador é promovido (Ferro → Prata → Ouro → Esmeralda → Diamante → Infinito), com banner

### Story 8.7: Desconexão

As a jogador,
I want regras justas quando alguém cai,
So that ninguém fuja de uma derrota.

**Acceptance Criteria:**

**Given** um jogador que desconecta no meio da partida
**When** a conexão cai
**Then** ele perde 20 pontos fixos e zera a sequência, aplicados no próprio cliente na próxima abertura do jogo ("Você saiu de uma partida: −20 pts") (FR63)

**Given** o jogador que ficou
**When** o oponente cai
**Then** vê "O oponente saiu. Esta partida não vale pontos para você." e volta ao lobby, sem ganhar pontos e mantendo a sequência

---

## Epic 9: Identidade, áudio, controles e acessibilidade

O jogo ganha a cara e o som finais, com remapeamento e acessibilidade.

### Story 9.1: Renderer e tema de UI

As a jogador,
I want uma interface com a cara do School Tamers,
So that o jogo tenha identidade.

**Acceptance Criteria:**

**Given** o spike do addon Lit no renderer Compatibility
**When** ele é medido numa GTX 660 ou equivalente
**Then** o renderer é escolhido e registrado (Compatibility se o Lit funcionar, senão Forward+)

**Given** os tokens do DESIGN.md
**When** a UI é construída
**Then** cores, fonte pixel (Latin Extended, licença comercial) nos 5 papéis, grade de 4 px e margem segura de 16 px vêm de um tema único (UX-DR1, UX-DR2)
**And** a janela escala por inteiros a partir de 640×360 com filtro *nearest*

### Story 9.2: Pipeline de pixel art

As a desenvolvedor,
I want importar tilesets e sprites de um jeito padrão,
So that toda arte nova entre sem retrabalho.

**Acceptance Criteria:**

**Given** um atlas de sprite 16×16 e um tileset isométrico 32×16
**When** importados
**Then** seguem o padrão de nomes da arquitetura, usam filtro *nearest* e aparecem no jogo sem borrar na escala inteira
**And** uma criatura de exemplo (macho e fêmea) e um aluno de exemplo substituem a arte desenhada por código

### Story 9.3: Tilesets da escola e do litoral

As a jogador,
I want a ilha e o litoral desenhados em pixel art,
So that o mundo pareça vivo.

**Acceptance Criteria:**

**Given** os tilesets 32×16 da ilha-escola e do litoral
**When** os mapas carregam
**Then** nenhum polígono desenhado por código continua visível no chão ou no cenário (NFR11)
**And** a luz da tocha (Lit) continua funcionando sobre os tiles

### Story 9.4: Criaturas e alunos em pixel art

As a jogador,
I want ver minhas criaturas e meu aluno desenhados,
So that eu me apegue a eles.

**Acceptance Criteria:**

**Given** as 4 espécies iniciais e as 16 do litoral
**When** aparecem no jogo
**Then** cada uma tem sprite 16×16 de macho e de fêmea e a linha de evolução (NFR11)

**Given** o aluno
**When** criado
**Then** existe visual para as 8 raças × 4 classes, com o equipamento visível

### Story 9.5: HUD de combate final

As a jogador,
I want uma HUD de combate clara e bonita,
So that eu leia a luta num relance.

**Acceptance Criteria:**

**Given** o combate
**When** a HUD aparece
**Then** segue as âncoras do UX-DR3 e o mockup `key-combat-hud.html`: painéis de criatura com Vida/Vigor/Energia, rótulo e número, Vida baixa em `health-low` piscando e barras animando em ~0,3 s (UX-DR6)

**Given** uma rolagem
**When** acontece
**Then** o d20 gira ~0,8 s com a conta; 20 natural com flash, parada ~80 ms e tremor; 1 natural com dado torto e tom grave; testes opostos com 2 dados lado a lado (UX-DR9)
**And** o log recolhível e a barra de iniciativa seguem o UX-DR10 e o UX-DR11

### Story 9.6: Itens como objetos

As a jogador,
I want ver os itens como coisas reais,
So that a mochila pareça minha.

**Acceptance Criteria:**

**Given** a bolsa e as lojas
**When** os itens aparecem
**Then** são desenhados como objetos (pergaminhos, poções, selas, espadas, varinhas) e a bolsa é uma mochila de couro (UX-DR13)

### Story 9.7: Áudio por período

As a jogador,
I want músicas que mudem com o dia e com a luta,
So that o clima acompanhe o momento.

**Acceptance Criteria:**

**Given** os barramentos Master, Música, SFX e UI
**When** o período ou o contexto muda
**Then** o `MusicDirector` faz crossfade entre as faixas de manhã, tarde, noite, combate, Provação e PvP (NFR12)

**Given** um diálogo
**When** um personagem fala
**Then** toca no máximo um som curto do personagem, sem dublagem (NFR10)

### Story 9.8: Controles, glifos e vibração

As a jogador,
I want jogar do meu jeito, no controle ou no teclado,
So that o jogo se adapte a mim.

**Acceptance Criteria:**

**Given** o mapa de controles do EXPERIENCE.md
**When** o jogador usa controle ou teclado
**Then** as ações funcionam como definido, e os glifos trocam conforme o dispositivo detectado (UX-DR16)
**And** no controle, o analógico direito move a câmera do combate e LT/RT fazem o zoom
**And** todo o jogo, inclusive as reações do aluno, é jogável só com o controle (NFR5)

**Given** a tela de remapeamento
**When** o jogador muda um botão
**Then** há detecção de conflito e restaurar padrão por esquema (UX-DR17)

**Given** ações destrutivas
**When** executadas
**Then** pedem segurar o botão (UX-DR18)
**And** a vibração é leve no acerto, média no crítico recebido e forte no 20 natural (UX-DR19)

**Given** um controle desconectado
**When** a conexão do controle cai
**Then** o jogo pausa com "Reconecte o controle"; no PvP, só o timer de reação continua (UX-DR21)

### Story 9.9: Acessibilidade

As a jogador,
I want opções de acessibilidade,
So that todo mundo consiga jogar.

**Acceptance Criteria:**

**Given** a aba Opções
**When** aberta
**Then** oferece modos de daltonismo (3), tamanho de texto (3 níveis), reduzir efeitos (zera tremor, flash e parada), velocidade do dado (normal, rápida, instantânea), legendas de sons importantes, segurar ou alternar e avanço do diálogo manual ou automático (UX-DR20)
**And** as preferências ficam em `user://settings.cfg`

### Story 9.10: Luz por período e lanterna

_Pedida por Nicolas em 2026-12-28. Feita antes da 9.8._

As a jogador,
I want que a luz mude com o período e que meu aluno leve uma lanterna,
So that eu sinta a passagem do dia.

**Acceptance Criteria:**

**Given** a escola e a região
**When** é manhã
**Then** o mapa fica claro e o aluno não emite luz

**Given** a tarde
**When** o jogador anda
**Then** o mapa fica dourado e um pouco mais escuro, com uma luz fraca em volta do aluno

**Given** a noite
**When** o jogador anda
**Then** o mapa fica escuro e a luz em volta do aluno é forte
**And** o aluno mostra uma lanterninha que o acompanha ao andar, apagada de manhã e acesa à tarde e à noite

### Story 9.11: Vender itens

_Pedida por Nicolas em 2026-12-28. Feita depois da 9.10._

As a jogador,
I want vender itens nas lojas,
So that eu transforme o que não uso em moedas.

**Acceptance Criteria:**

**Given** uma loja aberta
**When** o jogador escolhe Vender
**Then** vê os itens que pode vender com o preço de venda (metade do preço de compra) e confirma a venda
**And** itens-chave e itens equipados não podem ser vendidos, com o motivo na tela

---

### Story 9.12: Ritmo da luta

As a jogador,
I want escolher se a luta anda devagar, em ritmo médio ou rápido,
So that eu consiga ler os textos, os números e os resultados.

**Acceptance Criteria:**

**Given** uma luta
**When** alguém age
**Then** o resultado fica na tela o tempo de ler, conforme o ritmo (Lento, Médio ou Rápido), e a próxima ação espera
**And** o número do dano aparece sobre a criatura
**And** o jogador pode pular a espera. (Pedido de Nicolas, 2026-12-29.)

## Epic 10: O primeiro mês e o lançamento da v1.0

O jogador vive a história do primeiro mês, do embarque ao confronto, e a v1.0 sai pelo Steam.

### Story 10.1: Semana 1 — embarque, ovo e primeira aula

As a jogador,
I want viver a minha primeira semana na ilha,
So that eu me apegue à escola desde o começo.

**Acceptance Criteria:**

**Given** os beats 1 a 5 do documento de narrativa (embarque, ovo inicial, primeira provocação, primeira aula, nascimento)
**When** os dias e períodos chegam
**Then** cada beat toca na data fixa pelo `StoryDirector`, com cenas no motor (câmera roteirizada, caixas de diálogo, ilustrações no embarque e no nascimento) (FR64)
**And** toda cena pode ser pulada ou acelerada

### Story 10.2: Semana 2 — a vila, o segundo ovo e a noite com Sadal

As a jogador,
I want sair pela primeira vez e conhecer a vila,
So that a exploração e a escola se liguem.

**Acceptance Criteria:**

**Given** os beats 6 a 8 (primeira saída, o segundo ovo, a noite com o Prof. Sadal)
**When** as datas chegam
**Then** cada beat toca na data fixa (FR64)
**And** a missão de Agatha rende o segundo ovo, que vai para a incubadora

### Story 10.3: Semana 3 — a Provação na história

As a jogador,
I want que a Provação faça parte da história do mês,
So that o desafio tenha peso narrativo.

**Acceptance Criteria:**

**Given** o beat da Provação criado no Epic 7
**When** a semana 3 chega
**Then** as cenas de antes e depois da Provação (incluindo a conversa com o Xamã Tobias) tocam em volta do combate (FR64)

### Story 10.4: Semana 4 — os sumiços e as pistas

As a jogador,
I want descobrir que os ovos estão sumindo,
So that a tensão suba até o confronto.

**Acceptance Criteria:**

**Given** os beats 10 e 11 (os sumiços, as pistas)
**When** as datas chegam
**Then** a cutscene da incubadora arrombada toca, o segundo ovo do jogador some e o bilhete amassado (documento 10) aparece em `serpent-red` (FR64)

### Story 10.5: O confronto final da v1.0

As a jogador,
I want enfrentar os herdeiros e recuperar meu ovo,
So that o mês termine num clímax.

**Acceptance Criteria:**

**Given** o beat 12
**When** chega o fim da semana 4
**Then** o combate contra os herdeiros começa; vencendo, o segundo ovo do jogador é recuperado e o roubo é revelado, com o gancho do selo (FR65)

**Given** uma derrota no confronto
**When** o dia acaba
**Then** o beat é reagendado e a cena se repete no dia seguinte

**Given** a cena final
**When** termina
**Then** o jogo volta ao título

### Story 10.6: Os 10 documentos de lore

As a jogador,
I want achar documentos pelo mundo,
So that eu descubra os segredos da ilha.

**Acceptance Criteria:**

**Given** os 10 documentos do documento de narrativa
**When** o jogador os encontra
**Then** vão para a Biblioteca do Caderno (FR67)
**And** os documentos 1, 2 e 10 chegam pela história; os 3 a 9 são opcionais e só dão lore

### Story 10.7: Traduções em inglês e italiano

As a jogador,
I want jogar em inglês ou italiano,
So that mais pessoas joguem.

**Acceptance Criteria:**

**Given** os textos em PT-BR
**When** traduzidos
**Then** a UI e os diálogos têm EN e IT completos, com os nomes italianos de lugares iguais em todos os idiomas (NFR6)
**And** nenhuma tela corta texto com até 30% a mais de largura

### Story 10.8: Desempenho e carregamento

As a jogador,
I want o jogo leve e rápido,
So that ele rode bem no meu PC.

**Acceptance Criteria:**

**Given** a máquina de referência (Core 2 Quad 2,7 GHz, 4 GB, GTX 660)
**When** um combate de 20×20 com 5 unidades e luzes Lit roda
**Then** o frame fica em até 16,6 ms, medido pelo Profiler e pelo overlay F3 (NFR1, NFR3)

**Given** iniciar o jogo, carregar um save ou entrar numa região
**When** medidos
**Then** levam até 20 s (NFR2)

### Story 10.9: O mês inteiro sem quebrar

As a jogador,
I want jogar o mês inteiro sem perder nada,
So that eu confie no jogo.

**Acceptance Criteria:**

**Given** um playthrough completo do primeiro mês
**When** jogado de ponta a ponta, salvando em todos os dias
**Then** não há save corrompido nem travamento (NFR4)
**And** os problemas encontrados viram histórias de correção

### Story 10.10: Export e Steam

As a jogador,
I want comprar e instalar o jogo pelo Steam,
So that eu possa jogar.

**Acceptance Criteria:**

**Given** o export preset Windows Desktop x86_64
**When** o build é gerado
**Then** os addons de desenvolvimento (gdUnit4, GoPeak) ficam de fora (NFR8)

**Given** o build
**When** enviado pelo SteamPipe
**Then** ele instala e roda pelo Steam com o AppID do jogo
