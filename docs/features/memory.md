# Memória

*[← Índice das funcionalidades](../features.md)*

Card «Memória» (`IslandBlock.memory`, `showMemory`, desligado por omissão): as apps que mais pesam no Mac, com botões para as pausar e fechar.

**O que mostra**
- As 5 apps com mais memória, com os processos auxiliares somados na app a que pertencem (as páginas do Safari contam para o Safari). Processos sem app juntam-se pelo nome («node · 13»); os do Claude Code aparecem como «Claude Code».
- Entram também, sempre, as apps pausadas a partir do card e até 2 que gastem um núcleo inteiro ou mais: podem travar o Mac com pouca memória.
- Memória: a mesma conta do Monitor de Atividade (`phys_footprint`). Processador («CPU 277 %»): percentagem de um núcleo desde a leitura anterior, somada em todos os processos da app, por isso pode passar de 100 %. É a escala do Monitor de Atividade; a dica da linha di-la em núcleos («2,8 dos 10 do Mac»).
- Cor do ponto: verde; âmbar a partir de 50 % de um núcleo; vermelho a partir de 100 %; vazio em pausa.
- Cabeçalho: a pressão da memória segundo o macOS (normal, alta ou crítica) e a percentagem livre.
- Com o rato sobre o card a ordem não muda, para um clique não apanhar outra app.

**Pausar e retomar**
- Para a app inteira (`SIGSTOP`/`SIGCONT`). Em pausa não gasta processador nem responde a cliques, **mas a memória continua ocupada**: só fechar a devolve.
- Se só parte dos processos estiver em pausa (abriu outro `node` depois), a linha diz «1 de 3» e o botão retoma os que faltam.
- O Dr Island retoma tudo o que pausou ao sair, ao desligar ou esconder o card e ao desligar a ilha. Depois de um crash ou de «Reiniciar Dr Island», retoma ao abrir (`pausedProcesses`: número e hora de início de cada processo).
- No OrbStack, Docker, Rancher e Podman Desktop pede confirmação: os containers param também.
- Um Spotify ou Música em pausa deixa de ser lido pelo card da Música, que ficaria à espera da resposta.

**Fechar**
- Pede sempre confirmação na linha, que passa ao fim de 5 s ou ao fechar a ilha. Usa o «Sair» normal da app; num processo sem janela, `SIGTERM`. Uma app em pausa é retomada antes. Nunca força.
- Se ao fim de 10 s continuar aberta, a linha diz «Ainda aberta: quer guardar?».

**O que não deixa fazer**
- Sem botões: o Dr Island e o que ele lança, o Finder, a Dock e o resto do macOS (`/System`, `/usr/libexec`…). As apps que vêm com o Mac, como o Mail e o Safari, são como as outras.
- Sem «Pausar»: apps que intercetam o rato ou o teclado (como a da Logitech), porque o cursor podia ficar preso.

**Leitura** (`MemoryStore`, `ProcessSampler`, `MemoryPolling`)
- Diretamente do macOS (`libproc`), sem lançar processos. Só com a ilha aberta e o card ligado e visível: ao abrir, 1 s depois (o processador precisa de duas leituras) e a cada 5 s. Não há avisos com a ilha fechada.
- Os processos de outros utilizadores e os do sistema que pedem administrador não são visíveis. Se o culpado for um deles, só se vê a pressão alta.
- Em modo demo o card tem dados fictícios e os botões só mudam o que ele mostra. `DR_ISLAND_MEMORY=busy` mostra todos os estados de uma linha; `real` lê os processos deste Mac, e aí os botões também são a sério.
