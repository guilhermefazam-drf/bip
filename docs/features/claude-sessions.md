# Sessões do Claude Code

*[← Índice das funcionalidades](../features.md)*

Card «Sessões» (`IslandBlock.sessions`, `showSessions`, desligado por omissão): o que cada sessão do Claude Code deste Mac está a fazer, com aviso quando uma fica à tua espera ou acaba um trabalho longo. Só lê: nunca responde, autoriza, para ou altera uma sessão.

**O que mostra**
- Uma linha por sessão: a pasta onde corre (o projeto), o nome, o estado e há quanto tempo está assim. Cada estado tem um símbolo próprio, além da cor.

| Estado | Quando |
|---|---|
| à tua espera | pede autorização, fez uma pergunta ou tem outra janela por responder (a dica da linha diz qual) |
| falhou | a tarefa em segundo plano acabou com erro |
| a trabalhar | está a responder ou a correr comandos |
| terminou | está parada. O Claude Code não distingue uma que acabou de uma interrompida ou acabada de abrir |

- Ordem: à tua espera, falhou, a trabalhar, terminou; dentro de cada estado, a mudança mais recente primeiro. Até 5 linhas; o resto conta-se em «+2 não listadas».
- O que terminou ou falhou sai do card 1 h depois. As tarefas antigas em segundo plano que o Claude Code ainda lista, já sem processo, não chegam a entrar.
- O Claude Code não diz quando o estado mudou: uma sessão que já estava aberta na primeira leitura aparece sem tempo até mudar.
- O cabeçalho diz quantas esperam por ti ou, sem nenhuma, quantas trabalham.

**Clicar numa linha** (`SessionOpener`)
- Traz para a frente a app onde a sessão corre (terminal, editor ou a app Claude), mas não o separador: sobe pelos processos-pai até encontrar uma app com janelas e, se não houver, pergunta ao macOS que app é responsável pelo processo.
- Uma sessão em segundo plano não tem janela: o clique copia `claude attach <id>` e a linha diz «Copiado». O id só é aceite com letras, números e hífen.
- Sem app (tmux, SSH ou um processo que entretanto acabou), a linha diz «Não encontrei a app desta sessão».

**Avisos** (`sessionAlerts`, ligado por omissão; Definições → Avisos → «Sessões do Claude Code»)
- Avisa sempre que uma sessão passa a esperar por ti, e quando termina ou falha depois de mais de 1 minuto seguido de trabalho. A primeira leitura nunca avisa.
- Passar de uma pergunta para um pedido de autorização, sem trabalho pelo meio, é a mesma espera: só avisa uma vez.
- Usa os [canais](./alerts.md) que tiveres ligados. Com a mini ilha desligada, Definições → Cards sugere ligá-la.
- Depois de o Mac estar bloqueado ou a dormir, só avisa das que ficaram à espera.
- Um aviso retido (ecrã inteiro) não aparece se entretanto respondeste.
- **Anel âmbar junto ao notch:** fica visível enquanto houver uma sessão à espera, também se já esperava quando a app abriu. Abrir a ilha não o apaga. Vem a seguir aos pontos de atenção e dos avisos por ver, e distingue-se deles por ser vazio. Fora do notch, a barrinha mostra antes uma mão e o número de sessões. Desliga-se com os avisos.

**Leitura** (`SessionsStore`, `SessionsClient`, `SessionsPolling`)
- `claude agents --json --all`, a forma que o Claude Code documenta para outros programas: de 9 em 9 s, ou de 3 em 3 s com a ilha aberta. Só com o card ligado e visível no layout.
- Para com o ecrã desligado, o Mac a dormir ou bloqueado. Se falhar, a espera duplica até 60 s, e a última lista fica esbatida; uma falha não avisa nem apaga o anel.
- Corre com um `PATH` fixo, fora de qualquer projeto, sem as variáveis `CLAUDE*` herdadas e com o tráfego opcional e as atualizações do Claude Code desligados. Limite de 10 s por leitura.
- Sem o Claude Code, ou com uma versão sem este comando, o card diz o que falta. Testado com a 2.1.358.

**Privacidade**
- O nome da sessão pode dizer em que estás a trabalhar: só fica em memória e só aparece na ilha. Não entra nas preferências, no histórico, na cópia de segurança nem no registo de erros. A notificação do macOS leva só o projeto.
- Não lê pedidos, respostas nem código, nem muda a configuração do Claude Code.

**Render de teste**
- Em modo demo as sessões são fictícias (liga o card com o argumento `-showSessions YES`). `DR_ISLAND_SESSIONS=busy|empty|missing|old|failed` mostra os outros estados, e `real` lê as deste Mac. `DR_ISLAND_PEEK=sessionWaiting|sessionDone|sessionFailed` simula os avisos.
