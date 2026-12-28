# Containers

*[← Índice das funcionalidades](../features.md)*

Card «Containers» (`IslandBlock.containers`, `showContainers`, desligado por omissão): os containers do Docker neste Mac, por projeto do Compose, com botões para arrancar, parar e reiniciar. Funciona com qualquer runtime que responda ao comando `docker` (OrbStack, Docker Desktop, Colima…).

**O que mostra**
- Uma linha por projeto, fechada por omissão: estado, nome e quantos serviços estão ativos («3/3»). Um clique abre os serviços, cada um com as portas publicadas (até duas; as outras na dica do «+N»). Clicar numa porta abre `http://localhost:<porta>`. Ao fechar a ilha, os projetos voltam a fechar.
- Os containers sem projeto ficam em «Outros», sem botões para o grupo.
- Ordem: primeiro os grupos com algo ativo, depois os parados; por nome dentro de cada parte, com «Outros» no fim da sua.
- Cor do ponto: verde ativo; âmbar a arrancar, a reiniciar, em pausa ou só em parte ativo; vermelho com a verificação de saúde a falhar (`unhealthy`); vazio parado.
- Um serviço que corre uma vez e acaba bem (outro serviço depende dele com `service_completed_successfully`, como uma migração) aparece «concluído» e não conta no total. Se falhar, conta como parado.
- Os restos de `docker compose run` já terminados não aparecem.

**Ações**
- Ativo: reiniciar e parar. Parado: arrancar. Projeto só em parte ativo: arrancar (os que faltam) e parar.
- Parar um projeto com mais de um container ativo pede confirmação na linha («Parar 3?»), que passa ao fim de 5 s ou ao fechar a ilha.
- Enquanto corre, a linha diz «a parar…»; se falhar, mostra o erro até o fechares ou repetires a ação. A ação continua com a ilha fechada. Limite de 180 s.
- As de projeto usam `docker compose --project-name <projeto> start|stop|restart`: o Compose encontra o projeto pelas etiquetas, sem precisar do ficheiro, e respeita a ordem das dependências.

**App a usar** (Definições → Containers, `containerRuntime`)
- «Automático» (por omissão) usa o contexto ativo do `docker`, como o terminal. «OrbStack» e «Docker Desktop» usam o contexto dessa app (`--context orbstack` / `desktop-linux`). Fica só neste Mac, fora da cópia no gist.
- Com o runtime parado, o card diz qual e tem o botão «Abrir», que arranca a app em segundo plano; lê de 2 em 2 s até ela responder (no máximo 90 s). Com ele ativo, o ícone no cabeçalho do card abre a janela da app.
- O Colima não tem app: a linha copia `colima start`. Sem `docker` no Mac, ou com a app escolhida por instalar, a linha leva às Definições.

**Leitura** (`ContainersStore`, `ContainersPolling`)
- `docker ps --all` só com a ilha aberta e o card ligado e visível: ao abrir e a cada 5 s. Com a ilha fechada, os ecrãs a dormir ou a sessão bloqueada não lê, por isso não há avisos de containers que caem.
- Se falhar, a espera cresce: 10, 20, 40 e 60 s. Cada leitura tem 10 s; passado isso é terminada («O Docker não responde») e a última lista fica à vista.
- Runtime parado e `docker` em falta não vão para o registo de erros. Uma falha a sério entra lá uma vez, até mudar ou passar.
- Não pede o tamanho nem a CPU e memória dos containers: são lentos de calcular (`docker stats` demora ~2 s).

**Segurança**
- O cliente (`ContainersClient`) só aceita um `DockerCommand`: listar, arrancar, parar e reiniciar. Não há forma de apagar, matar, limpar, correr ou entrar num container a partir da app.
- O id e o nome do projeto são validados antes de cada comando, para nenhum poder ser lido como uma opção. `ReadOnlyBoundaryTests` só deixa lançar processos nos ficheiros conhecidos.
- O `docker` corre com um `PATH` fixo, fora de qualquer pasta de projeto e sem as variáveis `COMPOSE_*`.

**Render de teste**
- Em modo demo o card tem dados fictícios e os botões só mudam o que ele mostra. `DR_ISLAND_CONTAINERS=stopped` mostra o runtime parado, `busy` mostra uma confirmação, um erro e uma ação a correr, e `real` lê o Docker deste Mac (aí os botões também são reais).
