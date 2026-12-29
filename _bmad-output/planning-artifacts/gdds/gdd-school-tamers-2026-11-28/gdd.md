---
title: School Tamers - Game Design Document
game_type: rpg (primário) + turn-based-tactics (combate)
platforms: PC (Windows) — teclado/mouse e controle
status: final
version: 1.1
created: 2026-11-28
updated: 2026-11-29
narrative: _bmad-output/planning-artifacts/narrative-design.md
---

# School Tamers - Game Design Document

**Author:** Nicolas
**Game Type:** RPG de criação de monstros, com combate tático por turnos em grade
**Target Platform(s):** PC (Windows) — teclado/mouse e controle
**Engine:** Godot 4.7

---

## Executive Summary

### Core Concept

School Tamers é um RPG de criação de monstros com combate tático por turnos em grade, regido por rolagens de d20 do sistema Son of History (SoH).

- **O aluno.** O jogador é um aluno de uma escola instalada numa ilha voadora, que atravessa as regiões de um continente durante um ano letivo. De manhã ele vai às aulas, onde aprende magias e skills, sobe de nível e monta a build da própria classe: Mago, Espadachim, Curandeiro ou Defensor.
- **A exploração.** À tarde e à noite ele explora a região em que a ilha está passando. Ali enfrenta criaturas selvagens, cumpre missões de NPCs e procura ovos.
- **As criaturas.** Selvagens nunca são domadas. Toda criatura do jogador nasce de um ovo chocado na escola.
- **O combate.** A criatura luta na grade e o aluno a apoia de fora, com uma ação por rodada que pode ser usada na hora ou guardada como reação.
- **A viagem.** A ilha não volta. Quando ela passa de uma região, aquela região se fecha para sempre.

### Fantasia e Tom

- **A fantasia:** o jogador vive o dia a dia de um aluno. Ele explora o mundo, consegue criaturas novas, conhece NPCs marcantes e aprende coisas e magias novas nas aulas.
- **A tensão central:** a rotina de estudo é cansativa e cobra presença, com aulas, cota semanal e advertências. A exploração é o lugar de liberdade.
- **O que deve marcar o jogador:** o laço com uma criatura criada desde o ovo e a ambição de se tornar o melhor domador.
- **A sensação de jogo:** um RPG de mesa jogado na tela, com rolagens à vista e a sorte e o risco sempre presentes.

### Target Audience

- **Perfil:** fãs de RPGs de monstros (Pokémon, Digimon) que buscam exploração e profundidade de sistemas, no estilo de Persona, Metaphor: ReFantazio e Shin Megami Tensei.
- **Idade:** de 12 a 18 anos.
- **Hábito de jogo:** de 3 a 4 horas por dia, cerca de 20 horas por semana.
- **Conhecimento prévio:** o jogador já conhece turnos e tipos elementais, e aceita rolagens visíveis e regras de RPG de mesa.

### Unique Selling Points (USPs)

1. **Dupla aluno + criatura.** O aluno é o suporte tático da criatura em tempo de reação, com ações fora do turno que ajudam o aliado ou atrapalham o inimigo.
2. **Exploração única por partida.** As regiões são temporárias, com horário de aulas, eventos e encontros sorteados. A rejogabilidade vem do New Game Plus.
3. **Criaturas criadas pelo jogador.** Cada criatura nasce de um ovo, é moldada por incubadora, clima e adornos, e se afina com a classe do aluno. O resultado é uma jogabilidade própria do estilo de cada jogador.

---

## Goals and Context

### Project Goals

- **v1.0:** entregar o primeiro mês do ano letivo, completo e jogável. Isso inclui:
  - escolher o ovo inicial e chocá-lo;
  - aprender magia nas aulas;
  - conhecer os NPCs principais;
  - lutar e explorar a primeira cidade com seus arredores;
  - fazer a Provação contra o xamã;
  - jogar PvP rankeado online.

  A v1.0 termina numa cena específica da história, no fim do primeiro mês: a primeira luta importante contra os alunos rivais, que revela o roubo de ovos (beat 12 do [documento de narrativa](../../narrative-design.md)).
- **Jogo completo:** o ano letivo inteiro, com a ilha-escola e 3 regiões, uma por quadrimestre.
- **Desenvolvimento:** solo (Nicolas). O designer escolheu entregar todo o escopo da v1.0 de uma vez, sem fases.

### Background and Rationale

- **O que existe hoje:** um protótipo Godot já entrega o combate tático completo:
  - grade procedural com altura e terreno (no modo solo; em rede, a arena é fixa de 8×6 e não tem terreno);
  - os 25 tipos de dano e os 64 efeitos do SoH;
  - evolução e níveis de 1 a 30;
  - save com 3 slots;
  - coop LAN mínimo.

  O protótipo se passa num campo genérico e não tem nada da escola, dos ovos ou do aluno.
- **O que este GDD faz:** registra o que já existe e define a identidade que falta, que é a escola, os ovos e o aluno como suporte.
- **De onde vêm as regras:** o sistema base é o Son of History, o RPG de mesa do autor (cofre `RPGData`). Muitas regras são reaproveitadas, adaptadas para o videogame.

---

## Core Gameplay

### Game Pillars

São cinco pilares. O pilar 3 é o coração do jogo e desempata conflitos entre os outros.

1. **A escola faz o aluno.** A semana letiva é o motor do crescimento do personagem. Cada aula ensina uma magia ou skill real que muda como o aluno luta. Os NPCs marcantes (professores, colegas) vivem neste pilar: a escola é um lugar social, não só um menu de aulas.
2. **Toda criatura nasce com você.** Criatura permanente só vem de ovo. Criaturas selvagens nunca são domadas. O jogador cria cada criatura desde a chocagem, e o vínculo nasce disso. Este pilar guia a distribuição de ovos, o drop de fêmeas e as incubadoras da escola.
3. **Aluno e criatura lutam juntos** *(coração do jogo).* A criatura é quem bate. O aluno é o suporte, com uma build trocável (mago, espadachim, curandeiro, defensor). As ações do aluno ficam fora do turno da criatura: não consomem nem pulam esse turno. O aluno também pode agir fora do próprio turno para atrapalhar a criatura inimiga. O combate é desenhado para a dupla, não para a criatura sozinha.
4. **Dados na mesa.** O combate tático usa d20 e as regras do Son of History. As rolagens aparecem na tela, o risco e a sorte ficam legíveis, e o crítico e a falha natural pesam. A sensação é de RPG de mesa.
5. **Uma viagem sem volta** *(pilar e estrutura).* A ilha-escola voadora avança pelo continente. Cada região existe por tempo limitado: quando a ilha passa, a região não volta mais. Isso dá urgência à exploração e faz as escolhas de para onde ir pesarem.

