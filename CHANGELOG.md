# Changelog

Todas as alterações relevantes. O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-PT/1.1.0/) e as versões seguem o `VERSION`. O detalhe por funcionalidade está em [docs/features/changelog.md](docs/features/changelog.md).

## [Por publicar]

## [1.10.0] — 2026-12-30

### Adicionado
- Menu «Monitores» na barra de menus, para desligar a ilha num monitor e deixá-la nos outros.
- Sete cards de gestão: objetivo da sprint, âmbito que entrou, onde se espera, tempo de ciclo, repetentes, higiene e bugs antigos.
- Na «Gestão», os botões «Copiar resumo para a daily» e «Copiar balanço da sprint (retro)».
- Aviso «Sprint em risco», uma vez por dia útil: a previsão não fecha, entra âmbito ou há tasks bloqueadas ou paradas. Desliga-se em «Avisos».

### Alterado
- Cada card da «Gestão» diz a sua conclusão em grande e os gráficos passaram ao estilo «Brilho»: área no burndown, barras no fluxo, colunas coloridas nos bugs e na velocity.

## [1.9.0] — 2026-12-30

### Adicionado
- Perfis da ilha, cada um com os seus cards, aparência, conteúdo e avisos.
- Assistente de arranque dentro da ilha: ligações, armazenamento, cards e perfis.
- No modo «Editar», um painel compacto com colunas, tema e tamanho, «Repor», «Cancelar» e «Guardar».
- Uma pega na ilha aberta para a arrastar sem ⌘.

### Alterado
- A ilha arrastada para uma borda sai dela com cantos de encaixe.
- Fora do notch, a barrinha fechada deixa de ter números e passa a metade do comprimento.
- Rodapé maior, que cresce com o tamanho do texto; o player ganha a onda e o brilho, e a aurora do notch fica mais discreta.
- O uso do Claude passa a um gráfico em linha, «Uso do Claude · 14 dias».
- O sino balança quando há avisos novos.

## [1.8.3] — 2026-12-29

### Alterado
- A app procura versões novas em cada arranque; o aviso continua a sair uma só vez por versão.
- O botão «Nova versão» passa do topo para o rodapé da ilha.

## [1.8.2] — 2026-12-29

### Adicionado
- Havendo versão nova, um botão no topo da ilha, ao lado do «ao vivo», abre a release no GitHub (desliga-se em Acerca).

## [1.8.1] — 2026-12-29

### Adicionado
- O logótipo do BIP (um balão com um batimento) no rodapé da ilha.
- Um «bip-bip» de monitor de hospital no arranque, desligado por omissão; liga-se em Geral.

### Alterado
- Novo logótipo e ícone: um balão de fala com um batimento.
- Arranque maior: o BIP ao centro, com o «bip» no fim, e a Doutor Finanças discreta no canto.
- O anel de sessão do Claude à tua espera passa de azul a amarelo.

### Corrigido
- O coelho fica verde quando o CodeRabbit aprovou e o PR não tem outro CI (antes ficava cinzento).

## [1.8.0] — 2026-12-29

### Adicionado
- Logótipo do BIP: novo ícone da app e arranque com «BIP by Doutor Finanças».
- A versão que está a correr, no rodapé da ilha, ao lado do logótipo da Doutor Finanças.

## [1.7.0] — 2026-12-29

### Alterado
- A app passa a chamar-se **BIP** (antes Dr Island). As definições, o token do Jira e as cópias de segurança mantêm-se. Ao instalar pelo DMG, apaga a app «DrIsland» antiga de Aplicações.

## [1.6.0] — 2026-12-29

### Adicionado
- Aviso «CodeRabbit a rever», quando ele começa num commit novo teu; segue a opção do «CI a correr».
- Aviso «CodeRabbit reviu», quando ele acaba de rever um commit novo teu e não tem mais nada a dizer.
- Opção Aparência → «Aurora com música», para não mostrar a aurora.

