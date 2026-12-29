---
title: 'Narrative Design Document'
project: 'School Tamers'
date: '2026-11-28'
author: 'Nicolas'
version: '1.0'
stepsCompleted: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
status: 'complete'
narrativeComplexity: 'heavy'
gdd: '_bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md'
gddSync: 'As 6 decisões foram aplicadas no GDD v1.1 (2026-11-29) via gds-gdd update; ver decision-log.md'
---

# Narrative Design Document

## School Tamers

### Document Status

This narrative document was created through the GDS Narrative Workflow.

**Narrative Complexity:** Pesada (Heavy)
**Steps Completed:** 11 of 11 (Complete)

**GDD:** as 6 decisões de sistema daqui já estão no GDD v1.1. Resta 1 [ASSUMPTION] no corpo: aversão e afinidade juntas se anulam.

---

## Story Foundation

### Narrative Premise

Um estudante comum, de família pobre, consegue uma bolsa e se matricula na **School Tamers**, a academia
preparatória de domadores de criaturas mais rica e prestigiada do mundo. É a única escola instalada numa
ilha voadora, que leva os alunos por todos os ecossistemas do continente para ampliar seus horizontes;
as escolas rivais não fazem isso. Os pais sonham que ele vire cavaleiro montador real de criaturas. O
caminho, porém, é decidido pelo jogador: ser o maior domador do mundo, seguir carreira militar ou só ser
um estudante comum.

Ao longo do ano letivo, a rivalidade com um grupo de alunos ricos e cruéis revela uma rede de tráfico de
criaturas. Ovos dos alunos são roubados e as criaturas são escravizadas para fins malignos. Os rivais são
fantoches de famílias ligadas à coroa, que querem se manter no poder. Por trás deles está uma facção
corrupta do próprio exército de cavaleiros real. O aluno, a criatura que ele criou desde o ovo e, por
fim, a escola inteira precisam intervir antes que ecossistemas e cidades sejam destruídos.

**Ambição do aluno** (escolha narrativa no início do jogo):
- Maior domador do mundo
- Militar
- Estudante comum

A ambição muda **algumas falas por cena-chave** e as reações dos NPCs. Também altera quantos pontos de
amizade cada resposta rende: alguns NPCs se aproximam mais fácil ou mais difícil conforme a ambição
(tabela em Dialogue Framework → Consequence System). [no GDD v1.1]

O sonho dos pais, cavaleiro montador real, é uma pressão externa fixa, seja qual for a ambição. Para quem
escolheu Militar, o Ten pesa em dobro.

### Core Themes

1. **Cuidado com a vida e com os ecossistemas.** As criaturas são vidas, não ferramentas. O vínculo
   criado desde o ovo é o contraponto direto ao tráfico e à escravização de criaturas.
2. **Aprimorar-se com responsabilidade.** Ficar mais forte não é um fim em si. A pergunta é para quê
   e à custa de quem.
3. **Crítica às instituições que consomem gente e mundo.**
   - O militarismo que vê criaturas e alunos como armas, e uma facção corrupta dentro de uma instituição
     que não é toda corrupta.
   - O mercado acadêmico e a pesquisa que esgotam professores e estudantes.
   - A exploração que destrói ecossistemas.
4. **Horizonte contra origem.**
   - O bolsista pobre na escola mais rica do mundo, contra herdeiros usados como fantoches.
   - O sonho dos pais contra o próprio caminho.
   - A viagem que amplia horizontes e que não volta.

### Tone and Atmosphere

**Tone:** íntimo e épico ao mesmo tempo.
- **Íntimo:** professores cansados, alunos sob pressão, o laço com a criatura.
- **Épico:** cada jornada pela região e a ameaça que cresce sobre o continente.

O tom é sério e crítico, sem cinismo, e cabe na faixa de 12 a 18 anos.

**Atmosphere:** profundidade na calada da noite. O ambiente escuro, com a tocha do aluno projetando luz
e sombra, é o momento das conversas francas no toque de recolher e da exploração noturna. Isso contrasta
com a grandiosidade da ilha voadora e das regiões vistas do alto. A orquestra leve tem uma faixa por
período do dia.

**Emotional Register:**
- cansaço e pressão (a rotina escolar);
- pertencimento e afeto (a criatura, os NPCs);
- indignação (o tráfico e a destruição);
- maravilhamento (cada ecossistema novo);
- melancolia (a região que fecha para sempre).

---

## Story Structure

### Structure Type

**Kishōtenketsu + Episódico**

O arco do ano letivo segue os 4 tempos do Kishōtenketsu. Dentro dele, cada semana letiva é um episódio,
com aulas, missões e encontros de NPC. Os episódios se fecham em si mesmos e empurram o arco maior.

**Regra de calendário:** os beats da história caem em **dias fixos** do calendário, como o avanço da
ilha. Os horários das aulas continuam sorteados, e os beats nunca dependem deles. Não é mecânica nova:
são eventos de história agendados, convivendo com os eventos aleatórios que o GDD já prevê.

### Act Breakdown

| Tempo | Quando | Arco | Foco |
|---|---|---|---|
| **Ki** (introdução) | 1º quadrimestre, Região 1 | **Fase da rivalidade escolar** | Chegada do bolsista, ovo inicial, professores, rivalidade com os herdeiros ricos e cruéis |
| **Shō** (desenvolvimento) | 2º quadrimestre, Região 2 | **Torneio entre escolas** | Torneio obrigatório. Alunos vilões de escolas rivais se aliam aos rivais do 1º arco para sequestrar e contrabandear ovos raros |
| **Ten** (virada) | Passagem do 2º para o 3º quadrimestre | **A coroa por trás** | Descobre-se que o contrabando serve a uma **facção corrupta do exército de cavaleiros real**. As famílias dos rivais usam os filhos como fantoches para se manter no poder. Reenquadra o sonho dos pais e a ambição Militar |
| **Ketsu** (conclusão) | 3º quadrimestre, Região 3 | **Provas finais e união** | Provas finais vividas mais fora da escola: cidades em ruínas atacadas pelos contrabandistas. A escola se une para ajudar e intervir |

**v1.0: o 1º mês, dentro do Ki.** São cerca de 4 episódios semanais. Neles o bolsista chega, o ovo é
escolhido e chocado, o jogador conhece professores e NPCs, explora a primeira cidade, faz a Provação e
a rivalidade cresce. A v1.0 fecha com a **primeira luta importante contra os alunos vilanescos**. Nas
vésperas, ovos dos alunos começam a sumir, **inclusive um ovo que o jogador colocou na incubadora**.
Esse ovo é **recuperado na luta**, sem perda permanente, e a luta revela que são os rivais que estão
roubando os ovos.

---

## Story Beats

### Major Story Beats

**Ki: 1º mês (v1.0)**

1. **Embarque** (Semana 1, Dia 1). O bolsista se despede dos pais, que sonham com o filho cavaleiro
   montador real, e sobe à ilha-escola. O jogador escolhe a classe e a ambição do aluno.
2. **O ovo inicial** (Semana 1, Dia 1). O NPC de incubação apresenta os 4 ovos. O jogador escolhe um,
   e a chocagem começa.
3. **Primeira provocação** (Semana 1). Os herdeiros ricos zombam do bolsista e marcam território.
   A rivalidade nasce.
4. **Primeira aula** (Semana 1). O jogador conhece o primeiro professor cansado e sente o peso da cota
   semanal.
5. **O nascimento.** O ovo inicial nasce na hora da escolha, no Dia 1 (decisão de 2026-12-29), para o aluno
   ter criatura desde o começo. A cena de nascimento, com ilustração, toca no primeiro ovo que chocar na
   incubadora.
6. **Primeira saída** (Semana 2). O jogador compra o mapa e vai à cidadezinha. Conhece os comerciantes,
   o xamã e os NPCs de missão.
7. **O segundo ovo** (Semanas 2–3). Uma missão dada por Agatha Belvedere, cumprida na cidade, rende um
   ovo, que vai para a incubadora da escola. É este ovo que será roubado, não o inicial.
8. **Noite com um professor** (Semana 2, toque de recolher). É a primeira conversa franca, e o jogador
   vê o esgotamento por trás da escola de elite: pesquisa, mercado acadêmico e pressão militar.
9. **A Provação** (Semana 3). O xamã luta com a criatura alfa e fala de ecossistema e de cuidado. O tema
   aparece pela boca de alguém de fora da escola.
