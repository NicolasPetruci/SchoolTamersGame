# Story 10.1: falas por cena

Gerado a partir das cenas. Edite os textos em `data/localization/ui.csv` (coluna pt_BR). `{nome}`, `{raca}`, `{classe}`, `{criatura}` e `{limite}` são preenchidos pelo jogo.

## 1. Embarque (criação do aluno)

- **Mãe**: {nome}, olha só pra você. Uma ilha inteira esperando... e eu aqui contando meias.  `CUTSCENE.EMB.MAE1`
- **Pai** (ambição: maior domador): Maior do mundo, é? Então comece cuidando bem da primeira criatura. O resto vem depois.  `CUTSCENE.EMB.PAI_0`
- **Pai** (ambição: militar): Farda, continência, comando... Só não deixe ninguém mandar no seu coração.  `CUTSCENE.EMB.PAI_1`
- **Pai** (ambição: estudante comum): Não precisa voltar herói, não. Volte com histórias, e já está ótimo.  `CUTSCENE.EMB.PAI_2`
- **Mãe**: Tem três pães e um bilhete na mochila. Abra só quando chegar, senão a gente chora aqui mesmo.  `CUTSCENE.EMB.MAE2`
- **Narração**: O balão sobe devagar. Lá na frente, a escola: uma ilha de pedra, vapor e éter, nas costas do dragão Zéfiro.  `CUTSCENE.EMB.NARR`
- **Montclair**: Bem-vindos a bordo. Sou Aurélio Montclair. Dirijo esta casa... quando ela deixa.  `CUTSCENE.EMB.DIR1`
- **Montclair**: Zéfiro carrega a ilha. Nós carregamos uns aos outros. A boa cavalaria começa pela sela bem ajustada... e pela paciência.  `CUTSCENE.EMB.DIR2`
- **Montclair**: Nesta ilha ninguém monta sozinho. Nem eu, nem Zéfiro, nem você.  `CUTSCENE.EMB.DIR3`

## 2. Ovo inicial

- **Madre Tessália**: Shh, piccolo... tem gente nova. Devagar com os passos.  `CUTSCENE.OVO.T1`
- **Madre Tessália**: Sou Tessália. Cuido dos ovos, dos filhotes e de quem acha que não precisa de cuidado.  `CUTSCENE.OVO.T2`
- **Madre Tessália**: Quatro cascas, quatro temperamentos, todas por um fio. Não escolha a mais bonita: escolha a que você aguenta acordar de madrugada.  `CUTSCENE.OVO.T3`
- *(tela de escolha do ovo)*
- **Madre Tessália**: Allora, olha quem chegou! {criatura} já nasceu com fome, como todo mundo aqui.  `CUTSCENE.OVO.T4`
- **Madre Tessália**: Se outro ovo cair na sua mão, traga para a incubadora. Ovo não choca de saudade.  `CUTSCENE.OVO.T5`
- **Madre Tessália**: Agora vá ver o pátio. Coraggio!  `CUTSCENE.OVO.T6`

## 3. Provocação (Dia 2, tarde)

- **Cássio**: Então é você a novidade da bolsa? {nome}... {classe}, {raca}. Li a lista. Foi uma leitura curta.  `CUTSCENE.PROV.C1`
- **Liriel**: Cássio, que grosseria. É admirável chegar tão longe com tão pouco.  `CUTSCENE.PROV.L1`
- **Nyx**: E o que será que o tão pouco esconde?  `CUTSCENE.PROV.N1`
- **Cássio**: Nada a dizer? Bolsista costuma ter a língua mais treinada que a criatura.  `CUTSCENE.PROV.ESC`
  - Resposta negativa do jogador: “Melhor treinar a língua que viver do nome do pai.”  `CUTSCENE.PROV.ESC_NEG`
    - **Cássio**: Cuidado. O nome do meu pai abre e fecha portas nesta ilha.  `CUTSCENE.PROV.R_NEG`
  - Resposta neutra do jogador: “Cada um chega como pode.”  `CUTSCENE.PROV.ESC_NEU`
    - **Liriel**: Que modéstia encantadora. Quase dá para esquecer de onde veio.  `CUTSCENE.PROV.R_NEU`
  - Resposta positiva do jogador: “Estamos na mesma turma. Prazer.”  `CUTSCENE.PROV.ESC_POS`
    - **Nyx**: Mesma turma... ou a mesma jaula?  `CUTSCENE.PROV.R_POS`
- **Guto**: Ô, Valmont! (mastigando) Vai procurar um espelho e deixa em paz quem acabou de chegar!  `CUTSCENE.PROV.G1`
- **Cássio**: Que seja. O cheiro de bolacha ficou insuportável.  `CUTSCENE.PROV.C2`
- **Guto**: Liga não. Latem bonito, mas latem. Quer uma bolacha? Só tem meia.  `CUTSCENE.PROV.G2`

## 4. Primeira aula (Dia 3, manhã)

- **Prof. Dabih**: Sentem. Não vou repetir. Já repeti por vinte anos.  `CUTSCENE.AULA.D1`
- **Prof. Dabih**: Ensino guerra para que vocês reconheçam uma antes que ela comece. Heroísmo é matéria de quem não voltou.  `CUTSCENE.AULA.D2`
- **Prof. Dabih**: A cota: quatro aulas por semana. Faltou, é advertência. Com {limite} advertências, a escola recolhe suas criaturas.  `CUTSCENE.AULA.D3`
- **Guto**: (baixinho) E se a aula for na hora do lanche?  `CUTSCENE.AULA.G1`
- **Prof. Dabih**: Então você lancha com fome de saber, Pedreira.  `CUTSCENE.AULA.D4`
- **Prof. Dabih**: O calendário está no seu caderno. Olhem hoje. Cansaço eu aceito; surpresa, não.  `CUTSCENE.AULA.D5`

## 5a. Nascimento (antes do nome)

- **Madre Tessália**: Ferma! Não mexa em nada... olha a casca.  `CUTSCENE.NASC.T1`
- **Narração**: Um estalo. Depois outro. Alguém lá dentro decidiu que hoje é o dia.  `CUTSCENE.NASC.NARR`
- **Madre Tessália**: Chegue perto. A primeira voz que ele ouvir, vai querer ouvir de novo.  `CUTSCENE.NASC.T2`

## 5b. Nascimento (depois do nome)

- **Madre Tessália**: Benvenuto, {criatura}. Shh... agora já sabe o próprio nome.  `CUTSCENE.NASC.T3`
- **Madre Tessália**: A casca fica para trás; a companhia fica para a vida toda. Cuidem um do outro.  `CUTSCENE.NASC.T4`

## Lembrete (Dia 6, manhã, ovo fora da incubadora)

- **Madre Tessália**: Aí está você! Um passarinho me contou que tem um ovo seu esfriando por aí.  `CUTSCENE.OVOD6.T1`
- **Madre Tessália**: Na verdade, foi o ovo. Passe na incubadora hoje, sim? Ele escuta, mesmo antes de sair.  `CUTSCENE.OVOD6.T2`

## Calendário (título e resumo de cada beat)

- **Os três herdeiros**: Cássio, Liriel e Nyx vieram medir quem chegou.
- **Primeira aula**: O professor Dabih explica a cota da semana.
- **Ovo esquecido**: Madre Tessália pede que o ovo vá para a incubadora.
