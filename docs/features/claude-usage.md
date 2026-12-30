# Claude — utilização e regras de uso

*[← Índice das funcionalidades](../features.md)*

**Fonte**
- Token OAuth do Claude Code lido do Keychain (`Claude Code-credentials`, via `/usr/bin/security`; aceita hex). Fica em memória (`ClaudeTokenCache`) e só volta a ser lido quando falta, quando expira dentro de 1 min (`expiresAt`, em ms) ou quando a API o recusa (401/403). Um token guardado que é recusado é lido de novo e o pedido repete uma vez, porque o Claude Code pode tê-lo renovado; um token recusado nunca fica guardado. O «Testar» das Definições lê sempre do Keychain.
- `GET https://api.anthropic.com/api/oauth/usage` com header `anthropic-beta: oauth-2025-04-20`, timeout 15s.
- Janelas `five_hour` (sessão) e `seven_day` (semana): `utilization` 0–100 + `resets_at` (o parser tolera 6 casas decimais).
- Extras (`UsageExtras`): créditos de uso (`extra_usage.is_enabled`, gasto em `spend.used`), a semana por produto (`seven_day_breakdown.rows`, só os acima de 0%) e promoções: qualquer campo de topo com «promo» no nome ou acabado em «_offer» que venha preenchido (hoje vêm todos `null`, mesmo com o limite 2x ativo; a API não diz o multiplicador). `DR_ISLAND_USAGE_TRACE=1` escreve a resposta crua no stderr, para ver campos novos.
- **Semana redefinida** (`WeeklyReset.isEarly`): se a semana da leitura anterior ainda não tinha chegado à data de reset e a nova leitura aponta para outra data (mais de 1 h de diferença), a Anthropic redefiniu-a antes do tempo. A hora fica guardada (`usageWeeklyEarlyResetAt`) e, durante esse dia, a linha «Semana» do bloco Claude mostra «redefinida». Um reset normal (data já passada) não conta.
- Linha «Semana» do bloco Claude: etiquetas «redefinida» (acento) e «promoção» (âmbar); a dica diz quando foi redefinida, que campos de promoção vieram, a semana por produto e se os créditos de uso estão ligados (com o gasto).
- O token nunca é guardado nem registado.

> [!warning] Endpoint não documentado
> Pode mudar sem aviso.

**Erros**: `noCredentials`, `unauthorized` (401/403), `rateLimited` (429), `http`, `network`, `invalidResponse`.
- No 429 lê `Retry-After` (segundos ou data HTTP) ou headers `anthropic-ratelimit*reset`; só valores >0 e <24h; usa o máximo.
- O limite do endpoint é por token. Quando o Claude Code renova o token (por exemplo ao abrir uma sessão), o antigo, que a app guarda em memória, pode ficar preso em 429. Por isso, um 429 com o token em cache relê o Keychain e, se o token mudou, repete logo o pedido com o novo (`UsageClient.fetch`). Enquanto está bloqueada após um 429, a app relê o Keychain a cada ciclo (≤60s) e, se o token mudou, levanta o bloqueio e volta a perguntar à API (`UsageClient.tokenChanged`), em vez de ficar na estimativa até reiniciar.

