# Tasks: fix-logout-redirect-to-login

`IMPLEMENTATION_AUTHORIZATION = GRANTED` (fundador, 2026-12-12). O gap não fecha no merge.

TDD (teste primeiro). Em `apps/menthoros-front`, no worktree da change
(`.worktrees/front-fix-logout-redirect-to-login`, branch `fix/fix-logout-redirect-to-login`):

- **Inner loop:** `npm run test:run -- src/context/auth`
- **Gate de entrega:** `npm run lint && npm run build && npm run test:run` + `npm run test:e2e`
  (autenticação é fluxo crítico — `apps/menthoros-front/CLAUDE.md`)

---

## 0. Premissas

- [x] 0.1 `oidcConfig.ts:26-27`: `redirect_uri` e `post_logout_redirect_uri` usam a mesma constante
      `redirectUri = ${window.location.origin}/` (conferido em `5188ce7`).
- [x] 0.2 `/` é a `LandingPage` pública; `#/auth/login` é a `LoginPage`, rota de trânsito que chama
      `signinRedirect` sozinha (`LoginPage.tsx:79-91`).
- [x] 0.3 `redirect_uri` fica na raiz por causa do `createHashRouter` (`oidcConfig.ts:14-20`); não muda.
- [x] 0.4 Observado em `develop` em 2026-12-12 (bundle `index-ChlAUkBs.js`): Sair volta para `#/`
      (landing), depois de uma ida `prompt=none` ao Keycloak. Defeito de repositório, não de deploy.
- [x] 0.5 R4 verificado em `develop` (2026-12-12, sonda sem cookie nem `id_token_hint`): o Keycloak
      aceita `post_logout_redirect_uri=https://app-develop.menthoros.com/?logout=1` (302 para a mesma
      URL) e recusa domínio externo (400).

## 1. Teste que falha (RED)

- [ ] 1.1 `oidcConfig`: `post_logout_redirect_uri === ${origin}/?logout=1` e `!== redirect_uri` (A1);
      `redirect_uri === ${origin}/` (A2).
      verify: falha no código atual pelo A1; o A2 já passa e protege a regressão.
- [ ] 1.2 Helper `ehRetornoDeLogout(url)` em `userManager.ts`: `true` só com `logout=1`; `false` sem
      marca, com `logout=0` e com retorno de autorização comum.
- [ ] 1.3 Bootstrap do `AuthProvider` (harness de `logout.test.tsx`, `HashRouter`): com `?logout=1`
      — nenhum `signinRedirect({prompt:'none'})`, a query sai da URL, a rota vira `#/auth/login`,
      sessão anônima (A3; N4 coberto aqui). Variantes: com `code`+`state` junto (N3: nenhum
      `signinCallback`, nenhuma sessão, `logout`/`code`/`state`/`error`/`session_state` fora da URL),
      offline (N5: chega ao login, card manual da `LoginPage`), convite pendente (N6: marca limpa,
      anônimo, **sem** navegar ao login), `sessionStorage` lançando (N1), e um segundo bootstrap na
      URL já limpa segue o fluxo A4 (N2).
      verify: falha no código atual (hoje dispara `prompt=none`).
- [ ] 1.4 Sem marca: restauração inalterada — `prompt=none` disparado como hoje (A4); os testes
      existentes de `src/context/auth` seguem verdes.

## 2. Implementação (GREEN)

- [ ] 2.1 `oidcConfig.ts`: `post_logout_redirect_uri: ${window.location.origin}/?logout=1`, com
      comentário do porquê (query, não hash). `redirect_uri` intocado.
- [ ] 2.2 `userManager.ts`: `ehRetornoDeLogout` e `limparRetornoDeLogout` — remove `logout`, `code`,
      `state`, `error`, `error_description`, `session_state` e `iss` (o `limparParametrosDeAutorizacao` atual
      não remove `logout`), preservando o hash.
- [ ] 2.3 `AuthProvider` (bootstrap): ramo da marca como **primeiro** ramo — antes de
      `ehRecusaDeLoginSilencioso` (`:86`) e de `ehRetornoDeAutorizacao` (`:104`) — limpa a query,
      aplica anônimo e, sem convite pendente, define `window.location.hash = '#/auth/login'`; não
      chama `signinRedirect` nem `signinCallback`.
      verify: 1.1–1.4 verdes. `LogoutButton` e `UserManager` intocados (A6).

## 3. E2E

- [ ] 3.1 `tests/e2e/auth/logout.spec.ts`: novo cenário — o `end_session` simulado redireciona para o
      `post_logout_redirect_uri` recebido; o endpoint de autorização, depois do Sair, responde página
      terminal "formulário do provedor". Asserções: há navegação a `/?logout=1`, nenhuma navegação de
      autorização com `prompt=none`, a autorização final é **sem** `prompt`, e a landing não é
      renderizada. O cenário existente (A5 da irmã) continua verde.
      verify: falha no código atual; verde depois do bloco 2.
- [ ] 3.2 Login normal ponta a ponta continua verde na suíte de auth (A5).

## 4. Fechamento

- [ ] 4.1 `npm run lint && npm run build && npm run test:run` e `npm run test:e2e` verdes.
- [ ] 4.2 `/qa` sem Critical.

## Validação pós-deploy

- [ ] V1 Em `develop`, conta de teste: clicar em Sair e confirmar → a tela entregue é o formulário de
      login do Keycloak (não a landing), sem ida `prompt=none` antes. Confirma também R4 (o Keycloak
      aceita `/?logout=1`). Registrar data, bundle e ambiente. Só então avaliar fechar o GAP-185.
