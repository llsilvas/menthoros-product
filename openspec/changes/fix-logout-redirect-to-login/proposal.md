# Proposal: fix-logout-redirect-to-login

**Tamanho:** S · **Trilha:** Fast (front-only; uma constante de configuração e o tratamento do retorno.
Sem contrato de API, sem migration, sem dependência nova. O precedente de correção já existe no
próprio arquivo: o `redirect_uri` de login **precisa** continuar na raiz por causa do
`createHashRouter` — só o `post_logout_redirect_uri` muda)
**Iniciativa:** nenhuma — fix corretivo, fora do portfólio ratificado do G5 (o G5 fechou com 112 gaps
mapeados em 17 iniciativas; estes três gaps de front nasceram depois)
**Gaps:** GAP-185 (P2 · CONFIRMED · BROKEN · HIGH · TWO_ROUTES)
**Evidências:** EV-20261211-521, EV-20261211-522, EV-20261211-523, EV-20261211-524
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`
**Handoff de origem:** `HND-GAP-185-20261211.md` (rascunho local, `NOT_PUBLISHED`; SHA-256
`751c040a7e6acf3eac505852ef182d51b1c5c0dc39b8bdab7346809ce622dfea`). O gap register é a fonte
canônica; o handoff não foi publicado no Brain e não é citado como autoridade.

## Status

- Proposta inicial (2026-12-11). Autorizada pelo fundador em 2026-12-12 ("pode seguir com a
  fix-logout-redirect-to-login"), depois do merge da irmã `fix-logout-silent-reauth` (PR #246).
  **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** para o escopo abaixo. Merge e deploy seguem o fluxo
  normal (PR, CI, merge pelo fundador).
- Decisões D1–D3 fechadas em 2026-12-12 contra o código de `develop` (`5188ce7`) — ver "Achado".
- Gap **não** fecha no merge. Fechar GAP-185 exige evidência de que o pós-logout entrega a tela de
  login, com o fluxo observado — o que é validação pós-deploy, autorização separada.
- Nenhum incidente é declarado. O que existe é mecanismo confirmado em código e no bundle publicado.

## Problema

Quem clica em Sair não chega à tela de login. Chega à landing page pública.

O logout é RP-initiated: `AuthProvider.logout()` chama `userManager.signoutRedirect()`. O destino de
volta é `post_logout_redirect_uri`, que `src/context/auth/oidcConfig.ts:27` define como igual ao
`redirectUri` — `${window.location.origin}/`. A rota `/` está mapeada em `App.tsx:72` para
`LandingPage`, que é pública. A tela de login fica em `/auth/login` (`App.tsx:76`).

Confirmado no artefato publicado: o bundle `index-DGor1l5m.js` no ar contém a mesma constante, e a
raiz responde com a landing de marketing. Não é divergência entre repositório e produção — é o
mesmo defeito nos dois.

Consequência: o usuário sai da conta e a única confirmação visual que recebe é uma página de vendas
com o app inicializado. Ele tende a concluir que não saiu. Em dispositivo compartilhado, a próxima
pessoa encontra a página pública em vez da tela de credenciais.

## Achado (2026-12-12, código de `develop` `5188ce7`)

- O caminho real hoje, observado em `develop` no mesmo dia: Sair → `end_session` → volta para
  `${origin}/` → o bootstrap do `AuthProvider` não acha usuário e dispara a restauração silenciosa
  (`signinRedirect({ prompt: 'none' })`, `AuthProvider.tsx:157`) → o Keycloak, já sem sessão, devolve
  `login_required` → o tratamento de recusa (`AuthProvider.tsx:86`) restaura a rota de origem, que é
  `#/` → landing. Ou seja: uma ida e volta inútil ao provedor, e o destino errado.
- A "tela de login" do app é o formulário do Keycloak: `#/auth/login` (`LoginPage`) é rota de
  trânsito e chama `signinRedirect` sozinha (`LoginPage.tsx:79-91`); o card com botão só aparece em
  fallback (offline, voltar pelo histórico, falha).