### Alterado
- A ilha abre da mesma forma em todos os ecrãs: sem notch deixa de esperar 0,4 s com o rato parado e segue a «Espera antes de abrir».
- Para arrastar a ilha é agora preciso carregar em ⌘ em qualquer ecrã (com «Expandir ao passar o rato» desligado não é preciso).
- No notch, a onda e o botão da música dão lugar a uma aurora por baixo, para não taparem os menus.
- Os custos passam a euros, com câmbio editável (0,93 por omissão).
- No Bento, o player passa para o centro do rodapé, com capa, anterior e seguinte.
- Mais movimento com a ilha aberta: realce e clique nas linhas e botões, separadores e listas em movimento, cards que descem ao abrir e conteúdo que recolhe ao fechar. Com «Reduzir movimento», nada se desloca.
- A velocidade das animações por omissão sobe de 1,6× para 2,4×.
- A «Gestão» deixa de ter os dois pontos ao fundo; muda-se de página pelo ícone do gráfico ou a deslizar.
- Cada linha do resumo do dia diz quantos eventos do mesmo PR ou task estão por trás dela.
- O browser e os podcasts aparecem mais depressa ao começar a tocar.

### Corrigido
- O check do CodeRabbit deixa de contar como CI, por isso já não há «CI passou» sem o CI ter corrido.
- O card «Memória» diz que a percentagem de cada app é CPU.

## [1.5.0] — 2026-12-28

### Adicionado
- Card «Containers»: os containers do Docker por projeto do Compose, para arrancar, parar e reiniciar, com as portas a um clique do browser. Vem desligado; liga-se em Definições → Cards.
- Card «Memória»: as apps que mais pesam no Mac, para as pausar, retomar e fechar. Vem desligado; liga-se em Definições → Cards.
- A ilha fechada reage quando o rato chega ao notch e abre 0,1 s depois, para não abrir quando o rato só vai a passar. A espera ajusta-se em Aparência → Avançado, e há uma opção, desligada, para um toque no trackpad.
- Os cards entram um a um quando a ilha abre, sem desfoque.
- Valor oficial do Claude como reserva: quando a leitura do uso falha, a app pode mostrar o valor que o Claude Code entrega à *status line*. Vem desligado; liga-se em Definições → Claude → Avançado e altera a *status line* do Claude Code, com confirmação.
- Aviso de versão nova: uma vez por dia a app pergunta ao GitHub se há uma mais recente e avisa uma vez. Não descarrega nem instala. Desliga-se em Definições → Acerca e diagnóstico.
- Card «Sessões»: o que cada sessão do Claude Code está a fazer, com aviso quando uma espera por ti ou acaba um trabalho longo, e um anel junto ao notch enquanto houver alguma à espera. Vem desligado; liga-se em Definições → Cards.

### Alterado
- O resumo do dia mostra uma linha por PR ou task, com o estado mais recente, o dia e a hora, e conta desde a última vez que viste a ilha.

### Corrigido
- O resumo do dia repetia o dia de trabalho anterior.
- As tuas próprias ações no Jira deixaram de avisar como novidade.
- A app podia fechar-se sozinha ao desenhar as linhas de PRs e tasks.
- No card de PRs, as linhas com etiqueta e task do Jira podiam aparecer cortadas à direita.
- A app podia deixar de abrir com o Mac depois de se abrir outra cópia dela.
- Ao abrir, quando a mola passava do tamanho final, os cantos de baixo da ilha ficavam quadrados por um instante.

## [1.4.0] — 2026-12-24

### Adicionado
- Ilha arrastável: podes levá-la para qualquer borda do ecrã (no notch, com ⌘). Em cima ou em baixo fica uma barrinha com os números do dia; numa lateral, uma coluna fina. A posição fica guardada por ecrã e repõe-se em Definições → Geral.
- Enquanto a arrastas, um contorno mostra onde vai encaixar; ao largar, voa até lá com a velocidade do gesto e muda de forma pelo caminho. Respeita «Reduzir movimento».

### Corrigido
- Com música a tocar, a barra de progresso do card da música gastava perto de um quinto de um núcleo do processador com a ilha aberta.
- O ponto que pulsa no burndown gastava cerca de um terço de um núcleo do processador enquanto a ilha estivesse aberta, mesmo depois de voltar à vista geral. Agora pulsa três vezes e para.
- A primeira leitura dos transcripts do Claude, em cada arranque, gasta cerca de 7 vezes menos processador.
- Abrir e fechar a ilha gasta cerca de 10 % menos processador.

## [1.3.0] — 2026-12-24

