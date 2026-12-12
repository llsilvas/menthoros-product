# Spec delta: logout-session-termination

> Capability existente em parte: o app já encerra a sessão no Keycloak, mas não garante qual tela o
> usuário recebe depois. Este delta fixa o destino observável do logout e a proibição de reautenticar
> no retorno. Nenhum valor de credencial é usado; os testes de fluxo usam conta sintética e não
> tocam produção.
>
> **Gap:** GAP-185. **Change:** `fix-logout-redirect-to-login`.

## Requirement: Sair entrega a tela de login, não a página pública

Ao concluir o logout, o app DEVE apresentar a tela de login. O `post_logout_redirect_uri` NÃO DEVE
ser igual ao `redirect_uri` de login.

#### Scenario: A1 — destino do pós-logout é uma rota que serve login
- **Given** a configuração OIDC do app
- **When** a constante de pós-logout é lida
- **Then** ela difere de `redirect_uri` e aponta para uma rota que existe no roteador e renderiza a
  tela de login

#### Scenario: A2 — callback de login preservado
- **Given** a configuração OIDC do app
- **When** a constante de `redirect_uri` é lida
- **Then** ela é exatamente `${window.location.origin}/`
- **And** um teste falha se esse valor mudar

#### Scenario: A5 — login continua funcionando ponta a ponta
- **Given** um usuário anônimo na tela de login
- **When** ele se autentica e o provedor devolve na raiz com `code`
- **Then** a troca do código conclui e a sessão é aplicada, sem passar pela rota de pós-logout

## Requirement: O retorno de logout não restaura sessão

O app NÃO DEVE disparar `signinRedirect({ prompt: 'none' })` quando a navegação corrente é retorno de
logout. Nesse caso DEVE ir direto à tela de login.

#### Scenario: A3 — retorno de logout vai direto ao login
- **Given** a marca de retorno de logout presente no storage de sessão
- **When** o `AuthProvider` inicializa
- **Then** nenhuma chamada `prompt=none` é feita
- **And** a navegação resultante é a tela de login

#### Scenario: A4 — fluxo de restauração existente não regride
- **Given** ausência da marca de retorno de logout
- **When** o `AuthProvider` inicializa com sessão do provedor potencialmente viva
- **Then** o comportamento atual de restauração é preservado

#### Scenario: N1 — storage indisponível
- **Given** `sessionStorage` que lança na escrita
- **When** o usuário faz logout
- **Then** o retorno ainda leva à tela de login
- **And** não há navegação em laço

#### Scenario: N2 — logout repetido
- **Given** que o usuário já saiu e a página já navegou
- **When** o logout é disparado novamente
- **Then** nenhuma navegação em laço ocorre
- **And** nenhuma marca órfã permanece

#### Scenario: N3 — provedor devolve autenticação no retorno de logout
- **Given** a marca de retorno de logout
- **When** a URL de retorno traz `code` em vez de encerramento
- **Then** o app não aplica sessão a partir desse retorno

#### Scenario: N5 — PWA reaberto sem rede após logout
- **Given** a marca de retorno de logout e `navigator.onLine === false`
- **When** o app inicializa
- **Then** o destino é a tela de login

#### Scenario: N6 — convite pendente não é sequestrado
- **Given** um link de convite pendente e a marca de retorno de logout
- **When** o app inicializa
- **Then** o fluxo de convite não é interrompido pela marca