> [NOTE FOR DESIGNER] A disciplina de GDD recomenda de 2 a 4 pilares. O designer manteve 5 conscientemente (ver decision-log). O pilar 3 desempata quando dois pilares puxarem em direções opostas.

### Core Gameplay Loop

O jogo tem três ciclos encaixados. O ciclo diário/semanal é o principal.

#### Ciclo diário/semanal (principal)

1. **Escola.** O aluno vai à aula e aprende uma skill. Depois cuida do ovo na incubadora, conversa com os NPCs e compra o que precisa. *(Pilares 1 e 2)*
2. **Saída.** O aluno deixa a escola para explorar a região atual: cidades, savanas, rios. *(Pilar 5)*
3. **Exploração.** Ele luta contra criaturas selvagens e a criatura ganha XP. Também encontra ovos e itens, cumpre missões de NPCs das cidades (que pagam moedas) e faz provações. *(Pilares 2, 3 e 4)*
4. **Retorno.** Ele volta à escola, que é o único lugar onde se cura, se choca ovos e se salva o jogo. Traz ovos, moedas e uma criatura mais forte. As skills novas pedem um teste na saída seguinte. → volta ao passo 1.

**Por que repetir:** cada região tem um comércio local próprio (preços, itens, armaduras, armas) e ovos de criaturas exclusivos. As **Provações** concluídas com maestria somam pontos que desbloqueiam skills novas nas aulas. Explorar alimenta a escola, e a escola alimenta a exploração.

#### Calendário

| Período | Atividades possíveis |
|---|---|
| Manhã | Aulas e atividades escolares. Em dia sem aula, exploração livre |
| Tarde | Exploração livre **ou** aula de combate |
| Noite | Exploração livre **ou** toque de recolher (conversar com NPCs na escola) |

- **Uma exploração por dia, no máximo.** Cada exploração consome um período inteiro.
- **Dias sem aula:** se o aluno explora, a volta à escola consome o período seguinte. Exemplo: explorou de manhã, perde a tarde e só volta a agir à noite.
- **Faltas:** faltar a uma aula ou deixar de cumprir a cota semanal gera **advertência**. A skill, a habilidade ou o nível daquela aula não é ganho (ver Condições de Vitória/Derrota).
- **Avanço da ilha:** acontece numa data fixa, ao fim de cada quadrimestre, logo após o período de provas. A região atual fecha para sempre.

#### Ciclo de combate

A criatura age no turno dela. O aluno intervém por fora: reforça a própria criatura ou atrapalha a criatura inimiga, mesmo fora do próprio turno. *(Pilares 3 e 4)*

#### Ciclo de quadrimestre/região

O jogo cobre **um ano letivo**. São **4 mapas**: a própria ilha-escola, que é explorável o ano inteiro, e **3 regiões**, uma por quadrimestre. A cada quadrimestre, a ilha avança para a região seguinte e a anterior fecha. *(Pilar 5)*

### Win/Loss Conditions

**Vitória do jogo:** terminar o ano letivo. **v1.0:** termina no fim do primeiro mês, numa cena específica da história (o confronto com os rivais).

**Finais do jogo completo** (fora da v1.0). Os finais mudam só a cutscene e os diálogos finais:

| Final | Condição | Desfecho |
|---|---|---|
| **Perfeito** | Amizade 7 com os 12 NPCs principais **e** todas as Provações concluídas com maestria | O aluno passa de ano e se prepara com os amigos para caçar os cultistas do Serpentário |
| **Transferência** | Cumpriu só uma das duas condições | O aluno perde a bolsa e é transferido de escola |
| **Trágico** | Não cumpriu nenhuma das duas | O personagem morre |

- **Confronto final da v1.0:** se o jogador perder, vale a regra de derrota na exploração, e a cena se repete no dia seguinte até ele vencer.

**Combate**
- **Vitória:** todas as criaturas inimigas derrotadas ou em fuga.
- **Derrota:** todas as criaturas do jogador caídas. O aluno fica fora do alcance dos inimigos, nunca é alvo e nunca cai. Perder as criaturas é perder a luta.
- **Fuga:** encerra a luta sem vitória (regra atual: 1d20 > 10).

**Derrota na exploração:** o aluno volta automaticamente para a escola e perde o resto do dia.

**Advertências**
- Cada falta a uma aula vale **1 advertência**, e só isso: a falta não soma uma segunda advertência pela cota.
- Cota semanal não cumprida vale **2 advertências**. [ASSUMPTION: isso vale para as atividades da cota que não são aulas.]
- A contagem zera a cada ano letivo.
- Ao chegar a **10 advertências**:
  - todas as criaturas são recolhidas;
  - o aluno fica 10 dias em aula obrigatória, sem poder explorar;
  - depois disso, recupera **1 criatura à escolha**;
  - os demais ficam confiscados e podem ser resgatados com **pontos de Provação**, a 10 pontos por criatura.

**Provas:** são lutas sem itens, só o aluno e as criaturas dele. Acontecem no fim de cada quadrimestre, antes do avanço da ilha. **Reprovar:** as criaturas que o aluno chocou a partir de ovos daquela região ficam agressivas e saem do controle dele. Essas criaturas continuam no time, mas **desobedecem**. Podem ficar guardadas, e itens futuros poderão domá-las de novo. Os ovos daquela região deixam de servir a ele.

---

## Game Mechanics

### Primary Mechanics

#### M1 — O aluno no combate *(Pilares 3 e 4)*

- **Fora da grade.** O aluno não ocupa célula, nunca é alvo e nunca cai.
- **Recursos próprios.** Vida, Vigor e a energia da classe são separados dos da criatura. A recuperação completa acontece só na escola. No campo, eles se recuperam apenas com itens.
- **1 ação por rodada.** A ação pode ser atacar, curar, defender, usar habilidade, usar magia ou usar item.
- **Ação ativa a qualquer momento.** O jogador aperta o botão de intervir em qualquer ponto da rodada, inclusive no turno do inimigo, e o aluno age na hora. O aluno não tem posição na ordem de iniciativa.
- **Item:** quando o aluno usa um item, gasta a ação dele **e** 1 das 3 ações bônus da bolsa.
- **Reações com gatilho.** Algumas skills disparam com eventos do combate. A reação **consome a ação única da rodada**. A cada rodada o jogador decide: age agora ou guarda a ação para reagir.
- **Acerto.** d20 + atributo do aluno contra a Classe de Esquiva do alvo, com as mesmas regras das criaturas.
- **Repertório.** O aluno conhece até **10 skills** e leva **4 ativas** para a luta. A troca das ativas só acontece na escola.
- **Classe fixa** escolhida no início do jogo: **Mago, Espadachim, Curandeiro ou Defensor**.

**Skill inicial de classe:** cada classe começa com uma skill própria, ganha ao escolher a classe.