- `oidc-client-ts` 3.5 só acrescenta `state` ao pedido de logout quando recebe `state` ou `url_state`
  (`SignoutRequest`), e o app não passa nenhum: o retorno chega exatamente no
  `post_logout_redirect_uri` configurado.
- No realm, `menthoros-web` tem `post.logout.redirect.uris = "+"` (reusa os `redirectUris`:
  `$(env:KC_WEB_ORIGIN)/*` e `http://localhost:5174/*`). **Verificado em `develop` em 2026-12-12**,
  com sonda sem cookie nem `id_token_hint` (nenhuma sessão encerrada): `post_logout_redirect_uri=
  https://app-develop.menthoros.com/?logout=1` → 302 `location: https://app-develop.menthoros.com/?logout=1`;
  a raiz atual → 302; um domínio de fora (`evil.example.com`) → 400. O curinga aceita a marca e segue
  recusando destino externo, sem mudar o realm. Limite da sonda: sem `id_token_hint` (para não
  encerrar sessão de ninguém); o logout real leva o token, e a V1 observa esse caminho em `develop`.
- O bundle citado em "Problema" (`index-DGor1l5m.js`) é o de produção em 2026-12-11; o observado hoje
  em `develop` é `index-ChlAUkBs.js` (com a irmã). A constante é a mesma nos dois.
- A irmã `fix-logout-silent-reauth` foi mergeada e arquivada (V1 aprovada): D3 (consolidar) caiu.

## Decisões

- **D1 — destino:** `post_logout_redirect_uri = ${window.location.origin}/?logout=1`. Raiz com marca
  na query, não rota de hash: fragmento em URI de retorno OIDC é frágil (o mesmo motivo do
  `redirect_uri` na raiz, `oidcConfig.ts:14-20`), e a raiz já está coberta pelo curinga do realm.
- **D2 — marca:** a própria query `logout=1`, lida no início do bootstrap. Sem `sessionStorage` e sem
  `state`: não há marca para ficar órfã se o logout falhar (R3 deixa de existir), e storage
  indisponível não muda nada (N1).
- **D3 — consolidação:** descartada; a irmã já foi entregue.

## Escopo

- `oidcConfig.ts`: separar `post_logout_redirect_uri` (D1) sem tocar em `redirect_uri`.
- `AuthProvider` (bootstrap): com a marca, **primeiro ramo do bootstrap** — antes de
  `ehRecusaDeLoginSilencioso` (`AuthProvider.tsx:86`), de `ehRetornoDeAutorizacao`/troca do código
  (`:104`), do `getUser` e do `prompt=none` (`:157`). Ele remove da query `logout`, `code`, `state`,
  `error`, `error_description` e `session_state` (`history.replaceState`, preservando o hash), aplica
  anônimo, **não** chama `signinRedirect` nem `signinCallback`, e navega para `#/auth/login` — exceto
  com convite pendente, quando não desvia (N6). Daí a `LoginPage` leva ao formulário do Keycloak.
- Helper puro de detecção da marca em `userManager.ts`, ao lado de `ehRetornoDeAutorizacao`.
- Testes: unitários de configuração e de bootstrap; E2E do Sair até o formulário do provedor.

## Fora de escopo

- **Não** altera `redirect_uri` (callback de login). O comentário em `oidcConfig.ts:14-20` explica que
  a raiz é o callback porque o roteador é `createHashRouter`; trocar isso quebra o retorno do login
  inteiro. Só `post_logout_redirect_uri` muda.
- **Não** corrige a reabertura silenciosa em si (GAP-186, change irmã `fix-logout-silent-reauth`).
  Esta change impede que o retorno do logout caia na raiz; a irmã impede que a raiz reautentique.
- **Não** implementa revogação de sessão no provedor, nem `end_session` próprio.
- **Não** mexe em `ProtectedRoute` nem no fluxo de convite.
- **Não** altera o `LogoutButton`: o diálogo de confirmação existente é preservado.

