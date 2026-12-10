# Especificação das atividades de aula

Data: 2026-12-09 · Pedida pelo épico (Story 4.5) e pelo relatório de prontidão · Status: escopo confirmado pelo Project Lead; valores marcados com [ASSUMPTION] e textos das perguntas a revisar.

## Decisões do Project Lead (2026-12-09)

- Entram agora **quiz** e **luta de treino**. O **minigame** fica para depois.
- As aulas de skill ensinam as **skills das outras classes** (só existem 4 skills).
- Ritmo: cerca de **3 níveis** no 1º mês (perto do nível 4), indo a todas as aulas.
- O tempo passa na escola no dormitório: **Descansar** cura e gasta 1 período; **Dormir** cura e vai para a manhã seguinte.

## Quiz

- 18 disciplinas. Acontece de **manhã**.
- 3 perguntas por aula, 3 respostas cada. A ordem das perguntas e das respostas é embaralhada.
- Uma resposta por pergunta. Depois dela a tela mostra se acertou e qual era a certa; "Continuar" segue.
- Sem limite de tempo. Não dá para sair no meio.
- "Acertar tudo" = 3 de 3.

## Luta de treino

- Tática Militar e Tradições Marciais. Acontece à **tarde** (GDD: tarde = exploração ou aula de combate).
- Usa o combate que já existe: o time do jogador e o aluno contra 1 criatura do pool selvagem, no nível da criatura mais forte do time (nunca abaixo do menor modelo do pool).
- O time e o aluno entram curados e saem curados. Perder não tem outra consequência. As criaturas **não** ganham XP: elas crescem explorando (GDD, decisão de progressão).
- "Acertar tudo" = vencer. Fugir ou perder conta como não acertar.

## Resultado

| Aula | Quiz | Treino |
|---|---|---|
| De XP | 10 por comparecer + 10 por acerto (10 a 40) | 40 se vencer, 10 se não |
| De skill | ensina a skill com 3 de 3 | ensina a skill se vencer |

Aula de skill não dá XP. Se o aluno errar, a skill continua disponível e pode ser sorteada de novo noutra semana.

**Curva do aluno** [ASSUMPTION]: XP total para o nível N = 30 × N × (N − 1). Nível 2 = 60, 3 = 180, 4 = 360, 5 = 600, 15 = 6300. No 1º mês são 3 aulas de skill e 13 de XP. Com 30 de XP em média, dá 390: nível 4.

**Recursos por nível** [ASSUMPTION]: +2 Vida, +1 Vigor, +1 energia da classe.

## Semana

- 4 aulas em 4 dias diferentes: **1 luta de treino e 3 quizzes**.
- Enquanto houver skill a aprender, **1 das 4** é aula de skill (na disciplina que a ensina); as outras são de XP.
- A disciplina de quiz não se repete até todas terem passado, fora a aula de skill.
- O Dia 1 nunca tem aula.

| Skill | Disciplina | Atividade |
|---|---|---|
| Cura Rápida | Medicina | quiz |
| Atrapalhar | Magia Arcana | quiz |
| Ataque Rápido | Tradições Marciais | treino |
| Defesa Rápida | Tática Militar | treino |

## Eventos da semana

1 por semana, de manhã ou à tarde. Em metade das semanas [ASSUMPTION] ele cai em cima de uma aula, e o jogador escolhe. Participar gasta o período e dá um item.

| Id | Título | Texto | Recompensa |
|---|---|---|---|
| `feira_da_cantina` | Feira na cantina | A cantina montou barracas no pátio. Quem ajudar a servir leva poções para casa. | 2 × `pocao_pequena` |
| `ronda_do_observatorio` | Ronda no observatório | Estão chamando gente para arrumar o observatório. Pagam com tochas, e a vista é boa. | 2 × `tocha` |

## Perguntas do quiz

A 1ª resposta é a certa; a tela embaralha. Os fatos vêm das regras do jogo, do narrative-design ou do conhecimento comum. Não usar segredos da história (o 13º signo, Ofídia, Elias Rocha).

