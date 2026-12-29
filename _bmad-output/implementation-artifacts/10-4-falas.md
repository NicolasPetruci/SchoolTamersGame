# Story 10.4: falas por cena

Gerado a partir das cenas. Edite os textos em `data/localization/ui.csv` (coluna pt_BR). `{nome}` e `{especie}` são preenchidos pelo jogo.

Notas fora das cenas: `STORY.MISSING_OWN` (Roubado no Dia 24: ovo de {especie}. Fora, não conta dias.) e `STORY.MISSING_AGATHA` (Roubado no Dia 24: o ovo de {especie} que a Agatha deixou com você.), no Calendário do Caderno e na incubadora.

## Relatos (Dia 22, manhã)

- **Narração**: Diante da incubadora, Madre Tessália conta cascas no avental. Perde a conta e começa de novo.  `CUTSCENE.SUMICOS.N1`
- **Madre Tessália**: Onze... doze. Shh, piccolo, não é com você. Ontem eram quinze ninhos quentes.  `CUTSCENE.SUMICOS.T1`
- **Madre Tessália**: Ovo não anda. Na minha idade eu esqueço chave, panela, nome... ninho eu não esqueço.  `CUTSCENE.SUMICOS.T2`
- **Teo**: O meu sumiu da caixa de palha. Não estava à venda. Era pra minha irmã.  `CUTSCENE.SUMICOS.O1`
- **Teo**: Se alguém achar, eu troco por... não. Só devolve.  `CUTSCENE.SUMICOS.O2`
- **Guto**: Na minha ala já são dois. Mmf. A galera tá achando que é trote.  `CUTSCENE.SUMICOS.G1`
- **Guto**: Trote que dura três noite não é trote. É preguiça de investigar.  `CUTSCENE.SUMICOS.G2`
- **Ícaro**: Tem... tem um ruído de noite, perto daqui. Como um arco passando na corda errada.  `CUTSCENE.SUMICOS.I1`
- **Ícaro**: Pode ser o vento. Eu... costumo acertar o tom. Dessa vez eu queria errar.  `CUTSCENE.SUMICOS.I2`
- **Cássio**: Ovo perdido? Quem cuida direito não perde. Fica a dica, de graça.  `CUTSCENE.SUMICOS.C1`
- **Guto**: De graça, ele. Anota aí que hoje vai nevar.  `CUTSCENE.SUMICOS.G3`
- **Madre Tessália**: Não briguem. Hoje eu durmo do lado dos ninhos. Ovo que ouve voz fica quieto.  `CUTSCENE.SUMICOS.T3`
- **Narração**: Ninguém fala em roubo. Ainda.  `CUTSCENE.SUMICOS.N2`

## Arrombamento (Dia 24, manhã)

- **Narração**: A porta da incubadora está caída, presa por uma dobradiça só.  `CUTSCENE.ARROMBAMENTO.N1`
- **Narração**: Palha por todo o chão. Ninhos frios. Nenhum estalo de casca, nenhum pio. Só a luz entrando.  `CUTSCENE.ARROMBAMENTO.N2`
- **Madre Tessália**: Eu cochilei. Um bocadinho só... um bocadinho. Perdonami, piccoli.  `CUTSCENE.ARROMBAMENTO.T1`
- **Madre Tessália**: Veio ver o seu? Vem. Devagar. Cuidado onde pisa.  `CUTSCENE.ARROMBAMENTO.T2`

*Se sumiu o seu segundo ovo:*

- **Narração**: O seu ninho. A palha ainda guarda o formato do ovo de {especie}. Está frio.  `CUTSCENE.ARROMBAMENTO.M1`
- **Madre Tessália**: Ele já conhecia a sua voz. Ontem à noite se mexeu quando eu falei o seu nome.  `CUTSCENE.ARROMBAMENTO.M2`

*Se sumiu o ovo da Agatha:*

- **Narração**: O ninho do ovo de {especie} que a Agatha deixou com você. A palha ainda guarda o formato.  `CUTSCENE.ARROMBAMENTO.A1`
- **Madre Tessália**: Os seus estão onde você deixou. Esse... esse era o dela.  `CUTSCENE.ARROMBAMENTO.A2`