**Valor oficial como reserva** (desligado por omissão; Definições → Claude → Avançado)
- O Claude Code entrega à *status line* as percentagens da sessão de 5 h e da semana. Ao ligar, e depois de confirmar, a app antepõe um pequeno script de captura ao comando da *status line* em `~/.claude/settings.json` (`StatusLineInstaller`). O teu comando fica escrito por inteiro, recebe a mesma entrada e continua a funcionar mesmo que o BIP seja apagado. Sem *status line* anterior, o terminal não mostra nada de novo.
- Antes de alterar, a app guarda uma cópia em `~/Library/Application Support/DrIsland/settings.json.backup` (só o utilizador a lê). Só muda o texto da *status line*; o resto do ficheiro fica igual. Com JSON inválido, sem permissão, com uma *status line* de formato desconhecido (incluindo o script de captura mexido à mão), com o `settings.json` a ligar para um ficheiro que não existe ou alterado a meio, não muda nada e diz porquê.
- Desligar repõe o que estava. Se a *status line* tiver sido mudada entretanto, a app não lhe toca e diz onde está a cópia.
- O script grava em `usage.json`, na mesma pasta, só as percentagens, as horas de reinício e a hora de receção. Várias sessões escrevem no mesmo ficheiro: na mesma janela, um valor mais baixo vem de uma sessão parada e é ignorado.
- **Quando é usado** (`UsageFallback`, sessão e semana em separado): só se a leitura atual falhar, o valor tiver até 30 min, a janela ainda não tiver reiniciado, for mais recente do que a última leitura com sucesso e, na mesma janela, não ficar abaixo dela (uma sessão parada volta a entregar números antigos). Caso contrário, tudo como antes (estimativa local na sessão, ou o último valor). O card e o bloco dizem «valor oficial · há N min», sem «≈». Não conta para o histórico, a previsão nem a calibração, e não gera avisos de nova sessão nem de semana redefinida.
- Limites: só há dados com o Claude Code no terminal, em planos pagos e depois da primeira resposta de cada sessão. Uma *status line* definida no `.claude/settings.json` de um projeto sobrepõe-se nessa pasta. A opção vale só para este Mac e não vai na cópia das definições.

**Cores**: níveis normal / aviso (âmbar) / crítico (vermelho).

| Limiar | Default | Regra |
|---|---|---|
| Âmbar | ≥60% | slider 10–100, passo 5 (o vermelho tem o mesmo intervalo) |
| Vermelho | ≥85% | nunca abaixo do âmbar |

**Limite semanal diário**: a barra "Semana" está dividida nos 5 dias úteis da janela semanal (20% cada; fins de semana não somam). A marca branca é o que se pode ter gasto *agora*: dias úteis já terminados × 20% + a parte de hoje proporcional ao tempo de trabalho (8 h a partir da hora de início, configurável em Claude → Horário de trabalho, por omissão 09:00; 1 h de almoço a meio, 4 h depois do início, em que a marca pára; antes do início conta 0 e depois do fim conta o dia inteiro), com mínimo de 1 hora de trabalho para não dividir por zero; o que sobra de dias anteriores acumula. A cor usa os mesmos limiares âmbar/vermelho da sessão, aplicados a `uso semanal ÷ permitido até hoje` (`WeeklyPace`). Sem `resets_at`, usa a % semanal simples.

**Refresh**

| Parâmetro | Valor |
|---|---|
| Intervalo | default 120s (60–600s) |
| Mínimo entre pedidos | 1 a cada 20s |
| "Atualizar agora" | debounce 3s; ignora cache/bloqueio, mas NÃO corta um bloqueio ditado pelo servidor |
| Após arranque | leitura em cache recente evita pedido |
| Após falhas | backoff exponencial base×2^(falhas-1), máx 600s |
| Após 429 | espera do servidor (+2s); sem cabeçalho, 5 min a duplicar até 15 min; entretanto mantém estimativa fresca a cada ≤60s |

**Estados**: loading, ok, noCredentials, unauthorized, offline, rateLimited.
- Se uma atualização falha, mantém a última leitura (esbatida).
- Cache local em UserDefaults (só números); janela já reiniciada → 0.

**Estimativa local** (fallback, ligada por defeito)
- Usada quando a API está limitada ou offline. Estima a % a partir dos transcripts do Claude Code (`~/.claude/projects/**/*.jsonl`, só leitura, últimos 14 dias, cache por ficheiro path+mtime+size). Um transcript que só cresceu (o Claude Code acrescenta linhas) é lido a partir de onde a leitura anterior parou, só até à última linha completa; um mais curto do que antes é lido de novo por inteiro. `LogLineParser` procura nos bytes e salta de `"usage":{` em `"usage":{`: as linhas sem uso nem chegam a ser separadas.
- Tokens contados = input + output + cache_creation (cache reads fora).
- Deduplicação por `message.id|requestId`.
- Blocos de 5h começam à hora certa da 1ª mensagem; novo bloco se passa o fim ou há >5h sem atividade.
- Limite (100%) por prioridade:
  1. manual (definição, tokens/sessão; 0 = automático);
  2. calibrado (a partir de leitura real da API ≥3%; recalibra no máx. a cada 10 min);
  3. maior bloco passado;
  4. desconhecido (sem fração).