| Id | Nº | Pergunta | Certa | Errada | Errada |
|---|---|---|---|---|---|
| `medicina` | 1 | Quanto de Vida uma Poção de Cura recupera? | 1d20 | 1d4 | Toda a Vida |
| | 2 | Quanto da Vida máxima a Cura Rápida devolve? | 10% | 50% | 100% |
| | 3 | Uma criatura caída que sobe de nível volta com quanta Vida? | 1 | Metade | Toda |
| `alquimia` | 1 | Para que serve um adorno de ovo? | Mudar a criatura que vai nascer ou ajudar a chocar | Curar criaturas caídas | Aumentar a Vida do aluno |
| | 2 | Um adorno funciona em quais ovos? | Nos de um tipo de criatura | Em todos | Só nos já chocados |
| | 3 | O que se gasta para usar uma poção da bolsa na luta? | Uma ação bônus | O turno inteiro | Um período do dia |
| `ferraria` | 1 | Do que o aço precisa antes de ser moldado na forja? | Calor | Sal | Água fria |
| | 2 | Por que se mergulha a lâmina quente em água ou óleo? | Para endurecer | Para mudar de cor | Para ficar mais leve |
| | 3 | Qual ferramenta apoia a peça enquanto o ferreiro bate? | A bigorna | O fole | A tenaz |
| `engenharia` | 1 | O que sustenta a ilha quando Zéfiro se cansa? | Motores a vapor e magia de Éter | Balões de ar quente | Correntes presas ao chão |
| | 2 | Cada incubadora serve para quê? | Um tipo de criatura | Qualquer ovo | Só ovos raros |
| | 3 | Para erguer um peso com a alavanca fazendo menos força, onde fica a mão? | Longe do apoio | Junto do apoio | Em cima do peso |
| `linguistica` | 1 | O que quer dizer "allegria"? | Alegria | Coragem | Saudade |
| | 2 | O que quer dizer "pazienza"? | Paciência | Pressa | Vingança |
| | 3 | O que quer dizer "meraviglia"? | Maravilhamento | Solidão | Tempestade |
| `investigacao` | 1 | Duas testemunhas contam versões diferentes. Qual é o primeiro passo? | Comparar com as provas | Acreditar na mais velha | Ignorar as duas |
| | 2 | O que um álibi mostra sobre a pessoa? | Que ela estava em outro lugar | Que ela é honesta | Que ela viu o crime |
| | 3 | As pegadas entram na sala e não saem. O que é possível? | A pessoa saiu por outro caminho | Ninguém entrou | As pegadas são falsas, com certeza |
| `psicologia` | 1 | O que é ouvir de verdade? | Prestar atenção sem interromper | Concordar com tudo | Já pensar na resposta |
| | 2 | Um colega está exausto. O que ajuda primeiro? | Perguntar como ele está | Cobrar mais esforço | Fingir que não viu |
| | 3 | Para que serve o medo diante do perigo? | Preparar o corpo para reagir | Atrair criaturas | Nada, é só fraqueza |
| `politica` | 1 | Quem governa o Reino da Serenissima? | A coroa | Os xamãs | Os professores |
| | 2 | Quem defende o reino montando criaturas? | A cavalaria real | Os comerciantes | Os alunos do 1º ano |
| | 3 | O que a lei diz sobre o tráfico de criaturas? | É proibido | É livre para nobres | Só vale nas vilas |
| `magia_arcana` | 1 | O que um mago manipula ao fazer magia? | Éter | Vapor | Areia |
| | 2 | Quando a Atrapalhar pode ser usada? | Quando o inimigo acerta 2 golpes seguidos | Quando o inimigo erra | Quando o inimigo foge |
| | 3 | O que a Atrapalhar faz com o próximo golpe do inimigo? | Tira 1d4 do acerto | Anula o dano | Devolve o dano |
| `teologia` | 1 | De onde nascem as divindades? | Da crença coletiva | Dos vulcões | Dos ovos raros |
| | 2 | O que enfraquece uma divindade? | Ser esquecida | O inverno | A luz da lua |
| | 3 | O Xamã Tobias, de Vila Allegria, é devoto de quê? | Do Mar | Da Terra | Do Fogo |
| `espiritualidade` | 1 | Como uma divindade morta pode renascer? | Como espírito ou criatura | Como estrela | Como montanha |
| | 2 | O que a respiração lenta ajuda a fazer? | Acalmar a mente | Ganhar força na hora | Dormir em pé |
| | 3 | O que são os Espirituais? | Um tipo de criatura | Uma casa nobre | Uma cidade |
| `ocultismo` | 1 | Quem foi Star? | O Primeiro Deicida | O 1º diretor da escola | Um xamã do litoral |
| | 2 | O que é um deicida? | Quem mata deuses | Quem cria deuses | Quem serve a um deus |
| | 3 | Segundo as lendas, o que foi feito com certos deuses antigos? | Foram selados | Foram coroados | Viraram professores |
| `geografia` | 1 | Em que continente fica a Serenissima? | Ànima | Allegria | Meraviglia |
| | 2 | Onde fica Vila Allegria? | No litoral | No deserto | No vulcão |
| | 3 | Quantas regiões a ilha visita no ano letivo? | 3 | 1 | 7 |
| `historia` | 1 | Quem foi o 1º diretor da School Tamers? | Matteo Umile | Aurélio Montclair | Tobias Brisamar |
| | 2 | Há quanto tempo foi a 1ª Grande Guerra? | Cerca de 100 anos | Cerca de 10 anos | Cerca de 1000 anos |
| | 3 | Que criatura Matteo Umile domou? | Zéfiro, o Dragão do Vento | Um golem de madeira | Um tubarão alfa |
| `artes_literatura` | 1 | Que cor nasce de azul com amarelo? | Verde | Roxo | Laranja |
| | 2 | Quantos versos tem um soneto? | 14 | 7 | 20 |
| | 3 | O que é uma rima? | Repetição de sons no fim das palavras | Um verso sem fim | Uma pausa na música |
| `ciencias_naturais` | 1 | Quantos dias um ovo leva para chocar? | De 1 a 10 | Sempre 30 | Um ano |
| | 2 | O que forma um ecossistema? | Os seres vivos e o ambiente | Só as plantas | Só os predadores |
| | 3 | Quantos tipos de criatura são conhecidos? | 11 | 5 | 20 |
| `sobrevivencia` | 1 | O que fazer com a água do rio antes de beber? | Ferver | Salgar | Deixar no escuro |
| | 2 | O que acontece se o time inteiro cair na região? | O aluno acorda na escola no dia seguinte | O time some | Nada |
| | 3 | Quantas criaturas cabem no time? | 3 | 1 | 6 |
| `navegacao` | 1 | De que lado o sol nasce? | Leste | Oeste | Norte |
| | 2 | Para onde a agulha da bússola aponta? | Norte | Sul, só à noite | O porto mais perto |
| | 3 | Quem carrega a ilha-escola nas costas? | Zéfiro | Uma baleia | Um golem |

## Nomes e professores

Ver a tabela "Os 20 professores" do `narrative-design.md`. As duas de treino: `tatica_militar` (Prof. Dabih) e `tradicoes_marciais` (Prof. Rigel).