*Em qualquer caso:*

- **Narração**: Embaixo da palha, um bilhete amassado. Letra apressada, sem assinatura.  `CUTSCENE.ARROMBAMENTO.N3`
- **Narração**: “Os do Fim valem o dobro.” *(destaque vermelho)*  `CUTSCENE.ARROMBAMENTO.BILHETE`
- **Narração**: Você alisa o papel com cuidado. O bilhete foi para a Biblioteca do Caderno.  `CUTSCENE.ARROMBAMENTO.N4`
- **Madre Tessália**: Valem o dobro... Quem escreve isso conta ovo como quem pesa batata.  `CUTSCENE.ARROMBAMENTO.T3`
- **Agatha**: Vim correndo. É verdade? Levaram... ai, não.  `CUTSCENE.ARROMBAMENTO.G1`

*Se sumiu o seu segundo ovo:*

- **Agatha**: Era o que eu te dei. {nome}, eu sinto muito. Ele confiava em você, e eu também.  `CUTSCENE.ARROMBAMENTO.G2`

*Se sumiu o ovo da Agatha:*

- **Agatha**: O meu. Eu deixei com você pra ficar seguro... e você não tem culpa. Ouviu? Nenhuma.  `CUTSCENE.ARROMBAMENTO.G3`

*Em qualquer caso:*

- **Agatha**: A gente faz o quê agora?  `CUTSCENE.ARROMBAMENTO.ESC`
  - Resposta: A gente acha. Eu não vou desistir desse ovo.  `CUTSCENE.ARROMBAMENTO.ESC_POS`
    - **Agatha**: Então são quatro pernas procurando. E as minhas não cansam.  `CUTSCENE.ARROMBAMENTO.R_POS`
  - Resposta: Primeiro, ver quem sabe de alguma coisa.  `CUTSCENE.ARROMBAMENTO.ESC_NEU`
    - **Agatha**: Certo. Perguntar antes de acusar. Minha casa devia tentar um dia.  `CUTSCENE.ARROMBAMENTO.R_NEU`
  - Resposta: Se eu pegar quem fez isso...  `CUTSCENE.ARROMBAMENTO.ESC_NEG`
    - **Agatha**: Eu entendo. Só pega primeiro a pessoa certa.  `CUTSCENE.ARROMBAMENTO.R_NEG`
- **Madre Tessália**: Ovo levado com cuidado ainda está quente em algum canto. Quem leva pra vender não quebra.  `CUTSCENE.ARROMBAMENTO.T4`

## Pista 1: Shaula (Dia 25, manhã)

- **Profa. Shaula**: A incubadora. Você esteve lá. Me diga o que viu.  `CUTSCENE.SHAULA.S1`
- **Profa. Shaula**: Porta caída, palha, ninho vazio. Ótimo. Isso é o que queriam que você visse.  `CUTSCENE.SHAULA.S2`
- **Profa. Shaula**: Agora o que você não viu. Casca quebrada? Pena arrancada? Ovo esmagado no escuro?  `CUTSCENE.SHAULA.S3`
- **Profa. Shaula**: Nada. Quem levou sabe segurar ovo. E não teve pressa.  `CUTSCENE.SHAULA.S4`
- **Profa. Shaula**: Sua vez. Faça uma pergunta que valha o meu tempo.  `CUTSCENE.SHAULA.ESC`
  - Resposta: A porta caiu antes ou depois de abrirem a tranca?  `CUTSCENE.SHAULA.ESC_TRANCA`
    - **Profa. Shaula**: Depois. A tranca está inteira, aberta por chave. A porta quebrada é teatro.  `CUTSCENE.SHAULA.R_TRA`
  - Resposta: Quem ganha com um ovo que vale o dobro?  `CUTSCENE.SHAULA.ESC_LUCRO`
    - **Profa. Shaula**: Quem tem comprador antes de ter o ovo. Isso não se arranja no dormitório sem um sobrenome.  `CUTSCENE.SHAULA.R_LUC`
  - Resposta: Quem estava acordado naquela hora?  `CUTSCENE.SHAULA.ESC_HORA`
    - **Profa. Shaula**: Pergunte a quem escuta em vez de dormir. Tem um corven afinando a noite inteira.  `CUTSCENE.SHAULA.R_HOR`
