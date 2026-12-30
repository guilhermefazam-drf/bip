# Persistência e segurança

*[← Índice das funcionalidades](../features.md)*

- Token do Claude: lido do Keychain do Claude Code e guardado só em memória; nunca escrito nem registado.
- Versão nova: um `GET` anónimo por dia à release mais recente do repositório no GitHub, sem cookies, cache nem identificadores ([Aviso de versão nova](./updates.md)).
- Valor oficial do Claude (desligado por omissão): é o único caso em que a app escreve num ficheiro de outra ferramenta, o `~/.claude/settings.json`, depois de confirmação e com cópia; só muda o comando da *status line* ([Claude](./claude-usage.md)). Da entrada da *status line* só se guardam percentagens e horas.
- Token do Jira: só no Keychain (`com.fazam.token-island` / `jira-api-token`), com cache em memória.
- GitHub: sem tokens na app; usa o `gh` autenticado.
- UserDefaults: preferências e estado (cache do uso, baselines de PRs/Jira, mutes, estado do foco, não vistos, `alertsReadAt` (quando os avisos foram lidos pela última vez, para o número do sino; só neste Mac, fora da cópia no gist), `briefingLastSeen`, `briefingEmptyRetry` e `usageWeeklyEarlyResetAt`, estes dois só neste Mac). As preferências têm cópia no gist (ver «Definições no gist»).
- Sprints fechadas: um JSON por sprint em `~/Library/Application Support/DrIsland/sprints/`, com as chaves, **títulos**, pontos e histórico de estados das tasks. Só neste Mac; a área de transferência só recebe texto quando se carrega em «Copiar».
- Transcripts do Claude Code: só leitura.
- Containers: o `docker` só recebe quatro comandos (listar, arrancar, parar, reiniciar), com o id e o nome validados; ver [Containers](./containers.md).
- Memória: os sinais a outras apps saem só de `ProcessControl` (pausar, retomar e fechar; nunca forçar), que confirma o processo antes de cada um. `pausedProcesses` guarda o que está em pausa, só neste Mac; ver [Memória](./memory.md).
- Sessões do Claude Code: a app só corre `claude agents --json --all`. O nome das sessões fica só em memória; ver [Sessões do Claude Code](./claude-sessions.md).
- Jira: só https.