| Skill | Classe | Tipo | Gatilho / efeito | Custo |
|---|---|---|---|---|
| Cura Rápida | Curandeiro | Ativa | Cura **10% da Vida máxima** da criatura aliada. | 10 Mana |
| Ataque Rápido | Espadachim | Reação | Gatilho: a criatura inimiga erra um ataque. O aluno ataca a criatura inimiga: acerto d20 + Combate contra a CE; dano **1d6 + Combate**. | 10 Vigor |
| Defesa Rápida | Defensor | Reação | Gatilho: a criatura inimiga usa uma Técnica ou Magia. Teste oposto: 1d20 + Resistência do aluno contra o acerto do inimigo. Se o aluno vencer, **o dano é anulado**. | 10 Vigor |
| Atrapalhar | Mago | Reação | Gatilho: a criatura inimiga acerta a criatura aliada 2 vezes seguidas. O próximo golpe dela leva **−1d4 no acerto**. | 10 Mana |

#### M2 — Ovos e criaturas *(Pilar 2)*

**Ovo inicial.** O jogador escolhe 1 entre 4 ovos, um alinhado a cada classe, e dá o nome à criatura:

| Ovo | Classe de foco | Estado hoje |
|---|---|---|
| Dragão do Fim | Mago | Existe no jogo como "Fagulha" (Dracônicos + Celestiais, evolui no Nv 9 e no Nv 16) |
| Lobo Negro do Mar | Espadachim | Novo |
| Serpente Basilisco de Duas Cabeças | Curandeiro | Nova |
| Tartaruga de Cristal | Defensor | Nova |

**Origem dos ovos.** Criaturas selvagens nunca são domadas. Ovos vêm de três fontes:
- **Drop:** uma criatura fêmea derrotada tem **10–25%** de chance de soltar ovo, conforme a espécie. O sexo aparece só no sprite.
- **Ninhos:** ninhos de criaturas no mapa, onde o ovo é só pegar.
- **Recompensa de missão** de NPC.

**Chocagem.**
- **Tempo:** de **1 a 10 dias**, conforme a espécie.
- **Clima ou incubadora (obrigatório):** cada espécie exige uma condição climática ou uma incubadora específica. Existe uma incubadora por tipo de criatura. Para ter acesso, o jogador **aluga** a incubadora ou **sobe a amizade** com o NPC de incubação, que então passa a fornecê-la.
- **Adornos (opcional):** são comprados e cada um é específico de um tipo de criatura. Podem melhorar atributos iniciais, trocar a skill da criatura ou ajudar a chocar. O ovo choca sem adorno, desde que esteja no clima certo.

**Time.**
- **3 criaturas** no time, **1 em campo** por vez. As demais ficam no estábulo da escola.
- O jogador controla diretamente a criatura no turno dela: movimento, ataque e skills.
- **Sinergia de classe:** cada **espécie** escala melhor ou pior conforme a classe do aluno. A sinergia dá bônus de acerto à criatura. A mesma criatura pode receber muito bônus com um Curandeiro e pouco com um Espadachim.

  Proposta de tabela [ASSUMPTION: valores propostos, a validar no balanceamento]. Escala de bônus: 0 a +3.

  | Espécie | Mago | Espadachim | Curandeiro | Defensor |
  |---|---|---|---|---|
  | Dragão do Fim | +3 | +2 | 0 | +1 |
  | Lobo Negro do Mar | 0 | +3 | +1 | +2 |
  | Serpente Basilisco de Duas Cabeças | +2 | 0 | +3 | +1 |
  | Tartaruga de Cristal | +1 | 0 | +2 | +3 |

- **Incubadoras e adornos** são por **tipo de criatura**. Existem 11 tipos: Bestas, Humanoides, Mortos-Vivos, Demônios, Celestiais, Dracônicos, Fadas, Elementais, Golens, Espirituais e Sintéticos. São, portanto, 11 incubadoras.

**Crescimento.**
- XP vem do combate. Níveis vão de 1 a 30, com evolução por nível (sistema atual).
- **Criaturas caídas também recebem XP.** Se subirem de nível, voltam com 1 de Vida.

**Ser auxiliado (v1.0).** Uma criatura selvagem se vira contra as outras e ajuda o aluno até o fim da luta, sem ser domada. Ao final, ela foge. Há dois gatilhos:
- **(b) Rivalidade natural:** em lutas com 2 ou mais inimigos, quando duas espécies rivais se encontram.
- **(c) Skill do aluno:** teste de Carisma contra uma CD.

[NOTE FOR DESIGNER: definir a tabela de rivalidades e a CD.]

#### M3 — Exploração, NPCs e comércio *(Pilares 1 e 5)*

**Encontros**
- Encontros aleatórios e escondidos no mato. **Isso muda o jogo atual**, em que os monstros são visíveis e a luta começa ao esbarrar neles. [NOTE FOR DESIGNER: taxa de encontro por passo/tile.]
- Cada região tem **2 ecossistemas**, cada um com a sua cidadezinha, o seu xamã e **16 espécies**. São 32 espécies por região. As 16 de cada ecossistema se dividem por período:

  | Período | Espécies |
  |---|---|
  | Só de manhã | 4 |
  | Só de tarde | 4 |
  | Só de noite | 4 |
  | Qualquer horário | 4 |

- Os **ninhos** ficam espalhados pelo mapa.

**Regiões e ecossistemas:**

| Região | Ecossistema 1 | Ecossistema 2 |
|---|---|---|
| 1 (1º quadrimestre) | Litoral e praia: Vila Allegria, Xamã Tobias (tubarão alfa) | Planície com cânion, vinhas e riozinhos: Vila Pazienza, Xamã Lorenzo (golem de madeira alfa) |
| 2 (2º quadrimestre) | Vulcão | Savana |
| 3 (3º quadrimestre) | Deserto | Ilhas voadoras |

**Primeira região (v1.0):** só o ecossistema do **litoral** (Vila Allegria e arredores de praia, ninhos), com 16 espécies e 1 Provação. A planície de Pazienza abre depois do 1º mês. As espécies serão definidas no bestiário.

**Amizade com NPCs**
- 7 níveis de amizade (1 a 7).
- A amizade sobe conversando e escolhendo respostas que agradam ao NPC.
- **Pontos por resposta.** Normalmente cada conversa oferece 3 respostas: negativa, neutra e positiva. Cada NPC pode ter aversão ou afinidade pela **raça** e pela **ambição** do aluno, e isso muda os pontos:

  | Situação do aluno diante do NPC | Negativa | Neutra | Positiva |
  |---|---|---|---|
  | Sem aversão nem afinidade | −1 | 0 | +1 |
  | 1 aversão (raça **ou** ambição) | −2 | −1 | +1 |
  | 1 afinidade (raça **ou** ambição) | −1 | +1 | +2 |
  | 2 aversões (raça **e** ambição) | −4 | −2 | +1 |
  | 2 afinidades (raça **e** ambição) | −1 | +2 | +4 |

  [ASSUMPTION: 1 aversão e 1 afinidade juntas se anulam e voltam à linha sem modificador.]
