# Story 10.3: falas por cena

Gerado a partir das cenas. Edite os textos em `data/localization/ui.csv` (coluna pt_BR). `{nome}` é preenchido pelo jogo.

Depois da cena de antes vêm as regras (`TRIAL.RULES`) e o banner; `TRIAL.TOBIAS.FIRST`, `WON` e `LOST` não aparecem na tentativa da história (`WON` e `LOST` seguem nas repetições).

## Recado (Dia 17, na escola)

- **Narração**: Uma garrafa apareceu na porta do dormitório. Dentro, areia, uma concha e um bilhete ainda úmido.  `CUTSCENE.RECADO.N1`
- **Xamã Tobias**: A maré chamou! Hoje é dia de mergulho fundo. Venha à vila e traga quem cuida de você.  `CUTSCENE.RECADO.X1`
- **Narração**: No rodapé, o desenho de um tubarão. Sorrindo, o que talvez seja o pior.  `CUTSCENE.RECADO.N2`

## Antes da luta (vila, só na tentativa da história)

- **Xamã Tobias**: {nome}! A maré chamou e você apareceu. Há!  `CUTSCENE.ANTES.X1`

*Se já conversou com o Tobias:*

- **Xamã Tobias**: A gente já dividiu risada nesta areia. Hoje divide outra coisa.  `CUTSCENE.ANTES.X2`

*Se ainda não conversou:*

- **Xamã Tobias**: Mal tivemos tempo de jogar conversa fora. O mar não esperou.  `CUTSCENE.ANTES.X3`

*Em qualquer caso:*

- **Xamã Tobias**: Olha quem subiu para ver. Este grandão já patrulhava a baía antes de eu ter cajado.  `CUTSCENE.ANTES.X4`
- **Xamã Tobias**: Ele leva os doentes, espanta os gulosos e deixa peixe para a vila. Sem ele, a baía adoece.  `CUTSCENE.ANTES.X5`
- **Xamã Tobias** (ambição: maior domador): Quer ser o maior domador? Então aprenda: bicho grande não é troféu.  `CUTSCENE.ANTES.AMB_0`
- **Xamã Tobias** (ambição: militar): Quer farda? Farda costuma achar que o mar é inimigo. Ele não é. Mas cobra.  `CUTSCENE.ANTES.AMB_1`
- **Xamã Tobias** (ambição: estudante comum): Veio só estudar? Então estude este aqui de frente. Livro nenhum morde.  `CUTSCENE.ANTES.AMB_2`
- **Xamã Tobias**: O mar não odeia o tubarão. Ele só pede respeito. Vamos ver se você sabe pedir!  `CUTSCENE.ANTES.X6`

## Depois da luta (vila, só na tentativa da história)


*Se derrota ou fuga:*

- **Xamã Tobias**: Há! Tomou um caldo. Todo mundo que entra no mar toma o primeiro.  `CUTSCENE.DEPOIS.P1`
- **Xamã Tobias**: Respire. Perder ou recuar não é fim de maré, é maré baixa. Ela volta.  `CUTSCENE.DEPOIS.P2`
- **Xamã Tobias**: Seu time está de pé. Semana que vem a gente mergulha de novo, se quiser.  `CUTSCENE.DEPOIS.P3`

*Se vitória sem maestria:*

- **Xamã Tobias**: Que onda! Você segurou a ressaca e saiu de pé.  `CUTSCENE.DEPOIS.V1`
- **Xamã Tobias**: Mas teve gente minha que escapou antes do fim. Vencer é uma coisa; segurar a maré inteira é outra.  `CUTSCENE.DEPOIS.V2`
- **Xamã Tobias**: Se quiser buscar o mergulho fundo, semana que vem estou aqui.  `CUTSCENE.DEPOIS.V3`

*Se maestria:*

- **Xamã Tobias**: Há... minha turma toda de barriga na areia. Até o grandão pediu sombra.  `CUTSCENE.DEPOIS.M1`
- **Xamã Tobias**: Isso foi mergulho fundo. Agora vem a parte difícil: saber quando não precisa.  `CUTSCENE.DEPOIS.M2`

*Em qualquer caso:*

- **Xamã Tobias**: Sabe por que eu faço isso? Quem só aprende a vencer o mar acaba cavando ele.  `CUTSCENE.DEPOIS.C1`
- **Xamã Tobias**: Cada bicho que você chama de seu saiu de um lugar que sente a falta dele.  `CUTSCENE.DEPOIS.C2`
- **Xamã Tobias**: Cuide do seu time. E, quando der, cuide de onde ele veio.  `CUTSCENE.DEPOIS.C3`
- **Xamã Tobias**: Isso a sua escola não cobra em prova. O mar cobra.  `CUTSCENE.DEPOIS.C4`
