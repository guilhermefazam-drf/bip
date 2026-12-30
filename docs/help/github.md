# Ligar o GitHub

O BIP usa a ferramenta `gh` para **ler** os teus pull requests. Não guarda a tua palavra-passe nem o token.

## 1. Instalar o gh

Se tiveres o Homebrew, corre no Terminal:

```
brew install gh
```

Sem Homebrew, descarrega o instalador em [cli.github.com](https://cli.github.com).

## 2. Iniciar sessão

```
gh auth login
```

- Escolhe **GitHub.com** e depois **HTTPS**.
- Escolhe **Login with a web browser** e segue o código que aparece.

## 3. Permissão para gists

Só é precisa se quiseres guardar a configuração no teu gist:

```
gh auth refresh -s gist
```

## Problemas frequentes

- **O gh está instalado mas o BIP não o encontra:** indica o caminho em Definições → GitHub → Avançado.
- **PRs de uma organização não aparecem:** autoriza a sessão para essa organização na página do GitHub (SSO).

Depois volta ao BIP e carrega em «Verificar de novo».
