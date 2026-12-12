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

- [ ] 1.1 E2E (Playwright, provedor simulado pelas fixtures existentes `tests/fixtures/pkceAuth.ts`
      e `tests/fixtures/idp.ts`, padrão de `tests/e2e/auth/login.spec.ts`): clicar em Sair → Confirmar.
      No próprio spec, sobrepor a rota de logout da fixture (hoje 302 de volta ao app,
      `pkceAuth.ts:115`) por uma resposta **terminal** 200 `text/html`. Coletar as requisições de
      navegação do frame principal desde o clique em Confirmar até o documento de logout carregar;
      afirmar que o documento principal final é o `end_session_endpoint` e que nenhuma navegação ao
      endpoint de autorização aparece na janela coletada (`A5`).
      verify: vermelho em `develop` **ou**, se verde, registrar aqui que a corrida não reproduz no
      E2E e seguir apenas com 1.2–1.4 (o defeito de estado continua medido em unidade).
- [ ] 1.2 Teste do fluxo `AuthProvider` + `ProtectedRoute` + `LoginPage` com `UserManager` mockado
      e `signoutRedirect` pendente (promessa controlada pelo teste): `logout()` não leva a
      `signinRedirect` (`A1`).
      verify: falha em `develop`.
- [ ] 1.3 Com o logout pendente, emitir `userUnloaded`, `userLoaded` e `silentRenewError`: estado e
      token inalterados (`A2`). Sem logout, os três se comportam como hoje (`A3`).
- [ ] 1.4 `signoutRedirect` rejeita com `getUser()` devolvendo usuário: `logout()` rejeita, segue
      autenticado com o token reposto, eventos voltam a ser tratados (`A4`). Com `getUser()`
      devolvendo `null`: `logout()` rejeita e cai para anônimo (`A4b`).
- [ ] 1.5 `signoutRedirect` **resolve** (página restaurada do BFCache, a lib resolve no `pageshow`,
      `oidc-client-ts.js:2702`): a flag desliga e o estado é reconstruído por `getUser()` — sem
      usuário, anônimo; eventos posteriores voltam a ser tratados (`A4c`).

## 2. GREEN

- [ ] 2.1 `AuthProvider`: ref `saindo`. Em `logout()`, na ordem: ligar a flag, `limparUsuario()`,
      `await signoutRedirect()`. Em **qualquer** desfecho que devolva o controle (rejeição ou
      resolução por BFCache), desligar a flag e `aplicarUsuario(await userManager.getUser())`; na
      rejeição, relançar. `aplicarUsuario` retorna sem efeito enquanto a flag está ligada. `logout()`
      não chama mais `setIsAuthenticated(false)`.
      verify: 1.1–1.5 verdes.

## 3. Fechamento

- [ ] 3.1 `npm run lint && npm run build && npm run test:run` e `npm run test:e2e` verdes.

## Validação pós-deploy

- [ ] V1 Em `develop`, conta sintética, 3 tentativas: clicar em Sair e confirmar; abrir o app de
      novo. Esperado: **0 de 3** reaberturas sem credencial (o Keycloak pede senha nas três).
      Registrar data, commit e ambiente. Se houver reabertura, reabrir o escopo adiado (marca de
      `prompt=none`). Produção (`main`) fora desta change.