### Adicionado
- Música com a ilha fechada: enquanto toca, a ilha cresce para a esquerda com uma onda animada e um botão de pausa. Desliga-se em Definições → Cards.
- Enquanto toca música, a borda do notch ganha um degradê em movimento e um brilho à volta, com o uso do Claude por cima. A animação desliga-se em Definições → Aparência.
- Definições → Cards: um só interruptor por card, com a coluna e a ordem. Se a fonte estiver desligada, a linha diz qual e leva até lá.
- Claude, GitHub e Jira mostram nas Definições o estado da ligação e o que falta.
- «Tamanho da letra» em Definições → Aparência, de 100 % a 140 %: as linhas, os cards e a largura da ilha crescem com ela.
- «Máximo de PRs por lista» em Definições → GitHub, de 1 a 50.
- Os PRs mostram a sua task do Jira, com o ícone do Jira e as iniciais do estado; clicar nela abre a task.

### Alterado
- Definições reorganizadas: 11 páginas em vez de 16, por grupos. Nenhuma opção desapareceu e as escolhas de cada um mantêm-se; as raras ficam em «Avançado», no fim de cada página.
- «Dia» e «Histórico» passam a «Atividade», também no menu da barra; a cópia de segurança passa para Geral.
- No modo «Editar», o olho também volta a ligar um card desligado nas Definições.
- A app nota logo quando o Spotify ou a Música começam, pausam ou mudam de faixa.
- Os PRs aparecem em dois grupos, «Pendentes de aprovação» e «Falta merge», cada um com o seu «+N mais».
- Cada PR e cada task ocupam uma só linha, também em Normal. Nas tasks, a chave vem antes do título, os story points são só o número («n/a» sem estimativa) e o estado aparece com as iniciais.
- As aprovações de um PR passam de «1/2» para selos: verde para quem já aprovou, apagado para quem falta.
- O coelho (CI e CodeRabbit) tem cor também no tema Neutro.
- O máximo de tasks do Jira vai de 1 a 50. Nos PRs e nas tasks, o valor por omissão é 10, e ao expandir aparecem todos os que foram lidos.
- No tema Neutro, os pontos de aviso ficam mais afastados do texto.

### Corrigido
- Com a música desligada, o card continuava na ilha com «Nada a tocar».
- Ao fechar a ilha, a borda reaparecia com atraso; agora cresce a partir do notch.
- A cor do PR ligado a uma task não batia certo com a do coelho no card de PRs.
- O máximo de tasks cortava também as tasks da sprint e as da label `2nd_review`.
- Um PR ou uma task que entra ou sai da lista só por causa do limite deixa de gerar avisos falsos («fechado», «novo review», «task nova»).
- A largura da ilha mostrada nas definições ignorava o estilo Bento.

## [1.2.1] — 2026-12-23

### Alterado
- A mini ilha volta à largura anterior (320 pt); a da 1.2.0 ficava grande demais.

## [1.2.0] — 2026-12-23

### Adicionado
- Aviso «PR aberto» quando abres um PR, com o estado do CI e os conflitos; depois de um push, o CI volta a avisar mesmo que acabe entre duas leituras.
- Com o GitHub, o Jira ou o Claude a falhar, o cabeçalho diz há quanto tempo foi a última leitura («GitHub há 40 min»); os cards de PRs e do Jira dizem também porquê.
- Acessibilidade: o VoiceOver lê por inteiro as linhas de PRs e tasks, os números do Bento e o texto dos avisos.

### Alterado
- Em Normal, as linhas de PRs e tasks têm duas alturas: o título em cima, com a largura toda, e por baixo a chave, os pontos, o PR e o estado. Compacto continua com uma só linha.
- O card Jira deixa de repetir as tasks do card Sprint: com o Sprint visível, mostra só as que estão fora da sprint e, se não houver nenhuma, não aparece.
- As sprints fechadas contam o trabalho até ao momento em que foram fechadas; muda a Velocity, a média e o «cumpre N% do plano».
- Chaves, números de PR e eixos com mais contraste; pontinhos das páginas, atalhos e setas da sprint mais fáceis de acertar.
- Mini ilha mais larga, e o «ao vivo» só no cabeçalho.

### Corrigido
- Com «Abrir ao passar o rato» desligado, fechar a ilha pelo atalho rebentava a app, e uma ilha aberta pelo atalho fechava-se sozinha. Os cliques à volta dela voltam a chegar às outras apps.
- «Review pedido» podia repetir-se, e «PR merged» perder-se.
- O histórico de avisos ignorava um segundo aviso do mesmo tipo no mesmo PR ou task.
- Com o card Sprint escondido em «Editar», as aprovações da sprint não apareciam em lado nenhum.
- Os valores do burndown apareciam abaixo do eixo.
- O primeiro card de cada coluna aparecia com o topo cortado, e o anel do Claude tocava no título.
- A percentagem da semana do Claude tinha cores diferentes em Camadas e em Bento.