10. **Os sumiços** (Semana 4, dias fixos). Colegas relatam ovos desaparecidos. Depois o segundo ovo do
    jogador some da incubadora.
11. **Pistas** (Semana 4). NPCs da escola e da cidade ajudam a ligar os sumiços aos rivais.
12. **Confronto: cena final da v1.0** (fim da Semana 4). É a primeira luta importante contra os rivais.
    O ovo do jogador é recuperado e o roubo fica revelado. Um detalhe sutil, como um selo ou uma frase
    do tipo "não é pra nós", indica que alguém maior está por trás.

**Resto do ano**

13. **Fim do 1º quadrimestre** (Ki, fecho). Provas, avanço da ilha e despedida da Região 1, que fecha
    para sempre.
14. **Anúncio do torneio** (Shō). O torneio obrigatório entre escolas começa.
15. **A aliança** (Shō). Os rivais se juntam a alunos vilões das escolas rivais, e ovos raros são
    sequestrados durante o torneio.
16. **Clímax do torneio** (Shō, pico).
17. **A coroa por trás** (Ten). É revelada a facção corrupta do exército de cavaleiros real, e os rivais
    aparecem como fantoches das famílias. Para quem escolheu a ambição Militar, a cena pesa em dobro.
18. **Cidades em ruínas** (Ketsu). Os contrabandistas atacam a Região 3, e as provas finais acontecem
    fora da escola.
19. **A escola se une** (Ketsu, clímax do ano). Confronto final contra a facção. Cássio se redime e
    ajuda o protagonista, Liriel é derrotada depois de trair Cássio e Nyx foge (ver Characters).
20. **Fim do 1º ano** (resolução). O desfecho depende de qual dos 3 finais o jogador alcançou (ver
    Ending Structure). No Final Perfeito, o aluno passa de ano e, numa comemoração feliz, se prepara
    com os amigos para caçar os cultistas que restaram da facção do Serpentário e de Ofídia, enquanto
    os alunos pensam nos estágios futuros. O 2º ano, os estágios e a caçada são só gancho narrativo;
    pelo GDD, o jogo termina no fim do 1º ano.

### Beat Placement by Act

**Ki (introdução), 1º quadrimestre:** beats 1–13. A v1.0 vai do beat 1 ao 12.
**Shō (desenvolvimento), 2º quadrimestre:** beats 14–16.
**Ten (virada), passagem do 2º para o 3º quadrimestre:** beat 17.
**Ketsu (conclusão), 3º quadrimestre:** beats 18–20.

---

## Pacing and Flow

### Narrative Tempo

**Queima lenta.** O dia tem dois andamentos:
- **Manhã e tarde passam rápido:** aula, exploração e missão, com pouco texto e decisões ágeis.
- **A noite é lenta e cansativa.** O toque de recolher concentra as conversas longas, a introspecção e o
  peso da rotina. É ali que a história respira e aprofunda.

### Tension Curve

**Ondas.** Semanas calmas de rotina se alternam com semanas de beat, e a média sobe ao longo do ano. No
1º mês: a semana 1 apresenta o mundo, a semana 2 explora, a semana 3 traz o pico menor (a Provação) e a
semana 4 sobe até o confronto.

### Story Density

- **Obrigatório:** todo ponto importante de história, ou seja, cenas, cutscenes e momentos pontuais.
- **Opcional:** a amizade com os NPCs, as missões de grau e as missões da cidade. Elas aprofundam o
  elenco, mas não carregam o arco principal.
- **Densidade por período:** manhã e tarde leves, noite densa.

### Key Moments

**Highest tension:**
- v1.0: descobrir que os rivais estão roubando os ovos e lutar contra eles (beat 12).
- Jogo completo: o confronto final contra a facção (beat 19).

**Emotional climax:** os momentos em que o jogador se aprofunda na história dos NPCs, nas noites do toque
de recolher e na amizade.

**Resolution beat:** o fim do 1º ano, que muda conforme o final. No Final Perfeito, o aluno passa de
ano e se prepara com os amigos para caçar os cultistas do Serpentário, numa comemoração feliz.

---

## Characters

### Protagonista

#### O Aluno (nome definido pelo jogador)

**Description:** nome e aparência definidos pelo jogador. A raça é escolhida entre as 8 do SoH, com
bônus inspirados no SoH e adaptados ao ST. Como no SoH, a raça aumenta os atributos (os 8 atributos,
como Combate, Magia e Resistência). [no GDD v1.1] A roupa segue a classe.
Protagonista sem voz: a personalidade aparece só nas respostas que o jogador escolhe.

**Background:** filho de uma família pobre e comum. Entrou na School Tamers por bolsa. Os pais sonham
com o filho cavaleiro montador real.

**Motivation:** a ambição escolhida (maior domador, militar ou estudante comum) e o laço com a criatura
criada desde o ovo.

**Strengths:** a determinação de quem conhece trabalho duro, a empatia com as criaturas e o olhar de fora
sobre o luxo da escola.

**Flaws:** a insegurança de bolsista, o medo de perder a bolsa (as advertências pesam mais) e o orgulho
de não pedir ajuda.

**Conflicts:**
- Internal: o sonho dos pais contra o próprio caminho; pertencer a um lugar que não foi feito para ele.
- External: os herdeiros rivais, a rotina que esgota e a facção da cavalaria real.

---

### Antagonistas

#### Comandante Elias Rocha, na verdade Ezequiel Asclepon (vilão principal)

**Description:** Humano. Comandante da cavalaria real, celebrado como o plebeu que subiu por mérito.
É calmo, carismático e paciente, um homem que fala baixo e é ouvido. É exatamente o herói que os pais do
protagonista admiram.

**Background:** é o último herdeiro da **Casa Asclepon**, a 13ª casa, do **Serpentário**. O clã cultuava
**Ofídia, a Serpente do Fim**, uma divindade bestial da morte chamada também de "o Fim". As 12 casas
temeram o clã, o destruíram e apagaram o 13º signo da história. Ofídia, sem fiéis, caiu em dormência
(nível 0 de crença, pela regra da Fé viva do SoH). Ezequiel sobreviveu ainda criança, trocou de nome e
subiu na cavalaria como "ninguém".

**Goals:** fazer Ofídia renascer como uma criatura-divindade e, com ela, ceifar o mundo, a começar pelas
12 casas. Ninguém sabe da vingança.

**Methods:** chocar o Ovo de Ofídia alimentando-o com o sangue extraído de ovos de criaturas raras. Ele
usa a facção corrupta, a ganância das 12 casas (que financiam, sem saber, a própria ruína) e os filhos
delas como fantoches na School Tamers.

**Relationship to Protagonist:** é a figura que o jogador é levado a admirar, sobretudo com a ambição
Militar. No Ten, o ídolo cai.

**Sympathetic Elements:** é a vítima de um genocídio que a história apagou. A vingança dele tem raiz
real. O erro está em querer ceifar o mundo inteiro.

#### Ofídia, a Serpente do Fim (a divindade)

- É a divindade bestial da morte, também chamada de **o Fim**.
- As linhagens "do Fim" que existem no jogo trazem um traço da essência dela, adormecido no sangue. São
  elas o **Dragão do Fim**, o **Rei do Fim** e o fenômeno do **Portal do Fim**.
- Para Ezequiel, ovos dessas linhagens são os mais valiosos. Se o jogador escolheu o Dragão do Fim como
  ovo inicial, a própria criatura dele vira alvo cobiçado no Shō e no Ketsu. A ameaça é só narrativa:
  não há perda nem regra nova.
- O Prof. Arcturus, de História, é quem sabe que "Fim" já foi o nome de uma deusa.

#### Os Quatro Ceifeiros (capangas principais)

| Nome | Raça | Função | Traço |
|---|---|---|---|
| **Brakka Ferrolho** | Anão Safira | Guarda das jaulas | Brutamontes leal, trata criatura como carga |
| **Selene Nox** | Centaura | Rastreadora de ovos raros | Fria e precisa. É a sombra que se vê no beat 12 |
| **Dr. Varis Quill** | Gnomo | Alquimista da extração de sangue | Cientista sem freio, aparelhos de éter e engrenagens. É a crítica à pesquisa sem ética |
| **Kael Garra-Cinza** | Humano | Ex-cavaleiro desonrado, executor | Domina as criaturas escravizadas pelo medo |

#### Os três herdeiros

