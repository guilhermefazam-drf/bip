# Aviso de versão nova

*[← Índice das funcionalidades](../features.md)*

A app pergunta em cada arranque, e depois uma vez por dia, se há uma versão mais recente, e avisa uma vez por versão. Nunca descarrega, instala nem se substitui: quem atualiza és tu.

**Verificação** (`UpdateStore`, `updateCheckEnabled`, ligada por omissão)
- Um `GET` anónimo a `api.github.com/repos/guilhermefazam-drf/bip/releases/latest`, sem o `gh` nem conta. O pedido tem cabeçalhos fixos: não leva a versão da app, a do macOS, o idioma nem qualquer identificador.
- Uma verificação em cada arranque; com a app a correr, no máximo uma com sucesso em 24 h. Depois de uma falha, tenta de novo passada 1 h.
- A primeira começa 20 s depois do arranque. Não há pedidos com o ecrã desligado, o Mac a dormir ou a sessão bloqueada.
- Só contam versões publicadas e finais, comparadas número a número (1.10.0 é mais recente do que 1.9.0).
- Cópias de desenvolvimento (`DRTestCopy`) e o modo de demonstração não verificam.
- Sem ligação, ou com o GitHub a recusar, não há aviso nem erro na ilha. Só uma resposta que a app não entenda fica no registo de erros.

**Aviso**
- A mini ilha desce com «BIP 1.5.0 disponível», se estiver ligada, uma só vez por versão. Segue os [canais](./alerts.md) e o «Não incomodar»; não entra no histórico nem no sino.

**O que fica**
- Enquanto houver uma versão por instalar, o rodapé da ilha tem o botão «Nova versão 1.5.0», que abre a página da versão (desliga-se em «Destacar a versão nova na ilha»).
- Também o menu da barra tem «Versão 1.5.0 disponível…» no topo, que abre a página da versão.
- Definições → Acerca e diagnóstico → «Atualizações»: a versão instalada, «Ver versão», «Copiar comando» (`git pull && scripts/install.sh`), «Verificar agora» (funciona com a verificação automática desligada e diz o motivo se falhar) e o interruptor.

**Limitações**
- A página da versão é construída a partir do número, nunca lida da resposta.
- Sem autenticação, o GitHub limita os pedidos por endereço de rede: numa rede muito usada a verificação pode falhar durante algum tempo.
- Se o repositório passar a privado ou mudar de nome, a verificação automática deixa de avisar sem o dizer; «Verificar agora» mostra o erro.

Para experimentar sem rede: `DR_ISLAND_DEMO=1 DR_ISLAND_FAKE_UPDATE=9.9.9` (não grava preferências).
