# Story 10.2: falas por cena

Gerado a partir das cenas. Edite os textos em `data/localization/ui.csv` (coluna pt_BR). `{nome}` e `{preco_mapa}` são preenchidos pelo jogo.

## 6a. Primeira saída (Dia 8, manhã)

- **Teo**: Psiu, {nome}! Um bolsista conhece o outro: a escola ensina de tudo, menos a pagar o resto.  `CUTSCENE.SAIDA.T1`

*Se nunca saiu, sem o mapa:*

- **Teo**: Oito dias sem pisar em chão de verdade? Lá embaixo fica a Vila Allegria: praia, barraca e pescador.  `CUTSCENE.SAIDA.N1`
- **Teo**: Mapa da Allegria, {preco_mapa} moedas. Preço de bolsista é o mesmo preço, só que dói mais.  `CUTSCENE.SAIDA.N2`
- **Teo**: Dá para ir sem. Vai no escuro, mas vai. Só não diga depois que eu não ofereci.  `CUTSCENE.SAIDA.N3`

*Se nunca saiu, com o mapa:*

- **Teo**: Mapa no bolso e nenhum pé na areia? Mapa não gosta de gaveta, e eu não aceito devolução.  `CUTSCENE.SAIDA.M1`
- **Teo**: A Vila Allegria fica lá embaixo: praia, barraca e pescador reclamando. O barco espera.  `CUTSCENE.SAIDA.M2`

*Se já saiu, sem o mapa:*

- **Teo**: Soube que você já desceu na vila. Sem mapa! É coragem ou é falta de moeda?  `CUTSCENE.SAIDA.S1`
- **Teo**: Mapa da Allegria, {preco_mapa} moedas. Para quando cansar de andar em círculo.  `CUTSCENE.SAIDA.S2`

*Se já saiu, com o mapa:*

- **Teo**: Vila visitada e mapa comprado. Você está estragando o meu discurso de vendas.  `CUTSCENE.SAIDA.V1`
- **Teo**: Então leve um conselho de graça, o único do mês: volte com uma fofoca.  `CUTSCENE.SAIDA.V2`

*Em qualquer caso:*

- **Teo**: O barco sai do cais. Bom passeio... e lembre de quem lhe vendeu o que você não precisava.  `CUTSCENE.SAIDA.T2`

## 6b. Chegada à Vila Allegria (primeira ida ao litoral)

- **Narração**: Vila Allegria. Cheiro de peixe na brasa, rede estendida ao sol e gaivota discutindo preço.  `CUTSCENE.VILA.N1`
- **Narração**: Aqui ninguém pergunta de que casa você é. Só se vai comprar alguma coisa.  `CUTSCENE.VILA.N2`
- **Xamã Tobias**: Gente da ilha! Sou Tobias, Xamã desta praia. Aqui quem manda é a maré; eu só traduzo.  `CUTSCENE.VILA.X1`
- **Xamã Tobias**: Pise leve na areia, que tem ninho. E ouça o povo antes de achar que sabe do que a vila precisa.  `CUTSCENE.VILA.X2`
- **Xamã Tobias**: Vá, explore. O mar gosta de gente curiosa. Quase sempre.  `CUTSCENE.VILA.X3`

## 7. O pedido da Agatha (Dia 9, tarde)


*Se primeira vez que ouve a proposta:*

- **Agatha**: {nome}, tem um minuto? Prometo que é melhor que o chá da minha mãe.  `CUTSCENE.AGATHA.N1`
- **Agatha**: Ela diz que um Belvedere nunca suja as mãos. Ela nunca chocou um ovo.  `CUTSCENE.AGATHA.N2`
- **Agatha**: Minha família decide do que a Vila Allegria precisa sem perguntar a ninguém de lá. E, se eu for, eles só fazem reverência.  `CUTSCENE.AGATHA.N3`
- **Agatha**: Você ouve o pescador, a moradora e o Xamã Tobias por mim? Comprei um ovo na barraca da vila. Ele merece quem sabe ouvir.  `CUTSCENE.AGATHA.N4`

*Se já ouviu e deixou para depois:*

- **Agatha**: O convite continua de pé, {nome}. A vila ainda não foi ouvida, e o ovo ainda não escolheu prateleira.  `CUTSCENE.AGATHA.O1`

*Se missão ainda não aceita:*