- **Pontos por nível.** Os pontos se acumulam dentro do nível atual. Ao atingir o limiar, o NPC libera a missão de grau; concluída a missão, o aluno sobe de nível e os pontos zeram.

  | Passagem | 1→2 | 2→3 | 3→4 | 4→5 | 5→6 | 6→7 | Total |
  |---|---|---|---|---|---|---|---|
  | Pontos | 4 | 6 | 8 | 10 | 12 | 14 | 54 |

  - Os pontos não passam do limiar enquanto a missão de grau não for concluída.
  - Pontos negativos baixam o saldo do nível até 0, mas **nunca derrubam um nível** já conquistado.
  - **1 conversa que vale pontos por NPC por dia.** No toque de recolher, o aluno pode conversar com até 3 NPCs; nos outros períodos na escola, com 1. [ASSUMPTION: limites a validar em playtest.]
  - **Preconceito superado:** ao chegar ao nível 5 com um NPC, a aversão de raça dele desaparece. A aversão de ambição continua.
  - **Meta de referência:** na v1.0, chegar ao nível 2 ou 3 com alguns NPCs. No ano completo, o nível 7 com os 12 NPCs principais exige cerca de 650 pontos no total, que é a condição do Final Perfeito.
- **Aversões e afinidades de cada NPC:** ver a tabela de atitudes no [documento de narrativa](../../narrative-design.md) (Characters).
- Para passar de um nível ao seguinte (ex.: 1 → 2), o NPC libera uma **missão de grau**. O tipo dessa missão depende do NPC: pedir um presente, pegar algo específico, lutar contra ele ou só passar tempo junto.
- Cada nível novo libera itens, habilidades ou serviços próprios do NPC. Exemplo: o NPC de incubação passa a fornecer incubadoras.

**Missões de NPC**
- Tipos: derrotar criaturas, entregar item, achar ninho, escoltar, responder questionário, encontrar um lugar, falar com pessoas.
- A recompensa é maior que a mesada mensal e pode vir em itens em vez de dinheiro.
- **Estados da missão:** disponível → ativa → concluída, falhada ou expirada.
  - Toda missão **expira** quando a região fecha.
  - Algumas missões podem **falhar**. Na falha, o jogador indeniza o NPC com o próprio dinheiro, e o saldo pode ficar **negativo**. [NOTE FOR DESIGNER: o que a dívida bloqueia.]

**Comércio**
- **Loja da escola:** comida (cura de Vida), líquidos (Vigor) e poções (foco em Energia; também há poções de Vigor e de Vida). Vende também mapas da cidade atual e itens básicos.
- **Comércio local de cada região:** preços, itens, armaduras, armas e ovos próprios da região.
- **Venda (decisão de 2026-12-28):** o jogador pode vender itens nas lojas por metade do preço de compra. Itens-chave e equipados não se vendem.

**Equipamento**

| Quem | Slots |
|---|---|
| Aluno | 1 armadura, 1 arma principal, 1 arma secundária, 2 acessórios |
| Criatura | 1 armadura, 1 arma principal, 1 acessório |

#### M4 — Aulas e progressão do aluno *(Pilar 1)*

- **Formato da aula:** é uma atividade curta, como um quiz, um minigame ou uma luta de treino (na aula de combate).
- **Dois tipos de aula:**
  - *Aulas de XP* dão XP ao aluno.
  - *Aulas de skill* ensinam uma skill nova se o aluno responder ou executar tudo certo.
- **Nível do aluno:** de 1 a 15 ao longo do ano.
- **Semana:** 7 dias com 4 aulas. A cota semanal é assistir às 4.
- **Horário aleatório:** os dias das aulas são sorteados a cada semana e mudam entre partidas. Eventos aleatórios na semana competem com as aulas e criam a tentação de faltar.
- **Disciplinas:** são as 20 Áreas do Conhecimento do SoH, em 5 grupos:
  - Manuais: Medicina, Alquimia, Ferraria, Engenharia.
  - Comunicativas: Linguística, Investigação, Psicologia, Política.
  - Espirituais: Magia Arcana, Teologia, Espiritualidade, Ocultismo.
  - Estudo: Geografia, História, Artes & Literatura, Ciências Naturais.
  - Estratégicas: Sobrevivência, Navegação, Tática Militar, Tradições Marciais.
- **Provações:**
  - São desafios de combate contra o **xamã** de cada cidade.
  - O xamã luta com uma **criatura alfa**: uma das espécies normais da área, muito maior, com atributos reforçados e ataques exclusivos feitos para surpreender.
  - Itens ficam desabilitados durante a Provação: nada que ajude o aluno ou a criatura de fora. [ASSUMPTION: as skills de classe do aluno continuam permitidas, como nas provas.]
  - **Maestria** significa derrotar todas as criaturas do xamã. Ela rende **1d20 pontos de Provação**, que podem ser gastos assim:
    - **10 pontos** resgatam 1 criatura confiscada;
    - **15 pontos** desbloqueiam 1 skill nas aulas.
  - **Repetição:** a primeira tentativa de cada Provação é obrigatória e a história segue mesmo com derrota. Quem não alcançou a maestria pode tentar de novo, **1 vez por semana**, enquanto a região estiver aberta. Concluir todas as Provações com maestria conta para o final do jogo.
  - A criatura alfa tem ataques exclusivos, que nenhuma outra criatura possui. Ela pode dropar um **Pergaminho de Conhecimento**, que ensina um desses ataques a uma criatura do jogador.

#### M5 — PvP rankeado online *(Pilares 3 e 4)*

- **Formato:** combate 1v1 online com matchmaking. Cada jogador entra com o próprio save: o aluno dele e as 3 criaturas. Faz parte da v1.0.
- **Ligas:** Ferro → Prata → Ouro → Esmeralda → Diamante → Infinito.
- **Vitória:** dá 1d10 + número de vitórias seguidas. Não há teto, então o valor pode passar de 10.
- **Derrota:** tira 1d20 pontos e zera a sequência de vitórias.
- **Promoção de liga:** acumular 100 pontos **e** vencer 3 partidas seguidas.
- **Desconexão:** quem desconecta perde **20 pontos fixos** e zera a sequência de vitórias. O oponente não ganha pontos, e a sequência dele não muda [ASSUMPTION].

### Controls and Input

