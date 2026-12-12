# Proposal: fix-logout-silent-reauth

**Tamanho:** XS · **Trilha:** Fast (front-only, um arquivo de produção — `AuthProvider.tsx`. Sem
contrato de API, sem migration, sem dependência nova. Reescopada em 2026-12-12: era S · Full por
incerteza de desenho; a incerteza foi fechada pela medição em código descrita em "Achado")
**Iniciativa:** nenhuma — fix corretivo, fora do portfólio ratificado do G5
**Gaps:** nenhum
**Gap relacionado (registro de front, posterior ao G5):** GAP-186 (P2 · CANDIDATE · BROKEN · MEDIUM ·
`SINGLE_ROUTE_JUSTIFIED`)
**Evidências:** EV-20261211-525
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`
**Change irmã:** `fix-logout-redirect-to-login` (GAP-185) — independente desta depois do reescopo

## Status

- Reescopada e autorizada pelo fundador em 2026-12-12 ("pode seguir"), depois de relato direto:
  "não consigo fazer logout". **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** para o escopo abaixo.
- Gap **não** fecha no merge: fechar GAP-186 exige a validação pós-deploy (clicar em Sair em
  `develop` e observar que o próximo acesso pede credencial).

## Achado (2026-12-12, medido em código em `develop` dc81c26)

A hipótese original — o logout chega ao Keycloak e a reautenticação acontece **no retorno**, pelo
`prompt=none` na raiz — não é o mecanismo primário. Há uma corrida **antes** de o navegador sair da
página:

1. `AuthProvider.logout()` faz `setIsAuthenticated(false)` antes de `signoutRedirect()`
   (`AuthProvider.tsx:262-266`).
2. Independente disso, `UserManager._signoutStart` chama `removeUser()` antes de navegar
   (`oidc-client-ts` 3.5, `_signoutStart`), o que dispara `userUnloaded` →
   `aoDescarregarUsuario` → `aplicarUsuario(null)` → `setIsAuthenticated(false)`
   (`AuthProvider.tsx:179`).
3. Com `isAuthenticated=false` e `carregando=false`, o `ProtectedRoute` navega para `#/login`, e a
   `LoginPage` dispara `signinRedirect()` sozinha (`LoginPage.tsx:79-90`).
4. Dois redirects concorrentes, ambos atribuindo `window.location`. **Qual vence não está medido**
   — é a hipótese que explica o relato ("não consigo fazer logout"): se o `signinRedirect` vence, o
   `end_session` não chega ao Keycloak, a sessão do provedor segue viva e o usuário volta
   autenticado. A prova é a task 1.1 (E2E vermelho em `develop`), não este parágrafo.

Outros caminhos que alteram o estado durante o logout, pelo mesmo `aplicarUsuario`: uma renovação
silenciosa já em curso que falha (`aoFalharRenovacao`, `AuthProvider.tsx:230`) derruba para anônimo;
uma que conclui (`aoRenovar`, `:218`) repõe o token que o logout acabou de descartar.

Efeito colateral do mesmo mecanismo: quando o `signoutRedirect` falha, o `LogoutButton` deveria
manter o diálogo aberto com o erro, mas o guard já tirou o usuário da tela.

## Escopo

- Enquanto o logout iniciado pelo app está em curso, **nenhum evento** do `UserManager`
  (`userUnloaded`, `userLoaded`, `silentRenewError`) altera o estado de autenticação: a guarda fica
  em `aplicarUsuario`, o ponto por onde todos passam. O `logout()` também deixa de chamar
  `setIsAuthenticated(false)` por conta própria.
- O token em memória (`limparUsuario`) continua sendo descartado no início do logout, depois de a
  flag estar ligada.
- Se o `signoutRedirect` rejeitar, a flag desliga e o estado é **reconstruído** a partir de
  `userManager.getUser()`: com usuário válido, o app segue autenticado com o token de volta e o erro
  propaga ao `LogoutButton` (diálogo aberto, nova tentativa possível); sem usuário (a biblioteca já o
  removeu antes de falhar), cai para anônimo — coerente, já que o logout não chegou ao provedor.

## Fora de escopo

- Destino do pós-logout (change irmã, GAP-185).
- Marca de `prompt=none` no retorno de logout — o escopo original desta change. **Adiado**:
  só se justifica se a validação pós-deploy, com a corrida corrigida, ainda observar reabertura.
- Provar que a sessão do Keycloak termina: o E2E prova ausência de login concorrente; o encerramento
  real é a validação pós-deploy V1. No retorno, um `prompt=none` do bootstrap é legítimo.
- Validação em produção (`main`): só `develop` nesta change.
- Código de `ProtectedRoute`, `LoginPage`, `oidcConfig`, `signinSilent` e `LogoutButton` — o
  `LogoutButton` mantém o comportamento atual na falha (diálogo aberto com erro); esta change só
  impede que o guard o desmonte quando ainda há usuário.

## Critérios de aceite

- **A1.** Durante o logout, nenhum `signinRedirect` é disparado (teste do fluxo `AuthProvider` +
  guard + `LoginPage`).
- **A2.** Durante o logout, `userUnloaded`, `userLoaded` e `silentRenewError` não alteram
  `isAuthenticated` nem repõem o token em memória.
- **A3.** Fora do logout, os três eventos se comportam como hoje (regressão).
- **A4.** `signoutRedirect` rejeitado com usuário ainda armazenado: `logout()` rejeita, o app segue
  autenticado com o token reposto, e eventos posteriores voltam a ser tratados.
- **A4b.** `signoutRedirect` rejeitado depois de a biblioteca remover o usuário: `logout()` rejeita e
  o app cai para anônimo.
- **A4c.** `signoutRedirect` que **resolve** (página restaurada do BFCache ao voltar pelo
  histórico): a flag desliga e o estado é reconstruído por `getUser()`, como em A4/A4b.
- **A5.** E2E, com o logout simulado respondendo de forma terminal (200, sem redirect de volta):
  da confirmação de "Sair" até o carregamento do documento de logout, nenhuma navegação ao
  endpoint de autorização, e o documento principal final é o `end_session_endpoint`.

## Rollback

Front-only, sem migration, sem contrato de API, sem flag de ambiente: rollback é o revert do PR.

## Riscos

- **R1.** Flag de "saindo" presa ignoraria eventos legítimos. Mitigação: só é ligada dentro de
  `logout()` e desligada em todo desfecho que devolve o controle — rejeição ou resolução por BFCache
  (a lib resolve a navegação no `pageshow`). A4/A4b/A4c.
- **R2.** Manter `isAuthenticated=true` com o token já descartado: uma requisição disparada até a
  navegação sai sem token e toma 401. Aceito: o intervalo termina na navegação (sucesso) ou na
  reconstrução do estado (falha, A4/A4b); a alternativa (anônimo) é o que causa a corrida.
- **R3. Aceito (QA, Codex, 2026-12-12).** Se o usuário cancela a navegação ao provedor (Esc ou
  "Parar") antes de o documento trocar, a promessa do `signoutRedirect` não assenta — a lib só
  resolve no `pageshow` e o cancelamento nativo não a rejeita. O diálogo fica carregando e os
  eventos seguem ignorados até recarregar; recarregar restaura a sessão (o logout não aconteceu).
  **Não** se recupera por prazo: um Keycloak lento (os cold starts de `develop` mostram que
  acontece) dispararia a recuperação no meio de uma navegação legítima, caindo para anônimo e
  reabrindo exatamente a corrida que esta change fecha.
