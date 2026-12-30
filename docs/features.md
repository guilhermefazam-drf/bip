# BIP — documentação por funcionalidade (v1.10.0)

Este índice organiza as regras de negócio, os comportamentos e as limitações da BIP por tema. O conteúdo detalhado foi separado por funcionalidade para facilitar consulta e manutenção; as páginas preservam o inventário factual anterior.

## Visão geral

- [Visão geral e arquitetura](./features/overview-and-architecture.md)
- [Definições e valores por omissão](./features/settings-and-defaults.md)
- [Persistência e segurança](./features/persistence-and-security.md)

## Funcionalidades

| Funcionalidade | Documento |
|---|---|
| Claude: utilização, limites, estimativas e histórico | [Claude — utilização](./features/claude-usage.md) |
| Custos e tokens | [Custo e tokens](./features/cost-and-tokens.md) |
| Pull requests, reviews, CI e aprovações no GitHub | [Pull Requests — GitHub](./features/github-pull-requests.md) |
| Jira: tasks, sprint, aprovações e backlog | [Jira](./features/jira.md) |
| Música e controlos de reprodução | [Música](./features/music.md) |
| Temporizador Pomodoro | [Temporizador de foco](./features/focus-timer.md) |
| Containers do Docker por projeto, com arrancar, parar e reiniciar | [Containers](./features/containers.md) |
| Apps que mais pesam no Mac, com pausar e fechar | [Memória](./features/memory.md) |
| Sessões do Claude Code: o que cada uma está a fazer e quais esperam por ti | [Sessões do Claude Code](./features/claude-sessions.md) |
| Aviso de versão nova da app, sem descarregar nem instalar | [Aviso de versão nova](./features/updates.md) |
| Atalhos de apps e pastas de projeto | [Atalhos de desenvolvimento](./features/shortcuts.md) |
| Canais, regras, histórico e sincronização de avisos | [Avisos e alertas](./features/alerts.md) |
| Briefing diário e atividade ao longo do dia | [Resumo do dia e gráfico de eventos](./features/daily-summary-and-timeline.md) |
| Colunas, modo de edição, estilos, temas e acessibilidade | [Layout e aparência](./features/layout-and-appearance.md) |
| Assistente de arranque: ligações, onde guardar, cards e perfis | [Assistente](./features/onboarding.md) |
| Perfis com nome: cards, aspeto, conteúdo e avisos, trocados à mão | [Perfis](./features/profiles.md) |
| Arrastar a ilha para outra borda do ecrã (no notch, com ⌘) | [Ilha arrastável](./features/draggable-island.md) |
| Identificação do autor ou responsável nas linhas | [Marca de dono nas linhas](./features/row-owner-badge.md) |
| Métricas e gráficos da sprint | [Gestão da sprint](./features/sprint-management.md) |

## Referência e manutenção

- [Limitações conhecidas](./features/known-limitations.md)
- [Histórico de alterações documentadas](./features/changelog.md)
- [Testes e comandos de build](./features/tests-and-build.md)

Ao alterar comportamento, atualize a página da funcionalidade afetada e, se necessário, este índice e o [README](../README.md). O README é o guia de utilização rápida; estas páginas descrevem regras completas, defaults, intervalos, casos especiais e limitações.