- **Plataforma:** PC. Suporta **teclado e mouse** e **controle (gamepad)**.
- **Mapeamento de referência**, a partir do que já existe:

  | Ação | Teclado/mouse | Controle |
  |---|---|---|
  | Mover no overworld | Setas | Analógico esquerdo / D-pad |
  | Abrir bolsa | Espaço | [NOTE FOR DESIGNER] |
  | Mover unidade no combate | Arrastar com o mouse | Cursor na grade |
  | Zoom no combate | Roda do mouse (0,6× a 3×) | [NOTE FOR DESIGNER] |
  | Pan da câmera no combate | Arrastar / setas / WASD (480 px/s) | Analógico direito |

- **Requisito:** todo o combate, inclusive as reações do aluno disparadas pelos gatilhos, tem que ser jogável só com o controle.

---

## RPG Specific Elements

### Character System

- **Aluno:**
  - Classe fixa: Mago, Espadachim, Curandeiro ou Defensor.
  - **Raça:** uma das 8 raças do SoH. Como no SoH, a raça aumenta e diminui atributos, com valores adaptados à escala do ST. Toda raça soma +3 e −1, ou seja, saldo de +2, para que nenhuma seja melhor que outra. Os bônus entram na criação, antes da rolagem de 1d4. A raça também muda como os NPCs reagem (ver Amizade em M3).

    | Raça | Aumento | Diminuição | Inspiração no SoH |
    |---|---|---|---|
    | Humano | +1 em 3 atributos à escolha (diferentes) | −1 em 1 atributo à escolha | Versatilidade (+2/−2 à escolha) |
    | Elfo | +1 Magia, +1 Conhecimento, +1 Fortuna | −1 em 1 atributo à escolha | Elfos Branco, Cinza e Negro |
    | Anão | +2 Resistência, +1 Perícia | −1 Magia | Anões Rubi e Safira (−10 Magia) |
    | Orc | +2 Resistência, +1 Combate | −1 Carisma | Orcs da Montanha e do Deserto |
    | Goblinoide | +1 Perícia, +1 Sentidos, +1 Combate | −1 Conhecimento | Barrete e Hobgoblin |
    | Semi-Criatura | +1 Resistência, +1 Conhecimento, +1 Perícia | −1 Fortuna | Centauro, Tritão e Corven |
    | Fada | +2 Magia, +1 Carisma | −1 Combate | Fadas da Maré, dos Ventos e da Floresta |
    | Amaldiçoado | +1 Combate, +1 Magia, +1 Sentidos | −1 Carisma | Licantropo, Revenant e Vampiro |

    [ASSUMPTION: valores iniciais, a validar em playtest. As habilidades raciais do SoH (asas, visão no escuro etc.) ficam de fora.]
  - **Ambição:** escolhida na criação (maior domador do mundo, militar ou estudante comum). Muda algumas falas e os pontos de amizade (ver M3). Não tem efeito em combate.
  - Nome e aparência definidos pelo jogador; a roupa segue a classe.
  - Nível de 1 a 15.
  - Os 8 atributos do SoH: Combate, Magia, Conhecimento, Perícia, Resistência, Carisma, Fortuna e Sentidos.
  - **Pontos de atributo:** o aluno rola **1d4** e distribui os pontos como quiser. Cada classe traz uma distribuição padrão, que aumenta os atributos que a classe mais usa. [ASSUMPTION: a rolagem acontece na criação e a cada nível.]
  - **Recursos base** (Vida, Vigor e Energia por classe) ficam para o balanceamento. Referência: os dados de classe do SoH.
  - Recursos próprios.
  - Repertório de 10 skills conhecidas e 4 ativas.
  - Ver M1 e M4.
- **Criaturas:**
  - Os mesmos 8 atributos, com valores de −10 a +5.
  - Recursos: Vida, Vigor e 6 energias (Mana, Ki, Usarias, Runas, Bruxarias, Feitiçarias). "Usos" passa a se chamar "Usarias", seguindo o SoH.
  - Até 6 ataques, 1 habilidade especial e 1 passiva.
  - 2 tipos de criatura (entre 11) e 2 afinidades arcanas.
  - Nível de 1 a 30. A curva de XP é **crescente**. [ASSUMPTION: chegar ao nível N exige 50 × N × (N − 1) de XP acumulada. Passar do nível N ao N+1 custa 100 × N, e um inimigo do mesmo nível dá 10 × N de XP, então são cerca de 10 vitórias por nível em qualquer faixa. Substitui o N×100 linear do protótipo.] Cada nível dá +2 de Vida e +1 de Vigor, mais 1 ponto de atributo nos níveis 5, 10, 15, 20, 25 e 30.
  - Evolução automática por nível. Exemplo, o Dragão do Fim: Filhote no Nv 1, Desenvolvido no Nv 9, Alfa no Nv 16.

### Inventory and Equipment

- **Bolsa** com 4 abas: Criaturas, Cura, Gerais e Chave.
- **Equipamento:** ver M3.
- **Itens de recuperação:**
  - comida recupera Vida;
  - líquidos recuperam Vigor;
  - poções recuperam principalmente Energia.
- **Pergaminho de Conhecimento:** ensina um ataque exclusivo de criatura alfa.
- **Adornos de ovo:** um por tipo de criatura.

### Quest System

Missões de NPC (ver M3) e missões de grau de amizade, de 1 a 7. A história principal, com os beats em dias fixos do calendário, está no [documento de narrativa](../../narrative-design.md).

### World and Exploration

- **4 mapas:** a ilha-escola e 3 regiões, uma por quadrimestre.
- Uma região fechada não pode mais ser visitada.
- **Locais seguros:** só a escola, que concentra cura, chocagem e save.
- **Viagem:** sair da escola para a região consome 1 período do dia.
- [NOTE FOR DESIGNER: existe viagem rápida dentro de uma região?]

### NPC and Dialogue

- **Amizade:** 7 níveis. Ela sobe com escolhas de diálogo que agradam ao NPC e com missões de grau.
- **NPCs com papel de sistema:** professores, o NPC de incubação, os comerciantes e os xamãs de cada cidade.
- **Toque de recolher** (noite): é o período reservado a conversas.

### Combat System

Combate tático por turnos em grade, detalhado na seção a seguir. A unidade em campo é a criatura, e o aluno age como suporte de fora da grade.

---

## Turn-Based Tactics Specific Elements

### Grid System and Movement

- **Grade:** quadrada, sobreposta ao overworld, sem troca de cena.
- **Arena:** gerada proceduralmente.
  - Tamanho de 7 a 20 × 5 a 20 células.
  - Cada canto cortado em 0 a 4 células.
  - Cerca de 14% de buracos, sempre com conectividade garantida.
- **Movimento:**
  - Distância de Chebyshev (8 direções), com padrão de 3 células.
  - Mover não encerra o turno e pode ser desfeito.

### Unit Types and Classes