## [1.1.3] — 2026-12-22

Junta as versões 1.1.0, 1.1.1 e 1.1.2, que foram retiradas.

### Adicionado
- Sino de avisos no cabeçalho, nos dois temas: conta os avisos de hoje por ler, destaca-se e dá um salto; a lista fecha ao clicar fora e fechá-la marca-os como lidos.
- Ocultar e voltar a mostrar blocos da ilha: o olho em cada card no modo «Editar» e um interruptor por bloco em Definições → Layout, com o mesmo estado (guardado no layout e no gist). O bloco oculto mantém o lugar.
- Interruptor **Liquid Glass** (macOS 26+) em Aparência.
- Bloco Claude: etiquetas «redefinida» e «promoção», semana por produto e créditos de uso na dica.
- `scripts/test.sh`: compila e testa só com as Command Line Tools, sem o Xcode.

### Alterado
- «A rever» mantém os PRs onde te pediram review até os aprovares; os aprovados saem.
- Só dois temas: **Clássico** (padrão) e **Neutro**; saem Meia-noite, Aurora e Claro.
- Os azuis partem do azul da Doutor Finanças (`#0099CC`), mais fosco no Neutro.
- No Neutro, cards e linhas têm menos espaço à volta, para caber mais.
- Cabeçalho em três grupos (estado, sino, ações).
- A ilha ocupa no máximo 70% da altura do ecrã; acima disso as colunas fazem scroll.
- Atalhos no rodapé; sai o dock centrado.
- Gráfico de eventos do dia desligado por omissão.
- O resumo do dia espera por leituras bem-sucedidas do GitHub e do Jira.
- O Jira não faz pedidos quando nada na ilha o usa.
- Splash de arranque e ícone da app novos.
- Registo de erros com menos ruído.

### Corrigido
- Pico de memória no arranque: a leitura dos transcripts do Claude deixa de o fazer subir para mais de 400 MB.
- O botão «resumo» aparecia quase sempre vazio; agora mostra o dia de hoje.
- As colunas cortavam o fundo do último card; agora crescem com o conteúdo.

### Removido
- O bloco «Avisos recentes», a faixa de eventos e o número «Avisos»: os avisos passam para o sino.

## [1.0.1] — 2026-12-18

### Alterado
- GitHub só de leitura: todas as chamadas ao `gh` passam pelo `GitHubReadOnlyGuard` (só `gh api`, `GET`/`HEAD` e GraphQL `query`); a única escrita permitida é o gist de backup da própria app.
- Jira só de leitura mais estrito: recusa também pedidos com corpo em stream e cabeçalhos que mudam o método.
- Código formatado com `swift-format` (configuração em `.swift-format`).
- Licença MIT (`LICENSE`), `CONTRIBUTING.md` e este `CHANGELOG.md`.

### Corrigido
- O `gh` podia ficar à espera para sempre com várias leituras ao mesmo tempo; já não herda o stdin da app nem um `GH_TOKEN` do ambiente.

### Testes
- Mais testes do Core (cliente do Jira, BoardParser, avisos, OneDriveBackup, GistSyncClient, guarda do GitHub e fronteira só de leitura): 399 → 482.

## [1.0.0] — 2026-12-17

### Adicionado
- Primeira versão distribuída como DMG, pelas Releases do GitHub.
- Gestão da sprint, story points e modelos de linha, PRs ligados às tasks e regra de aprovação com o CodeRabbit.
- Avisos do CodeRabbit e de reviews, ordenação das tasks do Jira e dos PRs, PRs numa só linha.
- Documentação por funcionalidade em `docs/features/`.

### Alterado
- Código organizado em pastas por domínio e funcionalidade; recursos do pacote em `Packaging/`.
- `.claude/`, `.agents/` e `docs/superpowers/` deixam de ser versionados.

## [0.2.0] — 2026-12-11

### Alterado
- Desempenho com a ilha fechada: leituras espaçadas, fontes paradas com o Mac a dormir, token do Claude em memória e transcripts lidos só na parte nova.
- Avisos: a mini ilha desce só no ecrã do rato e fica retida sobre apps em ecrã inteiro; «CI a correr» tem interruptor próprio, desligado.
