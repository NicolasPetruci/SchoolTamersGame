# Story 10.5: falas por cena

Gerado a partir das cenas. Edite os textos em `data/localization/ui.csv` (coluna pt_BR). `{nome}` e `{especie}` são preenchidos pelo jogo. A expressão do retrato vai entre parênteses.

## Antes da luta, primeira vez (Dia 28, noite)

- **Narração**: O vento do Zéfiro varre o cais. Três sombras, um embrulho quente, nenhum barco ainda.  `CUTSCENE.CONFRONTO.N1`
- **Ícaro** (assustada): São eles. O passo pesado, o passo exato... e o que quase não soa.  `CUTSCENE.CONFRONTO.I1`
- **Guto** (brava): Valmont! Põe isso no chão. Devagar, que é ovo, não saco de farinha.  `CUTSCENE.CONFRONTO.G1`
- **Cássio**: Olha só. A bolsa veio com plateia.  `CUTSCENE.CONFRONTO.C1`
- **Cássio** (séria): Isso aqui tem comprador a partir de hoje. Volte pro seu campo, que ovo não é coisa pra bolsista.  `CUTSCENE.CONFRONTO.C2`

*Se sumiu o seu segundo ovo:*

- **Narração**: O embrulho se mexe quando você fala. O ovo de {especie} reconhece a sua voz.  `CUTSCENE.CONFRONTO.M1`
- **Agatha** (triste): Cássio. Eu cresci nos mesmos salões que você. Nunca achei que ia te ver carregando ovo roubado.  `CUTSCENE.CONFRONTO.MG`

*Se sumiu o ovo da Agatha:*

- **Agatha** (brava): Esse ovo era meu, e eu escolhi quem ia cuidar dele. Você não escolhe nada aqui, Cássio.  `CUTSCENE.CONFRONTO.A1`
- **Narração**: No embrulho, o ovo de {especie} se mexe. Ainda está quente.  `CUTSCENE.CONFRONTO.A2`

*Em qualquer caso:*

- **Liriel**: Que adorável. Você realmente acredita que esforço basta.  `CUTSCENE.CONFRONTO.L1`
- **Nyx** (séria): E se o ovo nunca foi seu? Quem decide de quem é uma vida?  `CUTSCENE.CONFRONTO.Y1`
- **Cássio** (brava): Chega de conversa. Quer de volta? Toma de mim.  `CUTSCENE.CONFRONTO.C3`
- **Guto** (séria): Tô logo atrás. Levo o lanche e a moral, que é o que sobrou.  `CUTSCENE.CONFRONTO.G2`

## Antes da luta, revanche (abertura curta)

- **Narração**: De novo o cais, de novo a noite. O embrulho continua aqui: o comprador ainda não veio.  `CUTSCENE.CONFRONTO.R1`
- **Cássio** (séria): Voltou? Tem gente que não aprende.  `CUTSCENE.CONFRONTO.R2`
- **Guto** (brava): Tem gente que não desiste. É diferente, Valmont. Pergunta pro meu estômago.  `CUTSCENE.CONFRONTO.R3`

## Desfecho (vitória)

- **Narração**: A última criatura recua. O embrulho fica no chão, e ninguém do outro lado se abaixa pra pegar.  `CUTSCENE.DESFECHO.N1`
- **Cássio** (triste): Era só entregar. Meu pai disse que era só... entregar.  `CUTSCENE.DESFECHO.C1`
- **Cássio** (brava): Não me olha assim. Não é pena que eu quero.  `CUTSCENE.DESFECHO.C2`
- **Liriel** (séria): Anote, Cássio: você perdeu. Eu ainda estou calculando quanto isso me custa.  `CUTSCENE.DESFECHO.L1`
- **Nyx** (séria): Quem perde uma noite às vezes ganha uma pergunta. A sua é qual?  `CUTSCENE.DESFECHO.Y1`
- **Narração**: Quando você olha de novo, o lugar de Nyx está vazio.  `CUTSCENE.DESFECHO.N2`
- **Ícaro** (assustada): Lá no alto da rocha... ouviu? Cascos. Quatro. E pararam para escutar a gente.  `CUTSCENE.DESFECHO.I1`
- **Narração**: Longe, contra o céu vermelho, uma silhueta de centaura observa. O vento vira, e ela já não está.  `CUTSCENE.DESFECHO.N3`
- **Narração**: Você desfaz o embrulho. No nó do pano há um selo pequeno, quase apagado. Não é o brasão de nenhuma casa da escola.  `CUTSCENE.DESFECHO.N4`
- **Cássio** (séria): Esse selo? Não é pra nós. Nunca foi pra nós.  `CUTSCENE.DESFECHO.C3`
- **Liriel** (brava): Cássio. Cale a boca.  `CUTSCENE.DESFECHO.L2`

*Se sumiu o seu segundo ovo:*

- **Narração**: O ovo de {especie} está morno. Quando suas mãos se fecham nele, alguma coisa lá dentro responde.  `CUTSCENE.DESFECHO.M1`
- **Agatha** (triste): Ele voltou. Leva pra incubadora, {nome}. Ele já esperou demais.  `CUTSCENE.DESFECHO.M2`

*Se sumiu o ovo da Agatha:*

- **Narração**: O ovo de {especie} está morno. Você o entrega à Agatha, que o segura junto do peito.  `CUTSCENE.DESFECHO.A1`
- **Agatha** (triste): Ainda está quente... Obrigada, {nome}. Eu não ia me perdoar.  `CUTSCENE.DESFECHO.A2`

*Em qualquer caso:*

- **Agatha** (séria): Amanhã a direção vai saber. De mim, com sobrenome e tudo. Pra alguma coisa ele serve.  `CUTSCENE.DESFECHO.G1`
- **Guto**: Tá. Agora bateu fome de verdade. Fome de vitória e de pão, nessa ordem... não, na outra.  `CUTSCENE.DESFECHO.G2`
- **Narração**: Cássio fica parado um instante, como quem quer dizer mais uma coisa. Não diz.  `CUTSCENE.DESFECHO.N5`
- **Narração**: O ovo vai pra casa. Em algum lugar, alguém ainda espera uma entrega que não vai chegar.  `CUTSCENE.DESFECHO.N6`

## Textos fora das cenas

- Luzes no cais  `STORY.CONFRONTO_FINAL_TITLE`
- É noite do Dia 28. Há vozes no cais, e uma delas você conhece.  `STORY.CONFRONTO_FINAL_TEXT`
- Confronto  `CONFRONT.BANNER`
- Os três herdeiros  `CONFRONT.BANNER_SUB`
- Maré do Cássio  `CONFRONT.CREATURE_CASSIO`
- Sibila da Liriel  `CONFRONT.CREATURE_LIRIEL`
- Sombra de Nyx  `CONFRONT.CREATURE_NYX`
- As vozes no cais são dos herdeiros, mas você não tem nenhuma criatura para levar. Ninguém vai embarcar esta noite. Volte quando tiver companhia.  `CONFRONT.NO_TEAM`
- Fim da versão 1.0  `ENDING.TITLE`
- Obrigado por jogar. A sua história continua em jogo livre, a partir da manhã seguinte.  `ENDING.TEXT`
- Jogo gravado no espaço {n}.  `ENDING.SAVED`
- Nenhum espaço livre: escolha onde gravar antes de voltar.  `ENDING.NO_SLOT`
- Não foi possível gravar. Escolha um espaço.  `ENDING.SAVE_FAILED`
- Escolher espaço  `ENDING.CHOOSE_SLOT`
- Voltar ao título  `ENDING.TO_TITLE`
- História concluída  `SAVE.CONCLUDED`
