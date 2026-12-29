# Como publicar o School Tamers no Steam

Este passo a passo é para quem é dono da conta. O que envolve pagar, aceitar
contrato, entrar na conta ou enviar arquivos é sempre feito por essa pessoa.

Os pontos marcados com **(conferir no site do Steamworks)** vieram de memória e
não foram verificados: a Valve muda preços, prazos e telas. O site é
<https://partner.steamgames.com>.

## 1. Conta de parceiro, taxa e AppID

1. Entre em <https://partner.steamgames.com> e faça o cadastro de parceiro
   (Steam Direct), como pessoa ou como empresa.
2. Preencha os dados de identidade, imposto e banco.
3. Pague a taxa por jogo. Era de 100 dólares, devolvida depois de um valor mínimo
   de vendas **(conferir no site do Steamworks)**.
4. Depois da aprovação, crie o jogo. O Steam dá o **AppID** (número do jogo).
   Há um prazo de espera entre pagar e poder lançar, de cerca de 30 dias
   **(conferir no site do Steamworks)**.

## 2. Trocar o AppID no jogo

Hoje o jogo usa o 480, que é o AppID de testes da Valve (Spacewar).

- Troque o número num lugar só: `const APP_ID` em
  `systems/net/steam_service.gd`.
- Não é preciso `steam_appid.txt`: o jogo passa o AppID ao iniciar o Steam. Se
  criar esse arquivo para testar alguma ferramenta, ele é só de desenvolvimento e
  nunca vai na build (o script de build recusa).
- Com o AppID próprio, confira o PvP de novo: salas, conexão entre dois PCs e o
  placar (`school_tamers_ranked`). Veja no site se o placar precisa ser criado ou
  configurado antes **(conferir no site do Steamworks)**.

## 3. Depósito (depot)

No painel do jogo, em SteamPipe > Depots, crie um depósito para Windows 64 bits
e anote o **DepotID** (costuma ser o AppID mais 1) **(conferir no site do
Steamworks)**. Em Instalação > Opções de inicialização, aponte para
`SchoolTamers.exe`, só Windows. Publique essas configurações no painel.

## 4. Gerar a build

Uma vez só: no editor do Godot 4.7.2, instale os modelos de exportação
(Editor > Gerenciar Modelos de Exportação). São um download grande.

Depois, na raiz do projeto:

```powershell
powershell -ExecutionPolicy Bypass -File tools/build/build.ps1 -AppId SEU_APPID -DepotId SEU_DEPOTID
```

A build sai em `..\builds\<versão>` (fora do repositório):

- `game\`: exatamente o que vai para o Steam;
- `steam\`: os arquivos `.vdf` já preenchidos;
- `resumo.txt`: o que foi gerado e conferido;
- `logs\`: para quando algo falha.

A versão vem de `config/version` em `project.godot`. Sem `-AppId` e `-DepotId`,
gera a build sem os `.vdf`. Com `-PackOnly`, gera e confere só o pacote de
conteúdo, sem precisar dos modelos.

## 5. Enviar

1. Baixe o Steamworks SDK no site do parceiro. O `steamcmd` fica em
   `tools\ContentBuilder\builder\` **(conferir no site do Steamworks)**.
2. Numa janela do terminal, nessa pasta:

   ```powershell
   .\steamcmd.exe +login SUA_CONTA +run_app_build "CAMINHO\builds\0.10.0\steam\app_build.vdf" +quit
   ```

3. Digite a senha e o código do Steam Guard na hora. Não grave senha em arquivo
   nem no repositório.

O envio sobe a build, mas não a põe em nenhuma branch (`SetLive` fica vazio).

## 6. Testar por uma branch com senha

1. Em SteamPipe > Builds, crie uma branch (por exemplo `teste`) com senha.
2. Coloque a build enviada nessa branch.
3. No Steam, abra as propriedades do jogo > Betas, digite a senha e escolha a
   branch **(conferir no site do Steamworks)**.
4. Teste num PC sem o Godot:
   - instalar e jogar 15 minutos;
   - jogo novo, salvar, fechar, carregar e lutar;
   - os três idiomas, sons, luzes, controle e tela cheia;
   - N, P, G, H, C e F3 não fazem nada;
   - a primeira abertura é rápida;
   - com o Steam fechado, o jogo abre e o multiplayer explica o motivo;
   - PvP entre duas contas.

Só depois ponha a build na branch `default`, que é a de quem compra.

## 7. Itens da loja

Tudo isto é pedido no painel; tamanhos e quantidades **(conferir no site do
Steamworks)**:

- imagens de capa (cápsulas) em vários tamanhos, biblioteca e ícones;
- pelo menos 5 capturas de tela e, de preferência, um vídeo;
- descrição curta e longa (pt-BR, inglês e italiano);
- idiomas, gênero, marcadores, suporte a controle e a multiplayer;
- classificação por idade (questionário de conteúdo);
- preço e data de lançamento;
- se houver conteúdo feito com IA, a declaração pedida pela Valve.

A página e a build passam por revisão da Valve, que leva alguns dias. A página
"em breve" precisa ficar no ar um tempo mínimo antes do lançamento, cerca de 2
semanas **(conferir no site do Steamworks)**.

## 8. Requisitos para a página da loja

| Item | Valor proposto | Situação |
|---|---|---|
| Sistema | Windows 10 ou 11, 64 bits | proposto; só foi desenvolvido no Windows 11 |
| Processador | Core 2 Quad 2,7 GHz | alvo do projeto, **não medido** |
| Memória | 4 GB | alvo do projeto, **não medido** |
| Vídeo | GeForce GTX 660 | alvo do projeto, **não medido** (o jogo usa o renderizador Forward+, que pede Vulkan ou Direct3D 12) |
| Tela | 1280×720 ou maior | janela padrão do jogo |
| Disco | tamanho da pasta `game` | veja o `resumo.txt` da build completa |
| Rede | só para o PvP, com o Steam aberto | |

Meça numa GTX 660 (ou parecida) antes de publicar os requisitos.

## 9. O que precisa de decisão do autor

- Conta como pessoa ou empresa, e o nome de desenvolvedor e de publicadora (o
  `.exe` está sem nome de empresa nem direitos autorais em `export_presets.cfg`).
- Preço, data, países e classificação por idade.
- Ícone: o atual é o ovo de `tools/art/build_icon.gd`.
- Avisos de licença de terceiros (Godot, GodotSteam, Steamworks, Lit, Dialogue
  Manager, fontes com licença OFL e o que veio de loja de assets). As licenças
  das fontes já vão no pacote; falta decidir onde mostrar as demais, por
  exemplo numa tela de créditos.
- Assinar o executável (sem assinatura, o Windows pode avisar quem abrir fora do
  Steam).
- Steam Cloud: fora da v1.0 pela arquitetura.
- Reabrir pelo Steam quem rodar o `.exe` direto (`restartAppIfNecessary`): hoje
  o jogo não faz isso.