| Nome | Raça | Casa (signo sombrio) | Personalidade | Fim |
|---|---|---|---|---|
| **Cássio Valmont** (líder) | Humano | Valmont, Leão | Carismático, arrogante, competitivo. Fantoche do pai | **Redenção**: ajuda o protagonista e vira amigo. Torna-se o Leão luminoso |
| **Liriel Aster** | Elfa Cinza | Aster, Capricórnio | Fria, estrategista, ambiciosa. É "a menor entre os grandes" | **Queda**: trai Cássio por ganância e é derrotada no final |
| **Nyx Corvane** | Humana Semi-Vampira | Corvane, Escorpião | Silenciosa, irônica, coleciona segredos | **Fuga**: gancho para os próximos jogos |

---

### As 12 Casas Nobres (lado sombrio dos signos)

| Signo | Casa | Vício |
|---|---|---|
| Áries | Brasarde | Violência impulsiva, sede de guerra |
| Touro | Ourival | Avareza, posse |
| Gêmeos | Duplessi | Duplicidade, mentira |
| Câncer | Marend | Clã fechado, rancor, chantagem |
| Leão | **Valmont** | Arrogância, vaidade (Cássio) |
| Virgem | Alvescura | Perfeccionismo cruel, controle |
| Libra | **Belvedere** | Aparência, superficialidade, política de salão (Agatha) |
| Escorpião | **Corvane** | Segredo, vingança (Nyx) |
| Sagitário | Arqueval | Fanatismo, excesso |
| Capricórnio | **Aster** | Ambição fria (Liriel) |
| Aquário | Ventris | Desprezo pelos comuns |
| Peixes | Nereu | Ilusão, escapismo, vícios |
| ~~Serpentário~~ | ~~Asclepon~~ | Destruída e apagada da história |

---

### Supporting Characters: os 12 NPCs principais (lado luminoso dos signos)

#### Diretor Aurélio Montclair (Câncer: proteção, lar)
**Role:** diretor da School Tamers. Humano, ex-cavaleiro montador real e lenda de guerras
impressionantes, hoje aposentado.
**Personality:** severo à primeira vista e paternal no fundo. Vê a ilha como casa e os alunos como
família.
**Function:** é a autoridade da escola e a ponte com o exército. Lutou ao lado de "Elias Rocha" e confia
nele, e essa confiança é a ferida do Ten.
**Key Moments:** o discurso de boas-vindas no embarque (beat 1) e a quebra da confiança no Ten (beat 17).

#### Madre Tessália Ceres (Touro: paciência, cuidado) — NPC de incubação
**Role:** Elfa Branca anciã, ex-domadora lendária e sacerdotisa da **Vida**. Entrou na escola por
amizade com o diretor.
**Personality:** lenta, terna e teimosa. Fala com os ovos e diz que eles escutam.
**Function:** apresenta os ovos iniciais e cuida das incubadoras. A amizade com ela dá acesso às
incubadoras (sistema do GDD). É a voz principal do tema do cuidado.
**Key Moments:** a escolha do ovo inicial (beat 2), o nascimento (beat 5) e os sumiços na incubadora
dela (beat 10).

#### Teo Malaquias (Gêmeos: comunicação, versatilidade) — comerciante da escola
**Role:** Humano Tiefling, aluno que trabalha na loja da escola para pagar a própria bolsa.
**Personality:** tem lábia, vive inventando um esquema e está sempre sorrindo por cima do aperto.
Carrega dívidas e uma família problemática.
**Function:** é o espelho do protagonista, outro bolsista. É a crítica ao mercado acadêmico: estudar
custa caro até para quem "ganhou" a vaga.
**Key Moments:** a primeira compra do mapa (beat 6). Fica tentado pelo dinheiro sujo e resiste (arco).

#### Agatha Belvedere (Libra: justiça, harmonia, charme)
**Role:** aluna ruiva de olhos azuis, herdeira da Casa Belvedere, uma das 12.
**Personality:** simpática, sociável e justa. Odeia a política de aparências da família.
**Function:** dá a missão que rende o segundo ovo (beat 7). Se apaixona pelo protagonista, num romance
ligado à amizade 1–7 e dentro da faixa etária. É a prova de que nobreza não é destino.
**Key Moments:** a missão do segundo ovo (beat 7); o ovo dela também some (beat 10); rompe com a família
no Ten.

#### Guto "Bolacha" Pedreira (Áries: coragem, iniciativa) — colega briguento
**Role:** Anão Rubi, colega de dormitório.
**Personality:** tem cara de bolacha e adora comer bolachas. Esquentado, briga primeiro e pergunta
depois, mas é leal até o osso.
**Function:** é o alívio cômico e o braço forte. Defende o protagonista dos herdeiros.
**Key Moments:** a primeira provocação (beat 3), quando quase sai no soco com Cássio, e o confronto
(beat 12).

#### Ícaro Penna (Virgem: análise, dedicação) — colega nerd
**Role:** Corven magricela, colega de dormitório.
**Personality:** estudioso, metódico e ansioso. Tem muita dificuldade com criaturas, mas é um músico
excelente.
**Function:** é o cérebro do grupo, que monta as pistas (beat 11). Representa quem não se encaixa no
ideal da escola. O arco dele é aprender a se conectar com uma criatura pela música.
**Key Moments:** as pistas (beat 11) e as noites de música no toque de recolher.

#### Xamã Tobias Brisamar (Sagitário: aventura, alegria) — xamã da 1ª cidade
**Role:** Tritão, xamã da cidadezinha da Região 1, devoto do **Mar**.
**Personality:** alegre, aventureiro e brincalhão. Fala como o mar: ora brisa, ora ressaca.
**Function:** conduz a Provação. Fala de ecossistema e de cuidado de fora da escola. Sua criatura alfa
é um tubarão [o bestiário fica para depois].
**Key Moments:** a Provação (beat 9).

#### Profa. Shaula (Escorpião: profundidade, busca da verdade) — Investigação
**Role:** Humana, ex-investigadora da guarda.
**Personality:** intensa, desconfiada e direta. Lê pessoas como quem lê pegadas.
**Function:** ensina a investigar e guia, sem dizer, o caminho das pistas (beat 11). No Shō, começa a
desconfiar da cavalaria.

#### Prof. Dabih (Capricórnio: disciplina, responsabilidade) — Tática Militar
**Role:** Licantropo, veterano que serviu sob o diretor. A maldição veio da guerra.
**Personality:** rígido, sóbrio e cansado. Ensina guerra para que os alunos aprendam a evitá-la.
**Function:** é a crítica interna ao militarismo, com peso extra para quem escolheu a ambição Militar.

#### Prof. Sadalsuud, "Sadal" (Aquário: humanismo, inovação) — Ciências Naturais
**Role:** Orc da Floresta, ecólogo pesquisador.
**Personality:** brilhante e esgotado, com mais olheiras que horas de sono. Vive brigando por verba e
publicações.
**Function:** é o **professor cansado** da noite do beat 8. É a crítica ao mercado acadêmico e à
destruição dos ecossistemas.

#### Irmã Marina Lume (Peixes: empatia, imaginação) — monitora do toque de recolher
**Role:** Fada da Maré, monitora dos dormitórios.
**Personality:** ouvinte, sonhadora, de voz baixa. É a guardiã da noite.
**Function:** é o rosto do toque de recolher, o ponto de respiro emocional do ritmo. Sabe de tudo o que
se sussurra à noite.

#### Cássio Valmont (Leão luminoso, depois da redenção)
Ver Antagonistas. A partir do Ketsu, ele é generosidade e liderança.

#### Atitudes dos 12 NPCs principais (afinidades e aversões de amizade)

Esta tabela alimenta a regra de pontos de amizade do GDD (M3). Ao chegar ao nível 5 com um NPC, a
aversão de raça dele desaparece: é o preconceito superado.

