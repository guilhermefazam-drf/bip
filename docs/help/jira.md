# Ligar o Jira

O BIP **só lê** o Jira: nunca cria, altera, comenta nem apaga nada.

## 1. Criar um token

Abre [a página de tokens da Atlassian](https://id.atlassian.com/manage-profile/security/api-tokens), cria um token e copia-o.

## 2. Preencher a ligação

- **Site:** o endereço do Jira da tua empresa, por exemplo `empresa.atlassian.net`.
- **Email:** o da tua conta Atlassian.
- **API token:** cola o token e carrega em «Guardar».

O token fica apenas no Keychain deste Mac.

## Problemas frequentes

- **Email ou token inválidos:** confirma o email da conta e cria um token novo se o antigo expirou.
- **Site inválido:** usa só o endereço, com `https` ou sem nada à frente.

Depois volta ao BIP e carrega em «Verificar de novo».