- **Jogador:** 1 criatura em campo e um banco de até 2. No PvP vale o mesmo para os dois lados.
- **Selvagens:** até **4 inimigos** na grade ao mesmo tempo. A ninhada (30% de chance de vir 1d6 cópias da mesma espécie) passa a ter limite de 4. Podem vir grupos de espécies diferentes, o que permite a rivalidade do "ser auxiliado". [ASSUMPTION: a composição dos grupos mistos fica para o balanceamento.]
- A identidade da criatura vem dos 2 tipos de criatura, das 2 afinidades arcanas e do kit de ataques.
- A sinergia de classe com o aluno vai de 0 a +3 no acerto (ver M2).
- **Criatura alfa:** é uma unidade única da Provação, com atributos reforçados e ataques exclusivos.

### Action Economy

- **Iniciativa:** 1d20 + Sentidos, em ordem decrescente. As esquivas (padrão de 1 por rodada) se renovam a cada rodada.
- **Ações da criatura:**
  - Encerram o turno: ataque básico (alvo adjacente), Técnica ou Magia (gastam recurso), Área (com pré-visualização) e habilidade especial (sem custo).
  - Defender: vale até o próximo turno.
  - Bolsa (item ou troca): gasta 1 das 3 ações bônus da luta e não encerra o turno.
  - Fugir: sucesso com 1d20 > 10 ou 20 natural. Com 1 natural, o inimigo ganha um ataque garantido.
- **Aluno:** 1 ação por rodada. Pode ser usada a qualquer momento pelo botão de intervir ou disparada por uma reação (ver M1).
- **Portal do Fim:** a criatura que escapa da luta pelo portal fica fora até o fim da luta. Ela não pode voltar por troca.
- **Troca obrigatória:** quando a criatura em campo cai e ainda há criatura viva no banco, o jogador escolhe a substituta. A troca é gratuita e não gasta ação bônus. A substituta entra na mesma célula e no mesmo lugar da iniciativa. Hoje a troca obrigatória só funciona no modo solo; o PvP também vai precisar dela.

### Positioning and Tactics

- **Acerto:** d20 + atributo + altura (±5) + bônus de buff, contra a Classe de Esquiva (padrão 10).
  - Cada tentativa de esquiva consome 1 esquiva. Sem esquivas, o golpe acerta automaticamente.
  - Alvo defendendo: teste oposto contra 1d20 + Resistência.
- **Críticos:**
  - 20 natural: dano ×2 e o custo do golpe não é gasto.
  - 1 natural: o alvo ganha um contra-ataque e o custo é gasto.
- **Altura:** atacante adjacente e mais alto causa dano ×2.
- **Dano:**
  - Básico = atributo (mínimo 1).
  - Técnica = 1d(dado) + max(atributo, 0).
- **Modificadores de dano**, na ordem:
  1. Tipo arcano:
     - mesmo tipo do atacante: ×1,25;
     - Resiste: ×0,5;
     - **Fraqueza: ×2** (alinhado ao SoH; substitui a regra do protótipo);
     - Anula: 0.
  2. Defesas: ×0,5 por Defesa da categoria; Defesa Específica anula.
  3. **Matriz de tipos de criatura (11×11):** ×1,5 em vantagem, ×0,5 em desvantagem e **0 se o alvo for imune**.
  4. Crítico.
  5. Altura.
  - O dano final é no mínimo 1, exceto quando foi anulado ou quando o alvo é imune.
  - **Atributos e equipamento:** os atributos entram no dano, e armas, armaduras e acessórios aumentam atributos. Os demais modificadores do protótipo continuam valendo: reflexo de 2× do dano no Resiste, Reforço de +N%, Fraqueza de categoria ×1,5 e a fúria do Rei do Fim.
- **IA:** usa Técnicas e Magias. Prioriza quem a provocou e, depois, o inimigo visível mais próximo. Busca terreno mais alto. A criatura alfa usa os ataques exclusivos dela.

### Terrain and Environmental Effects

- **Pedra:** dá altura +1 e pode ser pisada.
- **Árvore:**
  - Bloqueia o caminho e tem de 1 a 5 HP.
  - Só o ataque básico a atinge, com acerto garantido.
  - Ao cair, causa 1d6 na unidade da célula e a empurra.
- **Buracos:** não podem ser atravessados.
- **Escuridão:** a tocha dá visão de 4 células (efeito só visual).
- **Efeitos de status:** 64 do catálogo do SoH, com escala por nível e CD (ver docs/combat-system.md §7).

### Campaign Structure

- **Tipos de luta:**
  - encontro selvagem no mato;
  - missão de NPC (derrotar criaturas, escolta);
  - luta de grau de amizade;
  - aula de combate (treino);
  - Provação (xamã com criatura alfa);
  - prova de fim de quadrimestre (sem itens);
  - PvP rankeado.
- **Baixas:** não há morte permanente. A criatura caída volta curada na escola.
- **Perda duradoura de criaturas:** só por confisco (10 advertências) ou por reprovação (a criatura desobedece).

---

## Progression and Balance

### Player Progression

São três trilhas de progressão. Cada uma alimenta o loop por uma porta diferente.

| Trilha | Como avança | O que muda no loop |
|---|---|---|
| **Aluno** (Nv 1–15) | Aulas de XP, aulas de skill (acertando tudo) e pontos de Provação (15 por skill) | Novas skills no repertório de 10/4, o que muda as reações e o suporte |
| **Criaturas** (Nv 1–30) | XP de combate, dividido entre as que lutaram, inclusive as caídas | Evolução por nível, pontos de atributo e ataques aprendidos com Pergaminhos de Conhecimento |
| **Social** (amizade 1–7) | Diálogo e missões de grau | Libera incubadoras, itens, habilidades e serviços dos NPCs |

- **XP da criatura por vitória:** 10% de (nível do inimigo × 100) por inimigo derrotado.
- **Coleção:** ovos de drop (10–25%), de ninhos e de missões, com chocagem de 1 a 10 dias.

### Difficulty Curve

- **Onde o jogador sua:**
  - conseguir criaturas novas, que exige drop raro, clima ou incubadora certa e tempo de chocagem;
  - as Provações contra o xamã e a criatura alfa;
  - as aulas de skill, que só ensinam a skill se ele acertar tudo;
  - as provas sem itens.
- **Onde o jogador relaxa:** a exploração, os encontros comuns no mato e os diálogos com NPCs.
- **Pressão constante:** o calendário. Há 1 exploração por dia, uma cota de 4 aulas por semana e advertências por falta.
- **Seleção de dificuldade:** não existe.
- **New Game Plus (até NG+7, fora da v1.0):** a cada novo ciclo, as criaturas inimigas ganham **o dobro de Vida** e **+0,25 no multiplicador de dano**. [NOTE FOR DESIGNER: definir se o dobro é composto, chegando a 128× no NG+7, ou linear, chegando a 8×. O multiplicador de dano chega a ×2,75 no NG+7.]

