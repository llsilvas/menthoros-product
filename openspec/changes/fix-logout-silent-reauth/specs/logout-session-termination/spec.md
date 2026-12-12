# Spec delta: logout-session-termination

> Segundo delta da mesma capability. O primeiro (change `fix-logout-redirect-to-login`) fixa **para
> onde** o logout leva. Este fixa que **o retorno de logout não reautentica**. Os dois são
> independentes como requisito e acoplados como defeito observável.
>
> **Gap:** GAP-186. **Change:** `fix-logout-silent-reauth`. **Depende de:**
> `fix-logout-redirect-to-login`.

## Requirement: Logout remove o direito de restauração silenciosa

Ao iniciar o logout, o app DEVE invalidar a marca/estado que autorizaria a restauração silenciosa na
próxima inicialização. Um retorno de logout NÃO DEVE produzir sessão autenticada sem credencial.

#### Scenario: A2 — marca de restauração não sobrevive ao logout
- **Given** um usuário autenticado com a marca de restauração potencialmente presente
- **When** ele faz logout
- **Then** a marca não existe mais no storage de sessão

#### Scenario: A3 — nenhuma reautenticação no retorno
- **Given** que o usuário acabou de sair pelo próprio app
- **When** o app inicializa no retorno
- **Then** nenhuma chamada `signinRedirect({ prompt: 'none' })` é feita

#### Scenario: A4 — restauração legítima preservada
- **Given** que o usuário não fez logout nesta sessão do navegador
- **When** ele reabre o app com sessão do provedor válida
- **Then** a restauração silenciosa continua ocorrendo como hoje

#### Scenario: A5 — fluxo ponta a ponta com conta sintética
- **Given** uma conta sintética em `develop`
- **When** o usuário faz logout e o app retorna
- **Then** o estado final é anônimo e o próximo acesso exige credencial

#### Scenario: N1 — logout falha antes do redirect
- **Given** falha de rede durante o `signoutRedirect`
- **When** o usuário reabre o app
- **Then** a marca de logout não bloqueia uma restauração legítima

#### Scenario: N2 — duas abas, logout em uma
- **Given** duas abas do app abertas
- **When** o usuário faz logout em uma delas
- **Then** a outra não reautentica e não fica em estado ambíguo

#### Scenario: N3 — logout seguido de login imediato
- **Given** que o usuário saiu e decide entrar de novo
- **When** ele se autentica
- **Then** o login funciona na primeira tentativa, sem consumir a marca de logout

#### Scenario: N5 — storage indisponível
- **Given** `sessionStorage` que lança
- **When** o usuário faz logout
- **Then** não há navegação em laço e o destino é o correto

#### Scenario: N6 — PWA reaberto offline após logout
- **Given** a marca de logout e `navigator.onLine === false`
- **When** o app inicializa
- **Then** o destino é a tela de login