| NPC | Raça: afinidade | Raça: aversão | Ambição: afinidade | Ambição: aversão | Por quê |
|---|---|---|---|---|---|
| Diretor Montclair | — | — | Militar | — | Ex-cavaleiro, protege todos por igual |
| Madre Tessália | Fada | — | Maior domador | Militar | Domadora lendária que viu guerras demais |
| Teo Malaquias | Amaldiçoado | — | Estudante comum | — | Também sofre preconceito; se identifica com quem só quer estudar |
| Agatha Belvedere | — | — | Maior domador | — | Rejeita o preconceito da família; admira ambição de verdade |
| Guto "Bolacha" | Anão, Orc | Elfo | Militar | — | Gosta de força; velha rixa anã com elfos |
| Ícaro Penna | Fada, Semi-Criatura | Orc | Estudante comum | Militar | Músico e ansioso; tem medo de brutamontes e de guerra |
| Xamã Tobias | Semi-Criatura | — | Maior domador | — | Tritão aventureiro, ama quem sonha alto |
| Profa. Shaula | — | Amaldiçoado | Militar | — | Ex-guarda: valoriza ordem e desconfia dos "malditos" |
| Prof. Dabih | Amaldiçoado | — | Estudante comum | Militar | Licantropo marcado pela guerra |
| Prof. Sadal | Orc, Fada | — | — | Maior domador | Ecólogo que despreza a corrida por fama |
| Irmã Marina | — | — | — | — | Acolhe todos sem distinção |
| Cássio Valmont | Humano | Goblinoide, Semi-Criatura, Amaldiçoado | Militar | Estudante comum | Nobre preconceituoso. **A amizade só abre depois do beat 12**, a derrota que o faz respeitar o protagonista |

**Balanço:**
- **Ambição Militar:** 4 NPCs têm afinidade e 3 têm aversão. É a ambição mais polarizadora, de propósito.
- **Maior domador:** 3 afinidades e 1 aversão.
- **Estudante comum:** 3 afinidades e 1 aversão.
- **Raça humana:** nenhuma aversão, porque é a raça "padrão" do reino. Só Cássio tem afinidade com ela.

---

### Os 20 professores (um por disciplina, nomes de estrelas)

| Grupo | Disciplina | Professor(a) | Raça | Traço |
|---|---|---|---|---|
| Manuais | Medicina | Profa. Spica | Humana | Calma, curandeira de campo |
| | Alquimia | Prof. Antares | Anão Rubi | Explosivo, laboratório de engrenagens |
| | Ferraria | Prof. Aldebaran | Anão Esmeralda | Mãos de forja, poucas palavras |
| | Engenharia | Profa. Capella | Gnoma | Inventora de autômatos a éter |
| Comunicativas | Linguística | Prof. Deneb | Tritão | Poliglota, fala por provérbios |
| | Investigação | **Profa. Shaula** | Humana | ★ NPC principal (Escorpião) |
| | Psicologia | Profa. Mira | Fada dos Ventos | Gentil, faz perguntas incômodas |
| | Política | Prof. Regulus | Humano | Ex-diplomata cínico |
| Espirituais | Magia Arcana | Profa. Vega | Elfa Branca | Brilhante e exigente |
| | Teologia | Prof. Achernar | Corven | Explica a Fé viva |
| | Espiritualidade | Profa. Alcyone | Revenant | Serena, já voltou da morte |
| | Ocultismo | Prof. Algol | Humano Tiefling | Mal compreendido, gentil |
| Estudo | Geografia | Profa. Polaris | Centaura | Conhece o continente de cor |
| | História | Prof. Arcturus | Anão Safira | Guardião da memória. Sabe que "Fim" já foi o nome de uma deusa (gancho) |
| | Artes & Literatura | Profa. Electra | Fada da Floresta | Mentora musical de Ícaro |
| | Ciências Naturais | **Prof. Sadal** | Orc da Floresta | ★ NPC principal (Aquário) |
| Estratégicas | Sobrevivência | Profa. Bellatrix | Orc do Deserto | Prática, sarcástica |
| | Navegação | Prof. Canopus | Humano | Piloto da ilha voadora |
| | Tática Militar | **Prof. Dabih** | Licantropo | ★ NPC principal (Capricórnio) |
| | Tradições Marciais | Prof. Rigel | Elfo Negro | Mestre de duelos |

Na v1.0 aparecem com fala e cena os 3 professores principais, mais os da grade sorteada do mês.

### Os pais

Aparecem só no embarque, onde entregam um bilhete e 3 Pães caseiros. Depois mandam **uma carta todo fim
de mês**, com dinheiro (25% da mesada) e com notícias de quanto sentem saudade. Nas cartas dos meses
pares, perguntam se o filho precisa de algo, e o jogador pode **pedir 1 item grátis**: Pão caseiro,
Torta da mamãe ou Chá de ervas da vó, ou então um Adorno entalhado ou um Ninho de palha trançada feitos
pelo pai. O item chega junto com a carta seguinte (detalhes no GDD, Economy).
As cartas são uma fonte nova de moedas e itens, além da mesada da escola [no GDD v1.1].

---

## Character Arcs

### O Aluno
**Starting State:** bolsista inseguro, com o sonho dos pais nas costas.
**Transformation Moments:** o nascimento da criatura; o roubo do ovo; a queda do ídolo Elias Rocha.
**Ending State:** um domador que entende que força serve para cuidar. A forma final varia com a
ambição (domador, militar ou estudante).
**Lessons Learned:** vidas não são ferramentas, e mérito não se herda.

### Cássio Valmont: redenção
**Starting State:** um fantoche arrogante. **Transformation:** a derrota no beat 12, a descoberta do
uso que a família faz dele e a traição de Liriel. **Ending State:** amigo e aliado, o Leão luminoso.

### Liriel Aster: queda
**Starting State:** uma estrategista ambiciosa. **Transformation:** a oferta direta da facção.
**Ending State:** traidora derrotada.

### Nyx Corvane: fuga (arco plano)
Não muda, só se revela aos poucos. Foge com segredos e, talvez, com ovos. É o gancho.

### Agatha Belvedere: positivo
**Starting State:** a filha perfeita da Casa Belvedere. **Transformation:** o roubo do próprio ovo e o
Ten. **Ending State:** rompe com a política da família e escolhe o protagonista e a justiça.

### Teo Malaquias: tentação resistida
**Starting State:** endividado e cheio de esquemas. **Transformation:** a facção oferece quitar as
dívidas em troca de informação. **Ending State:** recusa, ou confessa a tempo.

### Prof. Sadal: positivo
**Starting State:** esgotado, descrente da academia. **Transformation:** ver os alunos lutarem pelos
ecossistemas. **Ending State:** reencontra o propósito e lidera a ajuda às cidades no Ketsu.

### Diretor Montclair: trágico
**Starting State:** confia cegamente no velho companheiro de guerra. **Transformation:** o Ten.
**Ending State:** une a escola contra o próprio exército que serviu.

### Ícaro e Guto: pequenos arcos
Ícaro se conecta com uma criatura pela música. Guto aprende a lutar com a cabeça, não só com os punhos.

---

## World Building

### World Overview

**Setting:** o continente de **Ànima**, o primeiro de uma série (1 continente por jogo). Tem várias
cidades, vilas e monumentos exploráveis. Todos os nomes de lugar são italianos e inspirados em
sentimentos.

**Reino:** **Reino da Serenissima**, inspirado em "La Serenissima", o título histórico da República de
Veneza. É governado pela coroa, sustentado pelas **12 Casas** nobres e defendido pela **cavalaria real**
de montadores de criaturas.

**World Type:** fantasia com steampunk médio. Vapor e Éter fazem parte do cotidiano: dirigíveis,
engenhocas a vapor e aparelhos que canalizam Éter convivem com criaturas e com a Fé viva.

**World Rules:**
- **Magia:** manipulação do Éter (SoH).
- **Fé viva:** as divindades nascem da crença coletiva, enfraquecem quando esquecidas e podem ser
  seladas.
- **Lei das criaturas:** o tráfico de criaturas é **extremamente proibido**. A criatura de um domador
  pertence a ele e é protegida pelo mundo todo.
- **Formação de domador:** a formação acadêmica dura 3 anos. Ao se formar, o domador pode levar
  consigo até 3 criaturas. O jogo cobre o 1º ano.

**Atmosphere:** a profundidade das noites na ilha contra a grandiosidade de um continente visto do alto.
É um mundo que já sobreviveu a dois fins e tem medo de um terceiro.

**Unique Elements:** uma escola carregada por um dragão colossal; um reino cujas 12 casas apagaram uma
13ª; deuses que podem ser mortos, selados ou renascer.

---

### History and Backstory

**Timeline Overview:**