### Economy and Resources

- **Moedas: entrada.**
  - Missões de NPC, que pagam mais que a mesada e podem pagar em itens.
  - Mesada mensal da escola.
  - **Carta dos pais**, todo fim de mês.
    - **Dinheiro:** **25% da mesada mensal** da escola. A família é pobre, então a carta pesa mais no afeto que no bolso. [ASSUMPTION: percentual; o valor absoluto segue a mesada, ainda a definir.]
    - **Pedido:** nas cartas dos meses pares, os pais perguntam se o filho precisa de algo. O jogador escolhe **1 item grátis** da lista abaixo, que chega na carta seguinte.
    - **Pacote de partida:** no embarque (Dia 1), os pais entregam um bilhete com 3 Pães caseiros. É o único item dos pais que entra na v1.0, já que a primeira carta chega no fim do mês.

    | Quem faz | Item | Tipo (já existe no GDD) | Efeito |
    |---|---|---|---|
    | Mãe | Pão caseiro | Comida | Recupera pouca Vida |
    | Mãe | Torta da mamãe | Comida | Recupera bastante Vida |
    | Mãe | Chá de ervas da vó | Líquido | Recupera Vigor |
    | Pai | Adorno entalhado | Adorno de ovo (tipo à escolha) | Melhora atributos iniciais da criatura |
    | Pai | Ninho de palha trançada | Adorno de ovo (tipo à escolha) | Ajuda a chocar |

    [NOTE FOR DESIGNER: os valores exatos de cura e de adorno seguem a tabela de itens da loja, no balanceamento.]
  - Derrotar criaturas **não** dá moedas.
- **Moedas: saída.**
  - Loja da escola: comida (Vida), líquidos (Vigor), poções (Energia), mapas da cidade e itens básicos.
  - Comércio local: armas, armaduras, itens e ovos da região.
  - Aluguel de incubadoras.
  - Adornos de ovo.
- **Pontos de Provação:**
  - Entrada: 1d20 por Provação vencida com maestria.
  - Saída: 10 por criatura resgatada, 15 por skill.
- **Recursos de combate:** Vida, Vigor e Energia, do aluno e das criaturas. Só se recuperam por completo na escola. No campo, só com itens.
- [NOTE FOR DESIGNER: valor da mesada e faixa de preços.]

---

## Level Design Framework

### Level Types

| Tipo | Função | Regras |
|---|---|---|
| **Ilha-escola** | Hub seguro: aulas, incubadoras, estábulo, loja, NPCs, save, cura | Explorável o ano inteiro |
| **Cidade da região** | Comércio local, NPCs com missões, xamã | Uma por ecossistema (2 por região). Não tem cura nem save |
| **Arredores** (praia, planície, vulcão, savana etc.) | Encontros no mato, ninhos, pontos de missão | 16 espécies por ecossistema, divididas por período |
| **Arena de combate** | Grade tática procedural sobre o mapa | 7–20 × 5–20 células, buracos, pedras, árvores |
| **Arena de Provação** | Luta contra o xamã e a criatura alfa | Itens desabilitados |

### Level Progression

- **Avanço por calendário:** a ilha avança numa data fixa, no fim de cada quadrimestre, depois das provas.
  - Escola → Região 1 → Região 2 → Região 3.
  - Uma região que ficou para trás não pode mais ser visitada.
- **Na v1.0:** só o ecossistema do litoral da Região 1 (Vila Allegria e arredores) e a ilha-escola, até o fim do 1º mês.
- **Acesso dentro de uma região:** comprar o mapa da cidade na loja da escola revela a região. [ASSUMPTION: o mapa revela a área, mas não bloqueia o acesso a ela.]

---

## Art and Audio Direction

### Art Style

- **Estilo:** pixel art clássica de RPG, na linha dos RPGs portáteis de monstros dos anos 90/2000. É uma referência de estilo; o jogo não copia personagens nem cenários de outras obras.
- **Câmera:** visão **isométrica**, a mesma de hoje.
- **Tamanho dos sprites:** personagens e criaturas em **16×16 px**. Os tiles isométricos de chão passam a ter **32×16 px**. Hoje eles têm 64×32 px.
- **Sexo da criatura:** a diferença aparece apenas no sprite.
- **Iluminação:** o ambiente é escuro, e a tocha do aluno projeta luz e sombra. Isso já existe no jogo atual e se mantém como parte da atmosfera, principalmente na exploração noturna.
- **Estado atual:** personagens, monstros e cenário são desenhados por código, e todos os monstros usam o mesmo corpo vermelho. Existem 64 ícones de itens e uma spritesheet ainda não usada. A arte final ainda não existe.

### Audio and Music

- **Estilo:** orquestra leve.
- **Trilha por período:** uma música para cada período do dia (manhã, tarde e noite).
- **Estado atual:** o jogo não tem nenhum áudio.
- **Trilhas próprias:** combate, Provação e PvP têm música própria.
- **Autoria:** toda a música será composta para o jogo. Ainda não há data para isso.

---

## Technical Specifications

### Performance Requirements

- **Taxa de quadros:** 60 FPS estáveis no overworld e no combate, na máquina mínima de referência.
  - **Máquina de referência:** os requisitos mínimos de PC do Moonlighter (2018). [ASSUMPTION: as especificações exatas serão conferidas e fixadas no documento de arquitetura.]
  - **Medição:** ao longo de um combate com a arena máxima de 20×20.
- **Tempo de carregamento:** no máximo 20 segundos para iniciar o jogo, carregar um save ou entrar numa região.
- **Combate:** sem queda de quadros perceptível ao abrir a arena sobre o mapa.

### Platform-Specific Details

- **Plataforma:** PC Windows (alvo principal). Android não entra na v1.0.
- **Engine:** Godot 4.7.
- **Entrada:** teclado, mouse e gamepad.
- **Online:** o PvP rankeado precisa de matchmaking online. Hoje existe só LAN, com 1 host + 1 cliente via IP. O modelo de rede fica para o documento de arquitetura.
- **Save:** só na escola, em 3 slots locais.

### Asset Requirements

Inventário de assets da v1.0. É uma estimativa feita a partir das mecânicas acima.

| Asset | Quantidade |
|---|---|
| Criaturas: espécies da Região 1 + 4 ovos iniciais | 16 + 4 espécies. Cada uma com sprite macho e fêmea, e a linha de evolução |
| Criatura alfa do xamã | 1 (variante maior de uma espécie local) |
| Aluno | 8 raças × 4 classes, com o equipamento visível [ASSUMPTION] |
| NPCs | Professores, NPC de incubação, comerciantes, xamã e NPCs de missão |
| Tilesets isométricos 32×16 | Ilha-escola, cidade e arredores (campo, rio etc.) |
| Ovos e incubadoras | Ovos por espécie e 11 incubadoras, uma por tipo de criatura |
| Ícones de itens | Comida, líquidos, poções, mapas, adornos, equipamentos, pergaminhos |
| Música | Manhã, tarde, noite, combate, Provação e PvP: no mínimo 6 faixas |