- Uma estimativa só pelo histórico não substitui leitura real com <30 min.
- A UI mostra "≈" quando é estimativa. Botão **Calibrar** nas definições (escreve a % real do `/usage`).

**Previsão de esgotamento** ("esgota às HH:mm")
- Usa leituras da última hora (máx. 60 amostras); precisa de ≥10 min de histórico e crescimento ≥1 ponto percentual.
- Só mostra se o ETA for antes do reset; amostras reiniciam quando a % desce.
- Toggle `showForecast` (default ligado).

**Nova sessão**
- Leitura real cujo fim da janela é >10 min posterior ao anterior (ou antes sem janela). A 1ª leitura e as estimativas não contam.
- Dispara animação da borda (flash; com a mini ilha visível, o cometa corre no contorno dela, ver [Avisos e alertas](./alerts.md)) e "mini ilha" "Nova sessão do Claude iniciada" (nunca vai para o histórico nem conta como não visto).

**Histórico do uso** (card «Uso do Claude · 14 dias»): pico diário (sessão e semana) dos últimos 60 dias guardado; o gráfico é uma linha com área dos últimos 14 dias, com um ponto por dia na cor do nível, hoje maior e com brilho e a semana anterior esbatida. Um dia sem leituras (sem uso, ou com a app fechada) fica a zero (bloco "Histórico", default desligado).

**Estado no card**: só aparece quando há algo a dizer (a atualizar, estimado, sem ligação, sessão expirada, API limitada); com a leitura em dia, o «ao vivo» está só no cabeçalho da ilha.

**Medidor**: barra ou anel (Definições → Claude → «Medidor da sessão»). Mostra % usada, "Sessão · 5 h", tempo até ao reset (formatos "agora", "Xm", "Xh YYm", "Xd Yh") e "Semana %" (`showWeekly`, default ligado).

**Borda**: espessura 1–8pt (default 3), ligar/desligar. A base é uma linha neutra, com o uso do Claude (verde, âmbar ou vermelho) por cima. Enquanto toca música, e só então, a base passa a um degradê do tema, azul, roxo e rosa (`IslandPalette.glow`; mais fosco no Neutro), com um brilho à volta (`RingHalo`); os dois são só decorativos e apagam-se quando ela para. O brilho fica atrás da ilha para só iluminar para fora: na parte gasta tem a cor do estado do Claude, no resto as cores do degradê; sem ligação fica vermelho e com o Pomodoro fica com a cor da fase. Animação a cada leitura fresca e na nova sessão. Só visível com borda ligada, ilha fechada e sem app em ecrã inteiro.
- Definição `musicAurora` («Aurora com música», Definições → Aparência → Borda do notch; default ligado): desligada, a música não dá cor, brilho nem aurora à borda.
- Definição `borderAnimation` («Aurora animada», no mesmo sítio; default ligado): o degradê corre devagar (7 s por volta) e o brilho da música respira, até 30 imagens por segundo, em Core Animation (`FlowingGradient`). Só se mexe com música a tocar. Fica parada com «Reduzir movimento» e enquanto a borda está escondida.
- Definição `claudeUpdateAnimation` («Brilho a cada leitura do Claude», Definições → Aparência → Borda do notch; default ligado): só toca com a borda ligada, a ilha fechada, sem app em ecrã inteiro e sem a mini ilha visível (o anel fica escondido). Opções vizinhas na mesma secção: «Cometa quando começa uma sessão nova» (`claudeNewSessionAnimation`); o aviso de nova sessão está em Definições → Avisos.