| Quando | Evento |
|---|---|
| Era antiga | As criaturas dominam o mundo e obliteram qualquer forma de vida. Deuses vivos caminham entre elas |
| ~100 anos atrás | **1ª Grande Guerra.** Os mortais começam a domar criaturas menores e enfrentam deuses vivos pela liberdade e pela paz. Tudo é orquestrado por **Star, o Primeiro Deicida**, um demônio devorador de deuses: milhões de criaturas morrem e deuses caem. No fim, todos se unem e destroem Star |
| Pós-1ª guerra | **13 casas** patronas fundam a School Tamers para criar um ambiente profissional de magia e domadores. O 1º diretor é **Matteo Umile**, um plebeu herói da guerra que domou **Zéfiro, o Dragão do Vento** |
| ~30 anos atrás | **2ª Grande Guerra.** **Archas, o Segundo Deicida**, é manipulado pela herança traiçoeira de um culto de Star, que lhe promete poder e o mundo. É uma guerra mundial de domadores e belicistas para detê-lo enquanto o culto tenta reviver Star. Aurélio Montclair e "Elias Rocha" lutam nela |
| Durante a 2ª guerra | As 12 casas acusam a Casa Asclepon (Serpentário), guardiã do selo de Ofídia, de ser herdeira do culto de Star. A acusação é falsa. O clã é exterminado e o 13º signo é apagado da história e da fundação da escola. Ezequiel, ainda criança, sobrevive. A vingança dele cumpre exatamente o medo das 12 casas |
| Hoje | O bolsista embarca na ilha |

**Major Events:** as duas Grandes Guerras, a fundação da School Tamers pelas 13 casas e o extermínio do
Serpentário.

**Legends and Myths:**
- Divindades mortas podem renascer no mundo como **espíritos ou criaturas**. Um mortal pode ter a chance
  de encontrar um deus renascido e se aliar a ele.
- Alguns **deuses antigos foram selados** pelo bem do mundo, e há pessoas cruéis por todo o mundo
  procurando revivê-los. O mais temido é a **Divindade do Fim**, Ofídia.
- **A profecia:** "um mortal se aliará a um Deus bom e sua vida será ceifada, transformando a criatura
  em um monstro diabólico movido a raiva." A profecia **não** se refere ao protagonista deste jogo: ele
  não é o escolhido. Fica como gancho para os próximos jogos.
- As linhagens "do Fim" (Dragão do Fim, Rei do Fim, Portal do Fim) carregam um traço adormecido de
  Ofídia.

**Hidden Secrets:**
- A School Tamers teve 13 fundadores, não 12.
- O Serpentário era inocente.
- "Elias Rocha" é Ezequiel Asclepon.
- O culto de Star ainda existe? (gancho para os próximos jogos)

---

### Factions and Organizations

#### A Coroa e as 12 Casas
**Purpose:** governar a Serenissima.
**Leadership:** a família real e os patriarcas das 12 casas.
**Goals:** manter o poder.
**Methods:** política, dinheiro, patronato da escola.
**Relationships:** sustentam a cavalaria real e financiam a School Tamers.
**Story Role:** a nobreza que apodrece por dentro e usa os próprios filhos como fantoches.

#### A Cavalaria Real
**Purpose:** defender o reino com montadores de criaturas.
**Leadership:** a coroa e os comandantes.
**Relationships:** serve à coroa. Abriga, sem saber, a facção de Asclepon.
**Story Role:** é o sonho dos pais do protagonista. É a instituição que não é toda corrupta.

#### A Facção de Asclepon (dentro da cavalaria)
**Leadership:** "Comandante Elias Rocha" e os Quatro Ceifeiros.
**Goals:** o renascimento de Ofídia.
**Methods:** tráfico de ovos raros e extração de sangue.
**Relationships:** usa as 12 casas e os filhos delas.
**Story Role:** o antagonista do ano.

#### A School Tamers
**Purpose:** formar domadores e magos. É a escola mais rica e a única que viaja.
**Leadership:** Diretor Montclair.
**Relationships:** patronato das 12 casas, rivalidade com as 7 escolas.
**Story Role:** é o lar. No Ketsu, é a força que se une.

#### As 7 escolas rivais (participantes do Torneio, no Shō)

| Escola | Inspiração | Identidade |
|---|---|---|
| **Accademia delle Sette Virtù** | As 7 virtudes opostas aos pecados | Disciplina moral e rígida, polida até demais |
| **Accademia dei Sette Peccati** | Os 7 pecados | De onde saem os **alunos vilões** aliados dos herdeiros |
| **Collegio dei Dieci Precetti** | Os 10 mandamentos | Regras absolutas, hierarquia e obediência |
| **Istituto degli Arcani** | As cartas de tarô | Destino, sorte e leitura; cada aluno é um "arcano" |
| **Scuola dei Quattro Elementi** | As 4 forças dos elementos | Especialistas elementais |
| **Politecnico dell'Ingegno** | Tecnologia | Vapor, Éter e autômatos; domar como engenharia |
| **Scuola della Volontà** | Só a vontade | Simples e pobre, movida a garra. É a irmã humilde da School Tamers |

---

### Key Locations

#### A Ilha-Escola: Isola della Meraviglia (meraviglia = maravilhamento)
**Description:** é carregada nas costas de **Zéfiro, o Dragão do Vento**, uma criatura colossal. Quando
ele se cansa, motores a vapor e magia de Éter assumem.
**Narrative Significance:** é o lar, o hub seguro do GDD e o símbolo de "horizontes".
**Atmosphere:** de dia, maravilhamento; de noite, profundidade e cansaço.
**Key Events:** o embarque, o ovo inicial, o nascimento, as noites do toque de recolher e os sumiços.
**Inhabitants:** os alunos, os 20 professores, o diretor, Madre Tessália, Teo e Irmã Marina.
**Spaces:**
- incubadoras (Madre Tessália);
- estábulo;
- loja (Teo);
- cantina;
- dormitórios (Irmã Marina);
- salas de aula personalizadas, uma por professor;
- arenas de treino;
- pátio;
- biblioteca;
- sala dos professores;
- direção;
- **observatório**, o coração do tema das estrelas.

#### Região 1 (1º quadrimestre)

Tem 2 ecossistemas, cada um com 16 espécies, uma cidadezinha e um xamã [no GDD v1.1]. Na v1.0 só
o litoral está disponível.

**Litoral e praia: Vila Allegria** (allegria = alegria). Faz parte da v1.0.
- **Description:** cidade praiana.
- **Inhabitants:** o Xamã Tobias Brisamar, devoto do Mar, com o tubarão alfa.
- **Atmosphere:** alegre, ensolarada.
- **Key Events:** a primeira saída (beat 6), a missão de Agatha (beat 7) e a Provação (beat 9).

**Planície e cânion: Vila Pazienza** (pazienza = paciência). Abre depois do 1º mês.
- **Description:** planície arborizada, com arbustos rasteiros e riozinhos de água doce, cortada por um
  cânion onde o mar deságua.
- **Theme:** as vinhas.
- **Inhabitants:** o **Xamã Lorenzo Vitigno**, Anão Esmeralda, devoto da **Terra**. É calmo,
  contemplativo e paciente como a videira. A criatura alfa dele é um **golem de madeira**.

#### Região 2 (2º quadrimestre)
- **Vulcão: Città d'Ardore** (ardore = ardor, paixão). É a sede do Torneio entre escolas.
- **Savana: Vila Speranza** (speranza = esperança).

#### Região 3 (3º quadrimestre)
- **Deserto: Vila Solitudine** (solitudine = solidão).
- **Ilhas voadoras: Rovine di Rimpianto** (rimpianto = remorso). São as cidades em ruínas atacadas pelos
  contrabandistas no Ketsu.

#### A capital: Vanagloria (vanagloria = vaidade)
É a sede da coroa e das 12 casas. Fica fora dos mapas jogáveis do 1º jogo.

---

## Dialogue Framework

### Dialogue Style

**Overall Voice:** casual e direta entre alunos, formal com professores e nobres; a diferença de classe
aparece na fala. Moderno leve com sabor do mundo: palavras italianas em nomes, saudações e expressões
(como "Allora", "Coraggio", "Mamma mia"), e jargão de domador.

**Style Elements:**
- Formality: casual entre alunos; formal com professores, nobres e cavalaria.
- Period: moderno leve, com toques italianos e de domador.
- Verbosity: concisa de manhã e à tarde; mais longa e introspectiva à noite.
- Humor: sério com respiros. Guto e Teo são o alívio cômico.
- Profanity: nenhuma ou muito leve (12 a 18 anos).

**Character Voice Distinctions** (falas-exemplo de tom, não falas finais):