## Critérios de aceite

- **A1.** `post_logout_redirect_uri` é `${window.location.origin}/?logout=1` — difere de
  `redirect_uri` e carrega a marca que leva à tela de login.
- **A2.** `redirect_uri` (callback de login) permanece exatamente `${window.location.origin}/`, com
  teste que falha se alguém o alterar.
- **A3.** Com `logout=1` na query, o `AuthProvider` não dispara `signinRedirect({prompt:'none'})`,
  remove a marca da URL e navega para `#/auth/login`; dali o `signinRedirect` da `LoginPage` vai ao
  formulário do provedor **sem** `prompt=none` — o `login()` do `AuthProvider` (`:259-263`), que a
  `LoginPage` usa, chama `signinRedirect` só com `state`, sem `prompt`.
- **A4.** Sem a marca, o comportamento atual de restauração não muda. Observável: o bootstrap sem
  usuário dispara `signinRedirect({ prompt: 'none' })` como hoje, e a suíte existente de
  `src/context/auth` segue verde.
- **A5.** O login normal continua funcionando ponta a ponta: `signinRedirect` → callback na raiz →
  troca do código → sessão aplicada.
- **A6.** Nenhuma linha de código de produção altera a instância do `UserManager`, o `signoutRedirect`,
  o `end_session_endpoint` ou o `LogoutButton` (o helper novo em `userManager.ts` só lê e limpa a URL).

## Cenários negativos

- **N1.** `sessionStorage` indisponível (modo restrito): a marca não depende dele; o retorno ainda
  leva ao login, sem laço.
- **N2.** Logout disparado duas vezes seguidas: nenhuma navegação em laço, nenhuma marca órfã (a
  guarda de duplo clique da irmã continua valendo). Recarregar depois do retorno não repete o desvio:
  a marca já saiu da URL.
- **N3.** Retorno do logout com `code` na URL (provedor devolveu autenticação em vez de encerrar): o
  app não aplica sessão a partir de retorno de logout.
- **N4.** Marca aberta em outra aba (URL copiada): leva ao login sem aplicar sessão — não vaza estado
  autenticado. Coberto pelo A3 (o bootstrap é o mesmo em qualquer aba).
- **N5.** PWA instalado, reaberto sem rede, depois do logout: cai no login, não na landing.
- **N6.** Convite pendente + marca de logout: a marca sai da URL e a sessão fica anônima, mas o app
  **não** desvia para `#/auth/login` — o fluxo de convite segue na rota corrente. Caso quase irreal (o
  retorno do logout não traz fragmento de convite): só teste unitário.

## Riscos

- **R1.** Apontar o destino para uma rota que não existe produz 404 pós-logout — pior que o defeito
  atual. Mitigação: o destino é a raiz (sempre servida); a rota final `#/auth/login` é asserida pelo
  teste do A3 e pelo E2E.
- **R2.** Mudar `redirect_uri` por descuido quebra o login inteiro. Mitigação: A2 é teste de
  regressão explícito.
- **R3.** ~~Marca órfã em `sessionStorage`~~ — eliminado por D2 (marca só na URL de retorno).
- **R4.** O Keycloak recusar `/?logout=1` como pós-logout ("Invalid redirect uri") deixaria o usuário
  numa tela de erro do provedor. Mitigação: o curinga `/*` do realm cobre a query (Achado); a V1
  pós-deploy observa o fluxo real em `develop` antes de qualquer promoção a `main`.
- **R5.** Um link externo com `?logout=1` força a ida ao login de quem estava logado na aba nova —
  inofensivo: a aba nova não tem token em memória de qualquer forma; a `LoginPage` chama
  `signinRedirect`, o Keycloak ainda tem sessão e devolve o `code` na hora. Nenhuma sessão é encerrada.

## Rollback

Reverter o PR. Sem migration, sem contrato de API, sem mudança no realm. Detecção: a V1 em `develop`
observa o fluxo real antes de qualquer promoção a `main`.