- **Agatha**: E então?  `CUTSCENE.AGATHA.ESC`
  - Resposta (aceitar) do jogador: “Eu vou. Quero ouvir o que eles têm a dizer.”  `CUTSCENE.AGATHA.ESC_ACEITAR`
    - **Agatha**: Obrigada. Traga as palavras deles sem enfeite. E, de preferência, sem areia no meu tapete.  `CUTSCENE.AGATHA.SIM`
  - Resposta (depois) do jogador: “Agora não consigo. Pode ficar para depois?”  `CUTSCENE.AGATHA.ESC_DEPOIS`
    - **Agatha**: Pode. Quando quiser, é só falar comigo. Sem nota, sem sobrenome e sem cara feia.  `CUTSCENE.AGATHA.DEP`

*Se missão já aceita:*

- **Agatha**: Soube que você aceitou ouvir a vila. Minha mãe soube também, e fingiu um desmaio muito elegante.  `CUTSCENE.AGATHA.A1`
- **Agatha**: Sem pressa. Só me traga as palavras deles, sem enfeite.  `CUTSCENE.AGATHA.A2`

*Se já ouviu a vila, falta entregar:*

- **Agatha**: Pela sua cara, a vila já falou. Então me conte com calma, aqui no pátio, quando quiser.  `CUTSCENE.AGATHA.P1`
- **Agatha**: Lá em casa apostam que o povo pediu uma estátua. Quero muito ver essa cara caindo.  `CUTSCENE.AGATHA.P2`

*Em qualquer caso:*


## 8. A noite com o Prof. Sadal (Dia 11, noite)

- **Prof. Sadal**: Toque de recolher. Se a Irmã Marina perguntar, você não me viu.  `CUTSCENE.SADAL.S1`
- **Prof. Sadal**: Fique. Não vou dar aula. Hoje eu não consigo dar aula nem para mim.  `CUTSCENE.SADAL.S2`
- **Prof. Sadal**: Escrevi trezentas páginas sobre um rio que já secou. Me pagaram pela página, não pelo rio.  `CUTSCENE.SADAL.S3`
- **Prof. Sadal**: Para ter verba, eu publico. Para publicar, não volto ao campo. Então escrevo de memória sobre bicho que não vejo há dois anos.  `CUTSCENE.SADAL.S4`
- **Prof. Sadal**: E quem mais paga pesquisa é o exército. Querem saber como uma criatura ataca. Ninguém pergunta como ela dorme.  `CUTSCENE.SADAL.S5`
- **Prof. Sadal** (ambição: maior domador): Você quer ser o maior. Tudo bem. Só repare quantos bichos precisam perder para alguém ser o maior.  `CUTSCENE.SADAL.AMB_0`
- **Prof. Sadal** (ambição: militar): Você quer farda. Não vou pedir que desista. Só pergunte, um dia, para onde vão as criaturas que não voltam.  `CUTSCENE.SADAL.AMB_1`
- **Prof. Sadal** (ambição: estudante comum): Você só quer estudar. Guarde isso com cuidado: aqui é a primeira coisa que tentam vender.  `CUTSCENE.SADAL.AMB_2`
- **Prof. Sadal**: Seja sincero comigo: você achou que uma escola de elite fosse outra coisa?  `CUTSCENE.SADAL.ESC`
  - Resposta (positiva) do jogador: “Ainda pode ser. Começa por quem se importa, como o senhor.”  `CUTSCENE.SADAL.ESC_POS`
    - **Prof. Sadal**: Hm. Faz tempo que ninguém usa a palavra "ainda" comigo.  `CUTSCENE.SADAL.R_POS`
  - Resposta (neutra) do jogador: “Não sei. Cheguei há pouco.”  `CUTSCENE.SADAL.ESC_NEU`
    - **Prof. Sadal**: Resposta honesta. Nesta ilha, isso já é quase método científico.  `CUTSCENE.SADAL.R_NEU`
  - Resposta (negativa) do jogador: “Se cansou tanto, por que não larga?”  `CUTSCENE.SADAL.ESC_NEG`
    - **Prof. Sadal**: Porque o próximo senta na cadeira e assina o que mandarem. Pergunta justa. Doeu.  `CUTSCENE.SADAL.R_NEG`
- **Prof. Sadal**: Vá dormir. O rio não volta, mas a aula começa cedo.  `CUTSCENE.SADAL.S6`

## Calendário (título e resumo de cada beat)

- **Um convite para sair**: Teo apresenta a Vila Allegria e o mapa do litoral.
- **O pedido de Agatha**: Agatha quer saber do que a Vila Allegria precisa de verdade.
- **Luz acesa depois do toque**: O Prof. Sadal fala de pesquisa, verba e do que se perde.