| Personagem | Jeito de falar | Fala-exemplo |
|---|---|---|
| **Diretor Montclair** | Pausado, frases curtas, metáforas de cavalaria | "Nesta ilha ninguém monta sozinho. Nem eu, nem Zéfiro, nem você." |
| **Madre Tessália** | Fala com os ovos antes de falar com as pessoas | "Shh, piccolo... ele veio te buscar. Diga oi pro seu domador." |
| **Teo Malaquias** | Vendedor, sempre puxa uma oferta e esconde o aperto com piada | "Mapa da Allegria, dez moedas. Pra bolsista, nove... e um favor que eu cobro depois." |
| **Agatha Belvedere** | Gentil, educada, ironia fina com a própria família | "Minha mãe diz que um Belvedere nunca suja as mãos. Ela nunca chocou um ovo." |
| **Guto "Bolacha"** | Explosivo, gírias, sempre de boca cheia | "Encosta no meu amigo de novo e essa bolacha vai ser a tua cara!" |
| **Ícaro Penna** | Nervoso, preciso, metáforas musicais | "Ela não me obedece... talvez eu só esteja no tom errado." |
| **Xamã Tobias** | Metáforas do mar, risada fácil, vira ressaca no combate | "O mar não odeia o tubarão, ragazzo. Ele só pede respeito. Vamos ver se você sabe pedir!" |
| **Profa. Shaula** | Seca, perguntas como interrogatório | "Você não viu nada. Ótimo. Agora me diga o que você *não* viu." |
| **Prof. Dabih** | Rígido, voz de veterano, ironia amarga | "Ensino guerra pra que vocês reconheçam uma antes que ela comece." |
| **Prof. Sadal** | Cansado, sincero demais tarde da noite | "Escrevi trezentas páginas sobre um rio que já secou. Me pagaram pela página, não pelo rio." |
| **Irmã Marina** | Voz baixa, perguntas que acolhem | "A noite não pesa menos se você fingir que ela não pesa. Senta um pouco." |
| **Cássio Valmont** | Arrogante, chama o protagonista de "bolsista"; na redenção, de nome | "Volta pro teu campo, bolsista. A ilha não é lugar pra quem paga em parcelas." |
| **Liriel Aster** | Educada demais, cada elogio é uma faca | "Que adorável. Você realmente acredita que esforço basta." |
| **Nyx Corvane** | Responde com perguntas, nunca afirma | "E se o ovo nunca foi seu? Quem decide de quem é uma vida?" |
| **"Cmdte. Elias Rocha"** | Calmo, inspirador, retórica de mérito; no Ten, a mesma calma vira ameaça | "Eu também vim do nada. O mundo só respeita quem se recusa a ser esquecido." |
| **Dr. Varis Quill** | Entusiasmo científico sem moral | "Fascinante! O sangue dos do Fim brilha. Brilha, garoto!" |

---

### Key Conversations

#### O discurso do embarque
**Participants:** Diretor Montclair, alunos. **When:** beat 1. **Topic:** a ilha, Zéfiro, os horizontes.
**Purpose:** apresentar o lar e a promessa da escola. **Tone:** solene e acolhedor.

#### A escolha do ovo
**Participants:** Madre Tessália, protagonista. **When:** beat 2. **Topic:** os 4 ovos e o que é cuidar.
**Purpose:** iniciar o laço e o tema do cuidado. **Tone:** terno.

#### A provocação
**Participants:** Cássio, Liriel, Nyx, protagonista, Guto. **When:** beat 3. **Topic:** "bolsista".
**Purpose:** fazer a rivalidade nascer e a diferença de classe aparecer. **Tone:** tenso, humilhante.

#### A noite com o Prof. Sadal
**Participants:** Sadal, protagonista. **When:** beat 8, no toque de recolher. **Topic:** o esgotamento
da pesquisa e os ecossistemas que morrem. **Purpose:** a primeira crítica ao mercado acadêmico.
**Tone:** melancólico, honesto.

#### O pós-Provação
**Participants:** Xamã Tobias, protagonista. **When:** beat 9. **Topic:** o tubarão alfa, o respeito ao
mar e ao ecossistema. **Purpose:** o tema do cuidado vindo de fora da escola. **Tone:** alegre que vira
reflexivo.

#### A confissão de Agatha
**Participants:** Agatha, protagonista. **When:** semanas 2–4, numa noite. **Topic:** a Casa Belvedere,
a política de aparências. **Purpose:** humanizar a nobreza e semear o romance. **Tone:** íntimo.

#### A revelação no confronto
**Participants:** os três herdeiros, protagonista, Guto, Ícaro, Agatha. **When:** beat 12, a cena final
da v1.0. **Topic:** os ovos roubados e o "não é pra nós". **Purpose:** o clímax da v1.0 e o gancho.
**Tone:** máxima tensão, que vira inquietação.

---

### Branching Dialogue System

**System Type:** respostas escolhidas pelo jogador, com protagonista sem voz. Os galhos convergem.

**Branch Triggers:**
- a **ambição** do aluno (domador, militar ou estudante): algumas falas por cena-chave;
- a **raça** do aluno: reações de NPCs, com preconceito ou simpatia;
- as **respostas que agradam ou desagradam** cada NPC;
- a **classe não muda falas**.

**Branch Scope:**
- Total branches: 3 ambições × reações por raça, sempre convergentes.
- **Acontecimentos não mudam por diálogo.** A história do Kishōtenketsu é fixa e todos os galhos
  convergem.
- Unique content: só falas pontuais e reações. Nenhuma cena inteira é exclusiva de um galho.

**Consequence System:**
- **Amizade (1–7):** as respostas rendem pontos, modificados pela ambição e pela raça [no GDD v1.1].
  Alguns NPCs têm preconceito contra certas raças ou ambições e sobem mais devagar; outros simpatizam
  e sobem mais rápido. Normalmente cada conversa oferece 3 respostas: negativa, neutra e positiva.

  | Situação do aluno diante do NPC | Negativa | Neutra | Positiva |
  |---|---|---|---|
  | Sem afinidade nem aversão (base) | −1 | 0 | +1 |
  | 1 fator de aversão (raça **ou** ambição) | −2 | −1 | +1 |
  | 1 fator de afinidade (raça **ou** ambição) | −1 | +1 | +2 |
  | 2 fatores de aversão (raça **e** ambição) | −4 | −2 | +1 |
  | 2 fatores de afinidade (raça **e** ambição) | −1 | +2 | +4 |

  Exemplo: o aluno escolheu a ambição Militar e conversa com alguém que odeia cavaleiros, então vale a
  linha de 1 fator de aversão. [ASSUMPTION: 1 fator de aversão e 1 de afinidade juntos se anulam e
  voltam à linha base.]
- **Finais variáveis** [no GDD v1.1], só no jogo completo. São 3 finais:
  - **Final Perfeito:** amizade máxima (7) com **todos os 12 NPCs principais** e **todas as Provações**
    concluídas. O aluno passa de ano e, numa comemoração feliz, se prepara com os amigos para caçar os
    cultistas que restaram da facção do Serpentário e de Ofídia.
  - **Final da Transferência:** o jogador completou **só** as Provações **ou só** as amizades. Ele perde
    a bolsa e é transferido para outra escola.
  - **Final Trágico:** o jogador falhou nas **duas** coisas. O personagem morre.
- **v1.0:** termina na cena fixa do beat 12, sem variação.

---

## Environmental Storytelling

### Visual Storytelling

**Set Dressing:**
- **Luxo contra aperto:** o salão nobre e as alas das casas, em contraste com o dormitório dos bolsistas
  e a loja apertada do Teo.
- **Monumentos às duas Grandes Guerras** nas vilas, além de uma estátua de Matteo Umile e Zéfiro no
  pátio.

**Environmental Details:**
- **12 brasões** das casas espalhados pela escola.
- **O 13º espaço vazio ou raspado** no vitral da fundação ou no portão. É o segredo do Serpentário à
  vista de todos.
- **A incubadora vazia e arrombada** no beat 10.
- A sombra de Selene Nox, que se vê no beat 12.

**Visual Symbolism:**
- **Estrelas e constelações:** no observatório, nas salas dos professores de nome estelar e nos 12 signos.
- **A serpente:** escondida em detalhes. Na cena final da v1.0 aparece o gancho do selo, mais forte.

**Color and Lighting:**
- **Manhã:** clara e saturada.
- **Tarde:** dourada.
- **Noite:** escura com a tocha, fria e azulada.
- **Confronto (beat 12):** tons de vermelho.

**Character Design Details:**
- Os herdeiros usam as cores e o brasão das suas casas.
- Os bolsistas usam uniforme simples.
- "Elias Rocha" usa uniforme sem nenhum brasão, como "ninguém".

---

