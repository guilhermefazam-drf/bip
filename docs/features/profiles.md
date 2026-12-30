# Perfis

Várias configurações da ilha com nome (por exemplo «Dev» e «Review»), que se trocam à mão. Há sempre pelo menos um; quem nunca criar um não nota diferença.

## Gerir (Definições → Perfis)

- **Criar:** começa como cópia do perfil ativo e passa a ser o ativo. Nomes repetidos ganham um número.
- **Renomear:** grava com Enter ou ao sair do campo.
- **Apagar:** pede confirmação; o último não se apaga. Apagar o ativo passa ao seguinte.
- Com dois ou mais perfis, o título da janela de Definições diz qual está ativo.

## Trocar

- Na ilha: botão no canto esquerdo do topo (e no cartão lateral), com o nome; em ilha estreita mostra só a inicial. Abre uma lista. Não aparece com um só perfil nem em «Editar».
- Atalho de teclado opcional (desligado por omissão), que passa ao perfil seguinte e não pode repetir os outros dois atalhos.
- A app nunca troca sozinha.
- Trocar durante «Editar» (só pelo atalho ou pelas Definições) faz «Cancelar» e «Repor» passarem a referir o perfil que entrou.

## O que cada perfil guarda (`ProfileScope`)

- Cards e disposição: colunas, lugares, cards ocultos e ligados, ordem dos destaques.
- Tema, Estilo, Tamanho, Letra e Liquid Glass.
- Conteúdo: PRs a rever, aprovações do Jira, semana e previsão do Claude, dono nas linhas, mostrador, linhas e ordem do Jira, e a aba em que o Git e o Jira abrem («Abrir em»: Automático, Meus/Tasks ou A rever/Aprovações; a preferida só se usa quando tem itens).
- Avisos: acontecimentos e canais.

Ficam iguais em todos: ligações e contas, filtros do GitHub e do Jira, horas de silêncio, PRs silenciados, atalhos do rodapé e de teclado, ecrãs.

## Regras

- As preferências vivas são as do perfil ativo; os outros guardam uma cópia. Uma mudança só afeta o ativo.
- **Lê-se o que qualquer perfil precisa** (PRs a rever, menções, Jira, sprint, backlog, aprovações, sessões); o ativo só decide o que mostra e do que avisa. Trocar não faz avisos sobre o que já tinha sido lido.
- Um acontecimento desligado no ativo mas ligado noutro perfil entra no histórico **em silêncio**: aparece na lista e no resumo, sem contar no sino, sem ponto, mini ilha, som ou notificação (`AlertRouting`).
- Perfis e ativo (`profiles`, JSON) e o atalho (`profileHotKey`) vão na cópia das definições. Com a cópia ligada, trocar de perfil num Mac troca também nos outros.
- Uma lista guardada que não se consiga ler vai para o registo de erros, e a app segue com um perfil «Predefinido» com as definições atuais.

## Mudar o nome

Em Definições → Perfis, «Editar» transforma o nome num campo, com «Guardar» e «Cancelar».
