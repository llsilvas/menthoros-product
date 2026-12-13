# logout-session-termination Specification

## Purpose
O logout iniciado pelo app encerra a sessão no provedor (Keycloak) sem ser atropelado por um login
automático. Promovida pela change `fix-logout-silent-reauth` (2026-12-12); o destino do logout (tela de login,
sem reautenticar no retorno) veio da `fix-logout-redirect-to-login` (2026-12-13).
## Requirements
### Requirement: Logout em curso não dispara login

Enquanto o logout iniciado pelo app estiver em curso, o estado de autenticação NÃO DEVE cair para
anônimo, para que nenhuma rota dispare um novo login antes da navegação ao `end_session_endpoint`.

#### Scenario: A1 — nenhum login durante o logout
- **Given** um usuário autenticado numa rota protegida
- **When** ele confirma "Sair"
- **Then** o app navega ao `end_session_endpoint` e nenhum `signinRedirect` é disparado

#### Scenario: A2 — eventos da biblioteca durante o logout
- **Given** um logout em curso
- **When** a biblioteca OIDC emite `userUnloaded`, `userLoaded` ou `silentRenewError`
- **Then** `isAuthenticated` permanece `true` e o token descartado não é reposto

#### Scenario: A3 — eventos fora do logout
- **Given** nenhum logout em curso
- **When** a biblioteca OIDC emite `userUnloaded`, `userLoaded` ou `silentRenewError`
- **Then** o app reage como hoje

#### Scenario: A4 — logout que falha com usuário armazenado
- **Given** que o `signoutRedirect` rejeita e o `UserManager` ainda tem o usuário
- **When** o usuário confirma "Sair"
- **Then** o erro chega ao botão, o usuário continua autenticado na mesma tela com o token reposto,
  e eventos posteriores voltam a ser tratados

#### Scenario: A4b — logout que falha depois de remover o usuário
- **Given** que o `signoutRedirect` rejeita depois de a biblioteca remover o usuário
- **When** o usuário confirma "Sair"
- **Then** o erro propaga e o app cai para anônimo

#### Scenario: A4c — retorno pelo histórico depois do logout
- **Given** que o navegador restaura a página do BFCache e o `signoutRedirect` resolve
- **When** o controle volta ao `logout()`
- **Then** a guarda desliga e o estado é reconstruído a partir do `UserManager`

#### Scenario: A5 — navegação ao provedor (E2E)
- **Given** um usuário autenticado no navegador, com o provedor simulado e o logout respondendo de
  forma terminal (200, sem redirect de volta)
- **When** ele clica em "Sair" e confirma
- **Then** até o documento de logout carregar não há navegação ao endpoint de autorização, e o
  documento principal final é o `end_session_endpoint`

### Requirement: Sair entrega a tela de login, não a página pública

Ao concluir o logout, o app DEVE apresentar a tela de login. O `post_logout_redirect_uri` NÃO DEVE
ser igual ao `redirect_uri` de login.

#### Scenario: A1 — destino do pós-logout é uma rota que serve login
- **Given** a configuração OIDC do app
- **When** a constante de pós-logout é lida
- **Then** ela é `${window.location.origin}/?logout=1` — difere de `redirect_uri` e carrega a marca
  de retorno de logout

#### Scenario: A2 — callback de login preservado
- **Given** a configuração OIDC do app
- **When** a constante de `redirect_uri` é lida
- **Then** ela é exatamente `${window.location.origin}/`
- **And** um teste falha se esse valor mudar

#### Scenario: A5 — login continua funcionando ponta a ponta
- **Given** um usuário anônimo na tela de login
- **When** ele se autentica e o provedor devolve na raiz com `code`
- **Then** a troca do código conclui e a sessão é aplicada, sem passar pela rota de pós-logout

### Requirement: O retorno de logout não restaura sessão

O app NÃO DEVE disparar `signinRedirect({ prompt: 'none' })` quando a navegação corrente é retorno de
logout. Nesse caso DEVE ir direto à tela de login.

#### Scenario: A3 — retorno de logout vai direto ao login
- **Given** a URL de retorno com `logout=1` na query
- **When** o `AuthProvider` inicializa (o ramo da marca é o primeiro do bootstrap, antes da troca de
  código e da restauração)
- **Then** nenhuma chamada `prompt=none` é feita
- **And** a marca sai da URL e a navegação resultante é `#/auth/login`, cujo `signinRedirect` vai ao
  formulário do provedor sem `prompt=none` (o `login()` do `AuthProvider` não passa `prompt`)

#### Scenario: A4 — fluxo de restauração existente não regride
- **Given** ausência da marca de retorno de logout e nenhum usuário em memória
- **When** o `AuthProvider` inicializa
- **Then** `signinRedirect({ prompt: 'none' })` é disparado como hoje

#### Scenario: N1 — storage indisponível
- **Given** `sessionStorage` que lança na escrita
- **When** o usuário faz logout e volta com `logout=1`
- **Then** o retorno ainda leva à tela de login (a marca não depende do storage)
- **And** não há navegação em laço

#### Scenario: N2 — logout repetido
- **Given** que o usuário já saiu e a página já navegou
- **When** o logout é disparado novamente
- **Then** nenhuma navegação em laço ocorre
- **And** nenhuma marca órfã permanece (recarregar depois do retorno não repete o desvio)

#### Scenario: N3 — provedor devolve autenticação no retorno de logout
- **Given** a marca de retorno de logout
- **When** a URL de retorno traz `code` e `state` junto da marca
- **Then** o app não troca o código nem aplica sessão
- **And** `logout`, `code`, `state`, `error` e `session_state` saem da URL

#### Scenario: N5 — PWA reaberto sem rede após logout
- **Given** a marca de retorno de logout e `navigator.onLine === false`
- **When** o app inicializa
- **Then** o destino é a tela de login

#### Scenario: N6 — convite pendente não é sequestrado
- **Given** um link de convite pendente e a marca de retorno de logout
- **When** o app inicializa
- **Then** a marca sai da URL e a sessão fica anônima
- **And** o app não navega para `#/auth/login` (o fluxo de convite segue na rota corrente)
