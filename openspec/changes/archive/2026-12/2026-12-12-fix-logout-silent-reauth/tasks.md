# Tasks: fix-logout-silent-reauth

`IMPLEMENTATION_AUTHORIZATION = GRANTED` (fundador, 2026-12-12) para o escopo reduzido do proposal.

TDD (teste primeiro). Em `apps/menthoros-front`, no worktree da change
(`.worktrees/front-fix-logout-silent-reauth`, branch `fix/fix-logout-silent-reauth`):

- **Inner loop:** `npm run test:run -- src/context/auth`
- **Gate de entrega:** `npm run lint && npm run build && npm run test:run` + `npm run test:e2e`
  (autenticação é fluxo crítico — ver `apps/menthoros-front/CLAUDE.md`)

---

## 0. Medição

- [x] 0.1 Mecanismo medido em código em `develop` dc81c26 (2026-12-12): estado cai para anônimo
      antes da navegação do `signoutRedirect`, e a `LoginPage` dispara `signinRedirect` — linhas
      exatas no proposal, seção "Achado". Qual redirect vence **não** está medido: é a 1.1.

## 1. RED

- [x] 1.1 E2E (Playwright, provedor simulado pelas fixtures existentes `tests/fixtures/pkceAuth.ts`
      e `tests/fixtures/idp.ts`, padrão de `tests/e2e/auth/login.spec.ts`): clicar em Sair → Confirmar.
      No próprio spec, sobrepor a rota de logout da fixture (hoje 302 de volta ao app,
      `pkceAuth.ts:115`) por uma resposta **terminal** 200 `text/html`. Coletar as requisições de
      navegação do frame principal desde o clique em Confirmar até o documento de logout carregar;
      afirmar que o documento principal final é o `end_session_endpoint` e que nenhuma navegação ao
      endpoint de autorização aparece na janela coletada (`A5`).
      verify: vermelho em `develop` **ou**, se verde, registrar aqui que a corrida não reproduz no
      E2E e seguir apenas com 1.2–1.4 (o defeito de estado continua medido em unidade).
- [x] 1.2 Teste do fluxo `AuthProvider` + `ProtectedRoute` + `LoginPage` com `UserManager` mockado
      e `signoutRedirect` pendente (promessa controlada pelo teste): `logout()` não leva a
      `signinRedirect` (`A1`).
      verify: falha em `develop`.
- [x] 1.3 Com o logout pendente, emitir `userUnloaded`, `userLoaded` e `silentRenewError`: estado e
      token inalterados (`A2`). Sem logout, os três se comportam como hoje (`A3`).
- [x] 1.4 `signoutRedirect` rejeita com `getUser()` devolvendo usuário: `logout()` rejeita, segue
      autenticado com o token reposto, eventos voltam a ser tratados (`A4`). Com `getUser()`
      devolvendo `null`: `logout()` rejeita e cai para anônimo (`A4b`).
- [x] 1.5 `signoutRedirect` **resolve** (página restaurada do BFCache, a lib resolve no `pageshow`,
      `oidc-client-ts.js:2702`): a flag desliga e o estado é reconstruído por `getUser()` — sem
      usuário, anônimo; eventos posteriores voltam a ser tratados (`A4c`).

      **Registro 1.1 (2026-12-12):** `tests/e2e/auth/logout.spec.ts`. Em `develop` dc81c26,
      `--repeat-each=10`: **9 de 10 falham** — depois de confirmar "Sair" o coach volta a
      `#/coach/settings` autenticado (o sintoma relatado). Com a correção: 10 de 10 passam.
      **Registro 1.2–1.5:** `src/context/auth/logout.test.tsx`. Em `develop`, A1 falha com
      `signinRedirect` chamado 1 vez durante o logout; A2 e A4 também falham; A3, A4b e A4c passam
      (protegem a reconstrução nova). Harness com `HashRouter` declarativo: o `createHashRouter` no
      jsdom monta um `Request` com `AbortSignal` que o `fetch` do Node recusa, e o `<Navigate>` do
      guard nunca completaria.

## 2. GREEN

- [x] 2.1 `AuthProvider`: ref `saindo`. Em `logout()`, na ordem: ligar a flag, `limparUsuario()`,
      `await signoutRedirect()`. Em **qualquer** desfecho que devolva o controle (rejeição ou
      resolução por BFCache), desligar a flag e `aplicarUsuario(await userManager.getUser())`; na
      rejeição, relançar. `aplicarUsuario` retorna sem efeito enquanto a flag está ligada. `logout()`
      não chama mais `setIsAuthenticated(false)`.
      verify: 1.1–1.5 verdes. Feito em `ba6fc24` (`finally` cobre rejeição e BFCache).

## 3. Fechamento

- [x] 3.1 `npm run lint && npm run build && npm run test:run` e `npm run test:e2e` verdes.
      Lint e build OK; unitários 322 arquivos / 3256 testes verdes. E2E: 206 e 207 de 208 em duas rodadas
      completas, com falhas diferentes em cada (`training-loop` + `cadastro`; `smoke-tema`), todas
      fora de auth e verdes isoladas; `develop` sem a change também tem falha intermitente em outra
      spec (`inbox.spec`) — flakiness pré-existente sob paralelismo, não regressão.

## 4. QA

- [x] 4.1 Gate (`/menthoros-workflow:qa`): frontend-reviewer e clean-code-reviewer sem Critical,
      convergindo num Important — `getUser()` no `finally` mascarava o erro original; corrigido em
      `019cd1f` com `.catch(() => null)`, mais guarda contra duplo clique, ambos com teste. Codex:
      REQUEST_CHANGES por cancelamento manual da navegação — **aceito como R3** no proposal (prazo
      de recuperação reabriria a corrida com Keycloak lento). Auth E2E 85/85 (`--repeat-each=5`),
      unitários de auth 50/50, lint e `tsc -b` limpos.

## Validação pós-deploy

**Estado:** VALIDATED

- [x] V1 Em `develop`, conta sintética, 3 tentativas: clicar em Sair e confirmar; abrir o app de
      novo. Esperado: **0 de 3** reaberturas sem credencial (o Keycloak pede senha nas três).
      Registrar data, commit e ambiente. Se houver reabertura, reabrir o escopo adiado (marca de
      `prompt=none`). Produção (`main`) fora desta change.
  - critério: A1–A5 · ambiente: testes (`app-develop.menthoros.com`) · componente: front
  - SHA ou versão: merge `5188ce7` (PR #246), bundle `index-ChlAUkBs.js` observado no ambiente · data: 2026-12-12
  - resultado: aprovado — 0 reaberturas sem credencial · evidência: tentativa 1 (agente, Chrome): Sair → Keycloak → landing `#/`; `#/athlete/profile` abriu "Entre na sua conta" no Keycloak; tentativas 2–3 feitas pelo usuário no mesmo ambiente, relatadas como "funcionando"
  - responsável: Leandro (usuário) + agente · limitações: conta de teste do atleta Leandro em develop, não conta recém-criada; tentativas 2–3 com relato verbal, sem captura; aba aberta antes do deploy só pega a correção após aceitar "Nova versão disponível" (service worker); retorno à landing em vez do login é o GAP-185 (`fix-logout-redirect-to-login`)