- **Profa. Shaula**: Três coisas: quem tinha chave, quem sabia quais ninhos, quem anda dizendo que vai ter lucro.  `CUTSCENE.SHAULA.S5`
- **Profa. Shaula**: Não acuse ainda. Suspeita sem prova é só antipatia bem vestida.  `CUTSCENE.SHAULA.S6`

## Pista 2: Ícaro (Dia 25, noite)

- **Ícaro**: Você veio. Eu... escrevi o que ouvi naquela noite. Em compasso, é como eu lembro.  `CUTSCENE.ICARO.I1`
- **Ícaro**: Terceiro sino. Depois três passos. O primeiro, pesado, marcial, assobiando como quem já ganhou.  `CUTSCENE.ICARO.I2`
- **Ícaro**: O segundo, leve e exato. Não erra um tempo. Parou diante de cada porta, contando.  `CUTSCENE.ICARO.I3`
- **Ícaro**: O terceiro quase não soa. Só uma voz baixa, que respondia com outra pergunta.  `CUTSCENE.ICARO.I4`

*Se sumiu o seu segundo ovo:*

- **Ícaro**: No ninho do seu, o primeiro parou. O segundo disse: "Esse."  `CUTSCENE.ICARO.I5`

*Se sumiu o ovo da Agatha:*

- **Ícaro**: No ninho da Agatha, o primeiro parou. O segundo disse: "Esse."  `CUTSCENE.ICARO.I6`

*Em qualquer caso:*

- **Nyx**: Ouvindo atrás das paredes? E quem garante que ouviu a parede certa?  `CUTSCENE.ICARO.Y1`
- **Ícaro**: Essa... essa cadência. Não. Eu não vou dizer um nome por causa de um ritmo.  `CUTSCENE.ICARO.I7`
- **Ícaro**: Mas a música não muda de dono no meio. Se ouvir os três juntos de novo, eu reconheço.  `CUTSCENE.ICARO.I8`

## Pista 3: Guto (Dia 26, manhã)

- **Guto**: Senta. Mmf. Ouvi um negócio e se eu não contar eu engasgo.  `CUTSCENE.GUTO.G1`
- **Guto**: Ontem o Valmont pagou bolo pra mesa inteira. Ele. Pagando. Bolo.  `CUTSCENE.GUTO.G2`
- **Guto**: Perguntei se era aniversário. Disse que em breve ia ter o dobro. Dobro de quê? Eu falei bolo!  `CUTSCENE.GUTO.G3`
- **Guto**: E a Aster chutou a canela dele por baixo da mesa. Eu vi porque tava catando farelo.  `CUTSCENE.GUTO.G4`
- **Liriel**: Que adorável. Uma reunião de investigadores com farelo no colarinho.  `CUTSCENE.GUTO.L1`
- **Cássio**: Perdeu alguma coisa? Que pena. Tem gente que nasce pra guardar, tem gente que nasce pra ter.  `CUTSCENE.GUTO.C1`
- **Guto**: Viu? Viu a cara? ... Peraí. Eu falei isso alto, né? Falei.  `CUTSCENE.GUTO.G5`
- **Guto**: Três coisinha não é prova. Mas junta a da Shaula, a do Ícaro e a minha, e o cheiro fica forte.  `CUTSCENE.GUTO.G6`

*Se sumiu o seu segundo ovo:*

- **Guto**: Seja quem for, pegou o seu ovo. Tu não vai atrás disso sem mim.  `CUTSCENE.GUTO.G7`

*Se sumiu o ovo da Agatha:*

- **Guto**: Seja quem for, mexeu com a tua amiga. Tu não vai atrás disso sem mim.  `CUTSCENE.GUTO.G8`