---

## Development Epics

### Epic Structure

Cada épico termina em algo jogável. O detalhamento está em [epics.md](epics.md).

| # | Épico | Entrega jogável |
|---|---|---|
| E1 | Base de regras | Rolagens visíveis na tela e combate atual corrigido: Fraqueza ×2, matriz de tipos ×1,5/×0,5, IA usando Técnicas e Magias |
| E2 | Aluno no combate | Escolha de classe. O aluno age com 1 ação por rodada, pelo botão de intervir ou por reação. As 4 skills iniciais |
| E3 | Ovos e chocagem | Escolha entre 4 ovos e chocagem com clima/incubadora/adorno. Time de 3 e estábulo |
| E4 | Escola e calendário | Manhã/tarde/noite, aulas (de XP e de skill), cota, advertências, loja, save e cura só na escola, mesada |
| E5 | Primeira região | Litoral da Região 1 (Vila Allegria e arredores), encontros no mato por período, 16 espécies, ninhos, drop de ovo, "ser auxiliado", equipamento do aluno e da criatura |
| E6 | NPCs e missões | Amizade 1–7, missões de grau, 7 tipos de missão |
| E7 | Provação e xamã | Criatura alfa, ataques exclusivos, Pergaminho de Conhecimento, pontos de Provação |
| E8 | PvP online rankeado | Matchmaking, ligas de Ferro a Infinito, pontuação e promoção |
| E9 | Arte e áudio | Pixel art 16×16 / tiles 32×16 e trilha em orquestra leve |
| E10 | Fim do 1º mês e polimento | Cena final da v1.0 e metas de desempenho atingidas |

**Sequência recomendada:** E1 → E2 → E3 → E4 → E5 → E6 → E7 → E8 → E9 → E10. O E9 pode correr em paralelo a partir do E3.

---

## Success Metrics

### Technical Metrics

- 60 FPS sustentados na máquina de referência (Moonlighter mínimo), medidos num combate na arena de 20×20.
- Carregamento de no máximo 20 s.
- Nenhum save corrompido e nenhum travamento ao longo do 1º mês completo jogado de ponta a ponta.

### Gameplay Metrics

- **Critério do designer (pilares 1, 2 e 3):**

  > "Quando eu sentir que estou construindo laços com meu monstro e avançando num dia a dia desgastante de estudo e me tornar o melhor domador de monstros."

- **Sinais observáveis em playtest:**
  - Os jogadores usam as reações do aluno em quase todo combate. É a prova de que o pilar 3 está funcionando.
  - Os jogadores comentam a escolha de faltar ou não à aula. É a prova de que a pressão do calendário funciona.
  - Os jogadores têm uma criatura favorita, criada desde o ovo.

---

## Out of Scope

**Fora da v1.0:**
- O resto do ano letivo depois do 1º mês, incluindo a Região 2, a Região 3 e o que vem depois do 1º mês na Região 1 (o ecossistema da planície de Pazienza). As 16 espécies do litoral da Região 1 entram na v1.0.
- Os 3 finais do jogo completo.
- Android e outras plataformas.
- Troca de criaturas entre jogadores.
- Coop contra monstros, inclusive o coop LAN atual, que passa a ser substituído pelo PvP.
- Captura ou domesticação de criaturas selvagens. É fora de escopo por design: só existem ovos.
- Itens que domam de novo uma criatura desobediente. Ficam previstos como "itens futuros".
- Trilha sonora autoral definitiva, se ela não estiver pronta a tempo. [ASSUMPTION]

- Provas de fim de quadrimestre e regra de reprovação: entram com o 1º quadrimestre completo.
- New Game Plus.

**Pós-lançamento:** o ano letivo completo e novos continentes, um por jogo.

---

## Assumptions and Dependencies

**Dependências**
- **Son of History** (cofre `RPGData`): fonte das regras de atributos, dano, efeitos, repertório e Áreas do Conhecimento. Ainda há pendências abertas no SoH:
  - B18: tabela de afinidades com erros;
  - B19: acúmulo de guardas;
  - B20: efeitos Emburrecido e Anêmico possivelmente trocados.
- **Serviço de matchmaking online** para o PvP. Fica para a arquitetura.
- **Produção de pixel art e de música** por um desenvolvedor solo.

**Riscos**
- **Escopo da v1.0 para um projeto solo.** O designer recusou o faseamento proposto. A v1.0 soma:
  - 20 espécies com sprite macho e fêmea;
  - 11 incubadoras;
  - amizade de 7 níveis;
  - 7 tipos de missão;
  - PvP online.
- **PvP online:** hoje só existe LAN com 1 host e 1 cliente.
- **Trapaça no PvP rankeado:** o save é local, guarda tudo sobre o jogador e as criaturas (inclusive a vida atual) e não tem proteção contra trapaça. É uma decisão consciente para a v1.0.

**Índice de suposições**

| # | Suposição | Seção |
|---|---|---|
| A1 | A tabela de sinergia espécie × classe tem valores propostos | M2 |
| A3 | As skills de classe do aluno são permitidas na Provação | M4 |
| A4 | O mapa da cidade revela a área, mas não bloqueia o acesso a ela | Level Progression |
| A5 | As especificações da máquina de referência serão fixadas na arquitetura | Performance |
| A6 | O aluno tem visual por classe e equipamento visível | Assets |
| A7 | A trilha autoral pode ficar fora da v1.0 | Out of Scope |
| A8 | A penalidade de 2 advertências da cota vale para atividades que não são aulas | Win/Loss |
| A9 | Os atributos do aluno são rolados (1d4) na criação e a cada nível | Character System |
| A10 | Curva de XP da criatura: 50 × N × (N − 1) | Character System |
| A11 | A composição dos grupos selvagens mistos fica para o balanceamento | Unit Types |
| A12 | 1 aversão e 1 afinidade de NPC se anulam nos pontos de amizade | M3 |
| A13 | Valores de bônus por raça | Character System |
| A14 | Limites de conversas que valem pontos por dia e por período | M3 |
| A15 | Carta dos pais = 25% da mesada | Economy |

**Notas abertas, adiadas no decision-log:** taxa de encontro, rivalidades e CD, mesada e preços, venda de itens, viagem rápida, fórmula do NG+, consequência da dívida, botões de controle para a bolsa e o zoom. Da v1.1: bestiário das espécies (fica para a finalização do conteúdo). Nenhuma delas bloqueia a arquitetura.
