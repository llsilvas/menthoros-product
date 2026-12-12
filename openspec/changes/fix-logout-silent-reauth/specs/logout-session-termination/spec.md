# Spec delta: logout-session-termination

> Segundo delta da mesma capability. O primeiro (change `fix-logout-redirect-to-login`) fixa **para
> onde** o logout leva. Este fixa que **o logout iniciado pelo app chega ao provedor** — sem ser
> atropelado por um login automático.
>
> **Gap:** GAP-186. **Change:** `fix-logout-silent-reauth` (reescopada em 2026-12-12).

## Requirement: Logout em curso não dispara login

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
