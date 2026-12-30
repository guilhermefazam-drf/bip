# Música

*[← Índice das funcionalidades](../features.md)*

- Bloco "Música" (`showMusic`, default ligado). Lê a música a cada 4 s só com a ilha aberta (e logo ao abrir); fechada, a cada 30 s, ou 10 s com a música à vista na ilha fechada; com os ecrãs a dormir ou bloqueados não lê (`MusicPolling`). Uma leitura igual à anterior (mesma faixa, estado e capa, posição onde a anterior já estaria, ±2 s) não é guardada, para não redesenhar a ilha. Os scripts AppleScript ficam compilados em cache.
- O Spotify e a Música avisam quando começam, pausam ou mudam de faixa (`DistributedNotificationCenter`, só escuta) e a app lê logo. Para as outras fontes (browsers, podcasts), a app escuta quando cada processo começa ou para de tocar (`AudioOutputMonitor`, CoreAudio; não lê áudio nem pede permissão; macOS 14.2+) e lê logo e 1,5 s depois, mesmo com outra app a usar a saída (ex.: Teams). Se a app que toca já estava a tocar ou a usar o microfone, ou em macOS 14.0/14.1, fica a leitura periódica: até 30 s a mostrar e 10 s a recolher.
- **Música com a ilha fechada** (`musicIndicator`, default ligado; Definições → Cards → «Música com a ilha fechada»):
  - **Ecrã com notch:** aurora por baixo do notch, com manchas das cores da borda, a meia intensidade, que se movem devagar (`AuroraGlow`; Core Animation, parada com «Reduzir movimento» ou «Aurora animada» desligada; desliga-se toda em Definições → Aparência → «Aurora com música»). Não há onda nem botão, para não tapar os menus; os controlos estão na ilha aberta. Precisa da borda ligada.
  - **Ecrã sem notch:** a ilha cresce para a esquerda da pílula com uma onda animada e o botão de pausa (`PlayingWing`, DrIslandCore; `PlayingWingView`, `PlayingBars`). O título, o anterior e o seguinte ficam na ilha aberta.
  - **Player do rodapé** (Bento, ilha aberta): a mesma onda, entre o título e os controlos, e um brilho suave atrás com as cores da aurora, para se ver de onde vem o efeito. O brilho só aparece a tocar e com «Aurora com música» ligada, e só se mexe com «Aurora animada» e sem «Reduzir movimento».
  - Ao pausar nesse botão, ele passa a play e fica 15 s, para se poder retomar; depois a ilha volta ao tamanho normal. Se a pausa vier de outro sítio (o leitor, as teclas), volta logo.
  - A onda são 7 barras simétricas com o degradê da borda. É uma animação, não segue o som. É feita em Core Animation, por isso não gasta CPU da app; em pausa encolhe para pontos e com «Reduzir movimento» fica parada.
  - Sem notch, só essa zona recebe cliques com a ilha fechada (`NotchGeometry.wingRect`); passar lá o rato não abre a ilha, que abre na pílula.
  - A borda ganha um degradê e um brilho à volta enquanto a música toca, com «Aurora com música» ligada, independentemente desta opção (ver [Uso do Claude](./claude-usage.md)).
  - A borda, o pulso dos avisos e o ícone de sincronização seguem o contorno: ao fechar a ilha, borda e zona da música crescem juntas, com a mesma curva.
  - A zona da música recolhe com a ilha ou a mini ilha abertas e em ecrã inteiro.
  - Precisa do card «Música» ligado, porque com ele desligado a app não lê a música. Nos browsers, o botão usa as teclas de música, que pedem a permissão de Acessibilidade.
- Fontes: Spotify e Música (AppleScript; só consulta apps já a correr para não as lançar; pede permissão de Automação) e qualquer outra fonte via Now Playing do sistema (Brave, Safari, podcasts), lido por helper dentro de `/usr/bin/perl`.
- Desde macOS 15.4 só processos Apple-signed respondem; numa execução `swift run` sem helper essa fonte não existe.
- Prefere o que está realmente a tocar. Mostra título, artista, capa (só https, ou bytes do sistema) e barra de progresso que avança entre polls.
- Controlos: play/pausa, anterior/seguinte via teclas de media (`MediaKeys`; pode precisar de Acessibilidade). Clique abre a app de origem.
- Vazio: uma só linha, "Nada a tocar".