### Audio Storytelling

**Ambient Design:**
- **Na ilha:** o vento e as asas de Zéfiro sempre ao fundo, com motores a vapor quando ele descansa.
- **Na Vila Allegria:** ondas e gaivotas.

**Music Integration:**
- **Faixas por período** (do GDD): manhã ágil, tarde leve e noite lenta e pesada, casando com o ritmo.
- **Tema de Ofídia, a Serpente do Fim:** um motivo musical que aparece de forma sutil no beat 12 e cresce
  ao longo do ano.

**Voice Elements:** sem dublagem, por causa do escopo do dev solo. No máximo grunhidos ou sons curtos
por personagem ao abrir o diálogo.

**Sound Design Narrative:**
- O canto de Zéfiro marca o avanço da ilha.
- Cada nascimento de criatura tem um som próprio.

---

### Found Documents

**Document Types:** cartas, livros da biblioteca, páginas de diário e registros.

**Quantity:** 10 na v1.0.

**Content Focus:**

| # | Documento | Onde | Revela |
|---|---|---|---|
| 1 | Bilhete de despedida dos pais | Entregue no embarque (Dia 1), com 3 Pães caseiros | A família, o sonho do cavaleiro |
| 2 | Carta do fim do mês | Chega no fim da semana 4 | Dinheiro, saudade e "precisa de algo?" (o 1º pedido de itens) |
| 3 | "Crônica da 1ª Grande Guerra" | Biblioteca | Star, o Primeiro Deicida |
| 4 | "Crônica da 2ª Grande Guerra" | Biblioteca | Archas, o Segundo Deicida, e o culto de Star |
| 5 | Diário de Matteo Umile, página 1 | Biblioteca, ala antiga | Como ele domou Zéfiro |
| 6 | Diário de Matteo Umile, página 2 | Observatório | "Treze casas assinaram..." (pista) |
| 7 | Ata de fundação rasurada | Direção, vitrine | Um nome raspado (o Serpentário) |
| 8 | Manual do Domador, "A Lei das Criaturas" | Loja do Teo | A proibição do tráfico |
| 9 | Anotações de pesquisa do Prof. Sadal | Sala de Ciências Naturais | O rio que secou; a crítica acadêmica |
| 10 | Bilhete amassado | Incubadora, beat 10 | "Os do Fim valem o dobro." (pista do roubo) |

**Discovery:**
- Required: o bilhete e a carta dos pais (1 e 2), que chegam sozinhos, e o bilhete amassado (10), que faz
  parte do beat 10.
- Optional: os documentos 3 a 9.

**Rewards:** só lore, sem recompensa mecânica.

---

## Narrative Delivery

### Cutscenes

**Quantity:** cerca de 6 cenas maiores na v1.0. O resto acontece em diálogo comum.
**Average Length:** curtas. A mais longa é o confronto final.
**Style:** no próprio motor, com os sprites de 16×16 no mapa isométrico, câmera roteirizada e caixas de
diálogo. Ilustrações estáticas em pixel art nos momentos maiores. Sem vídeo pré-renderizado.
**Skippable:** sim, com opção de pular e de acelerar o texto.
**Interactive Elements:** só as escolhas de resposta. Sem QTE.

**Major Cutscenes (v1.0):**
1. Embarque e discurso do diretor (beat 1), com ilustração
2. Escolha do ovo inicial com Madre Tessália (beat 2)
3. O nascimento da criatura (beat 5), com ilustração
4. A Provação contra o Xamã Tobias (beat 9)
5. Os sumiços e a incubadora arrombada (beat 10)
6. O confronto final contra os herdeiros (beat 12), com ilustração. É a cena final da v1.0

---

### In-Game Storytelling

**Primary Methods:**
- conversas com NPCs (o método principal);
- conversas da noite, no toque de recolher;
- os 10 documentos e as cartas dos pais;
- o cenário (brasões, o 13º espaço raspado, a incubadora arrombada);
- um diário ou registro de missões na interface.

**Show vs. Tell Balance:** mostrar sempre que der; contar só nas conversas da noite.

**Interruption Approach:** o jogo só para nos beats obrigatórios. Manhã e tarde quase não param.

**Player Control:** pular e acelerar o texto e as cutscenes.

---

### Optional Content

**Missões secundárias:** as missões de NPC e as missões de grau de amizade (do GDD).
**Lore colecionável:** os 7 documentos opcionais (3 a 9).
**Conversas opcionais:** as noites com os 12 NPCs principais, que alimentam os finais.
**Ganchos futuros:** Nyx em fuga, a profecia, o culto de Star e a planície de Pazienza.

---

### Ending Structure

**Number of Endings:** 3, só no jogo completo. A v1.0 termina na cena fixa do beat 12.

**Ending Triggers:**
- **Final Perfeito:** amizade 7 com os 12 NPCs principais e todas as Provações concluídas. O aluno
  passa de ano e se prepara com os amigos para caçar os cultistas do Serpentário, numa comemoração feliz.
- **Final da Transferência:** completou só as Provações ou só as amizades. O aluno perde a bolsa e é
  transferido de escola.
- **Final Trágico:** falhou nas duas coisas. O personagem morre.

**Ending Variety:** os finais mudam **apenas a cutscene final e os diálogos finais**. O resto do jogo
é o mesmo.

**True Ending:** o Final Perfeito.

**Replayability:** os outros finais podem ser vistos ao rejogar, o que fica fora da v1.0 e chega com o
jogo completo e o NG+.

---

## Gameplay Integration

### Narrative-Gameplay Connection

**Integration Approach:** o loop do GDD (escola → saída → exploração → retorno) é o próprio episódio
semanal da história. Os beats caem em dias fixos e as conversas da noite aprofundam o elenco. As
amizades e as Provações decidem o final.

**Mechanic-Theme Alignment:**
- **Ovo → chocagem → laço** (pilar 2) é o contraponto direto ao tráfico.
- **Aluno como suporte da criatura** (pilar 3): a força serve para cuidar, não para dominar.
- **Calendário, cota e advertências:** é a crítica às instituições que esgotam, vivida na pele.
- **Região que fecha para sempre** (pilar 5): a melancolia e a impermanência dos ecossistemas.

**Story-Gameplay Balance:** manhã e tarde são quase só gameplay. A noite concentra a história.

**Ludonarrative Considerations:** resolvidas pela ficção, sem mecânica nova.
- **(a) Criaturas selvagens nunca morrem.** "Derrotada" significa que ela recua e foge.
- **(b) Coleta regulada contra tráfico.** A Lei das Criaturas permite que domadores e estudantes
  licenciados coletem ovos selvagens. Todo ovo coletado é registrado na incubadora da escola pela
  Madre Tessália. O crime é tirar **ovos de domadores** e **ovos raros** fora do registro para extrair
  sangue, e é exatamente isso que os herdeiros e a facção fazem.
- **(c) O ovo do drop é um ovo abandonado na fuga.** "Ovo abandonado é ovo que precisa de alguém."
  (Madre Tessália)
- **(d) O xamã ensina o limite.** Tobias e a Provação falam de respeito ao ecossistema: tirar só o que
  o ninho pode dar.

---

### Story Gating

**Gating Approach:** bloqueios rígidos nos beats obrigatórios, todos em dias fixos do calendário. O
resto fica livre.

**Story-Locked Elements:**
- Na v1.0, a **Vila Pazienza** e a planície do cânion ficam inacessíveis. Na história, a ponte do cânion
  está interditada até o fim do 1º mês.
- As regiões seguintes abrem com o avanço da ilha (GDD).

**Cutscene Triggers:** dia fixo no calendário mais o período (ex.: "Semana 4, noite"). Se o jogador
estiver explorando, a cena toca quando ele voltar à escola.

**Mandatory Story Beats:** todos os 12 beats da v1.0.
- **Provação (beat 9):** tentar é obrigatório, e a história segue mesmo com derrota. A **maestria**, que
  conta para o final, pode ser tentada de novo, por exemplo uma vez por semana [no GDD v1.1].
- **Confronto final (beat 12):** se o jogador perder, vale a regra de derrota do GDD (volta à escola e
  perde o resto do dia), e a cena se repete no dia seguinte até ele vencer.

**Optional Narrative:** as missões de NPC e de grau, os 7 documentos opcionais e as conversas noturnas
com os 12 NPCs principais.

---

### Player Agency

**Agency Level:** escolhas de sabor, com consequência no final.

**Player Influence:** as falas, as reações e o ritmo das amizades; o final do jogo completo, pela
amizade e pelas Provações. Os acontecimentos não mudam.

**Choice System:**
- Choice types: ambição, raça e respostas de diálogo.
- Consequence scope: falas, pontos de amizade e um dos 3 finais.
- Timing: a ambição e a raça na criação do aluno; as respostas ao longo de todo o jogo.

**Role-Playing Freedom:** a ambição, a classe, a raça e as respostas definem quem é o aluno.

---

## Production Planning

### Writing Scope

**Estimated Word Count:**
- v1.0: ~29.000–41.000 palavras.
- Jogo completo: ~120.000–180.000 palavras.

**Content Breakdown (v1.0):**
- Main story: 6.000–8.000 (12 beats).
- Side content: 15.500–23.000. Inclui as amizades (10.000–14.000), as variações por ambição e raça
  (2.500–4.000) e as missões da Vila Allegria (3.000–5.000).
- Environmental/lore: 2.500–3.500 (os 10 documentos).
- UI/system text: 5.000–7.000 (aulas, itens, tutoriais e menus).

**Scene Count:** 12 beats na v1.0, sendo 6 cutscenes maiores.

**Dialogue Lines:** estimativa de ~2.500–3.500 falas na v1.0, numa média de ~10–12 palavras por fala.

**Branching Complexity:** baixa. Os galhos sempre convergem. As variações são falas pontuais por ambição
e reações por raça, mais 3 finais (só a cutscene e os diálogos finais mudam).

**Estratégia de produção (dev solo): reaproveitar ao máximo.**
- **Moldes de conversa:** as conversas de amizade e as missões de grau seguem uma estrutura fixa
  (abertura → tema → escolha → reação), e só o conteúdo varia por NPC e por nível.
- **Diálogo como dado:** as falas ficam em arquivos de dados, separadas do código. Isso facilita
  escrever, revisar e traduzir.
- **Variantes por marcador:** as falas de ambição e raça entram como variantes dentro da mesma fala,
  com condição. Nenhuma cena é duplicada.
- **Cutscenes no motor, roteirizadas por dados:** um único sistema de câmera e diálogo para todas as
  cenas.
- Os detalhes técnicos ficam para o `gds-game-architecture`.

---

### Localization

**Target Languages:**
- **PT-BR:** idioma principal e de escrita.
- **Inglês e italiano:** secundários.

**Cultural Adaptation Notes:**
- **Os nomes italianos de lugares, casas e escolas ficam iguais** em todos os idiomas.
- Em italiano, as palavras de "sabor" ("Allora", "Coraggio") deixam de ser estrangeiras. Talvez valha
  trocar algumas por outro recurso de sabor.
- Os trocadilhos e as falas-exemplo precisam ser adaptados, não traduzidos ao pé da letra.

**Technical Considerations:**
- Text expansion buffer: ~30% de folga na interface e nas caixas de diálogo.
- UI flexibility: caixas de diálogo com quebra automática e paginação.
- Audio approach: não há dublagem, então não há o que dublar ou legendar.

---

### Voice Acting

**Approach:** **sem dublagem**, no jogo todo. No máximo grunhidos e sons curtos por personagem ao abrir
o diálogo.

**Rationale:**
- é o escopo de um dev solo;
- mantém o RPG de mesa na tela;
- reduz o custo de localização em 3 idiomas.

---

## Appendix: Character Relationships

### Relationship Map

```
                      [OFÍDIA, A SERPENTE DO FIM]  (selada)
                                  ▲ quer reviver
              ┌─── Os 4 Ceifeiros ─┤
              │ (servem)  "CMDTE. ELIAS ROCHA" = Ezequiel Asclepon ──(vingança)──▶ AS 12 CASAS
              │                    │ (manipula)                                      │ (pressionam)
              │                    ▼                                                 ▼
              │           CÁSSIO ◀──(trai)── LIRIEL        NYX (age sozinha)    [fantoches]
              │             │  (rival → amigo)
              │             ▼
  DIRETOR ──(confia em)── ELIAS          AGATHA ──(romance)──▶ [PROTAGONISTA] ◀──(admiram Elias)── PAIS (cartas)
  MONTCLAIR ──(velho amigo)── MADRE TESSÁLIA (incubação)        │       ▲
                                                 GUTO ──(amigos)─┤       └──(espelho bolsista)── TEO
                                                ÍCARO ──(amigos)─┘
         PROFS. SADAL / DABIH / SHAULA ──(orientam)──▶ PROTAGONISTA ◀──(Provação)── XAMÃ TOBIAS
                                  IRMÃ MARINA ──(acolhe à noite)──▶ PROTAGONISTA
```

### Relationship Key

- Ezequiel Asclepon ("Elias Rocha") → Ofídia: quer reviver a divindade selada.
- Ezequiel → as 12 Casas: vingança pelo extermínio do Serpentário. Manipula a ganância delas.
- Ezequiel → os Quatro Ceifeiros: comando.
- As 12 Casas → Cássio, Liriel, Nyx: pressão; os filhos são usados como fantoches.
- Liriel → Cássio: traição por ganância.
- Cássio → Protagonista: rival, que vira amigo (redenção).
- Nyx → Protagonista: observação curiosa; age sozinha.
- Diretor Montclair → Elias Rocha: confiança de velho companheiro de guerra (é a ferida do Ten).
- Diretor Montclair ↔ Madre Tessália: velha amizade (é por isso que ela está na escola).
- Agatha → Protagonista: amizade e romance.
- Guto, Ícaro → Protagonista: amigos e colegas de dormitório.
- Teo → Protagonista: espelho, outro bolsista.
- Pais → Protagonista: cartas, dinheiro, itens; o sonho do cavaleiro. Admiram Elias Rocha.
- Profs. Sadal, Dabih, Shaula → Protagonista: orientação e crítica às instituições.
- Xamã Tobias → Protagonista: a Provação e o ensino do limite.
- Irmã Marina → Protagonista: acolhimento nas noites.

---

## Appendix: Story Timeline

### Chronological Events

```
[BACKSTORY]
├── Era antiga: as criaturas dominam o mundo
├── ~100 anos: 1ª Grande Guerra, Star é destruído; as 13 casas fundam a School Tamers (1º diretor: Matteo Umile + Zéfiro)
└── ~30 anos: 2ª Grande Guerra, Archas; o Serpentário é exterminado e Ezequiel sobrevive
|
v
[KI, 1º quadrimestre, Região 1]
├── Semana 1: embarque, ovo inicial, provocação, primeira aula, nascimento
├── Semana 2: primeira saída à Vila Allegria, noite com o Prof. Sadal
├── Semanas 2–3: missão de Agatha e o segundo ovo
├── Semana 3: Provação contra o Xamã Tobias
├── Semana 4: sumiços, pistas e o CONFRONTO com os herdeiros ← fim da v1.0
└── Fim do quadrimestre: Vila Pazienza, provas, avanço da ilha
|
v
[SHŌ, 2º quadrimestre, Região 2]
├── Torneio entre escolas em Città d'Ardore
├── Aliança com a Accademia dei Sette Peccati; sequestro de ovos raros
└── Clímax do torneio
|
v
[TEN, passagem do 2º para o 3º quadrimestre]
└── A coroa por trás: a facção de Elias Rocha e as famílias que usam os filhos como fantoches
|
v
[KETSU, 3º quadrimestre, Região 3]
├── Cidades em ruínas: Rovine di Rimpianto
├── A escola se une; confronto final contra a facção
└── Fim do 1º ano (Final Perfeito, da Transferência ou Trágico)
```

### Timeline Notes

- Os beats caem em dias fixos do calendário. Os horários das aulas continuam sorteados.
- A v1.0 cobre só as semanas 1 a 4 do Ki, com acesso apenas ao litoral (Vila Allegria).

---

## Appendix: References and Inspirations

**Do GDD (gameplay e público):** Pokémon, Digimon, Persona, Metaphor: ReFantazio e Shin Megami Tensei.

**De narrativa e mundo:**
- **Star Wars:** a jornada de um jovem comum, uma ordem antiga e a corrupção por dentro das
  instituições.
- **Elden Ring:** deuses caídos e selados, lore contada pelo ambiente e um mundo depois de grandes
  guerras.
- **O Senhor dos Anéis e O Hobbit:** a jornada, a amizade e um mal antigo que tenta voltar.
- **Game of Thrones e A Casa do Dragão:** casas nobres em disputa, intrigas políticas, dragões e o peso
  das linhagens.
