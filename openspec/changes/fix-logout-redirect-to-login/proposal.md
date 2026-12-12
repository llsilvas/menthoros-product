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

- Proposta inicial (2026-12-11) — aguardando DoR em `/menthoros-workflow:implement init`.
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** Nada de código, merge ou deploy até autorização
  explícita do fundador.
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

## Escopo

- Apontar `post_logout_redirect_uri` para um destino que force a tela de login.
- Marcar esse retorno como "vindo de logout", para o `AuthProvider` pular a restauração silenciosa e
  ir direto ao login.
- Cobrir os dois com teste: asserção sobre a configuração e teste de fluxo do retorno.

## Fora de escopo

- **Não** altera `redirect_uri` (callback de login). O comentário em `oidcConfig.ts:14-20` explica que
  a raiz é o callback porque o roteador é `createHashRouter`; trocar isso quebra o retorno do login
  inteiro. Só `post_logout_redirect_uri` muda.
- **Não** corrige a reabertura silenciosa em si (GAP-186, change irmã `fix-logout-silent-reauth`).
  Esta change impede que o retorno do logout caia na raiz; a irmã impede que a raiz reautentique.
- **Não** implementa revogação de sessão no provedor, nem `end_session` próprio.
- **Não** mexe em `ProtectedRoute` nem no fluxo de convite.
- **Não** altera o `LogoutButton`: o diálogo de confirmação existente é preservado.

## Decisões de desenho a fechar no DoR

- **D1 — Destino.** `'/auth/login'` como `post_logout_redirect_uri` direto, ou uma rota dedicada
  `/auth/saida` que renderiza o login e carrega a marca. A primeira é uma linha; a segunda é
  explícita e sobrevive a mudanças futuras de rota do login.
- **D2 — Marca de retorno.** Onde gravar que o retorno é de logout: `sessionStorage` (sobrevive à
  navegação, morre com a aba) ou parâmetro no `state` do próprio `signoutRedirect`. O `state` é mais
  fiel ao provedor; `sessionStorage` é o mecanismo que a restauração já usa.
- **D3 — Escopo de consolidação.** Se o DoR concluir que GAP-185 e GAP-186 devem ser uma única change,
  esta proposal é absorvida pela irmã e os critérios de aceite migram. Está declarado aqui em vez de
  descoberto no merge.

## Critérios de aceite

- **A1.** `post_logout_redirect_uri` difere de `redirect_uri` e aponta para destino que serve a tela
  de login.
- **A2.** `redirect_uri` (callback de login) permanece exatamente `${window.location.origin}/`, com
  teste que falha se alguém o alterar.
- **A3.** Com a marca de logout presente, o `AuthProvider` não dispara `signinRedirect({prompt:'none'})`
  e navega para `/auth/login`.
- **A4.** Sem a marca, o comportamento atual de restauração não muda — nenhuma regressão no fluxo de
  sessão existente.
- **A5.** O login normal continua funcionando ponta a ponta: `signinRedirect` → callback na raiz →
  troca do código → sessão aplicada.
- **A6.** Nenhuma linha de código de produção toca `end_session_endpoint`, `UserManager` ou o
  `LogoutButton` além do retorno.

## Cenários negativos

- **N1.** `sessionStorage` indisponível (modo restrito): a marca não grava e o retorno ainda leva ao
  login, sem laço.
- **N2.** Logout disparado duas vezes seguidas: nenhuma navegação em laço, nenhuma marca órfã.
- **N3.** Retorno do logout com `code` na URL (provedor devolveu autenticação em vez de encerrar): o
  app não aplica sessão a partir de retorno de logout.
- **N4.** Flag/marca lida em aba diferente da que fez logout: não vaza estado autenticado.
- **N5.** PWA instalado, reaberto sem rede, depois do logout: cai no login, não na landing.
- **N6.** Convite pendente + logout: o fluxo de convite não é sequestrado pela marca de logout.

## Riscos

- **R1.** Apontar o destino para uma rota que não existe em produção produz 404 pós-logout — pior que
  o defeito atual. Mitigação: A1 verifica que o destino é rota real do roteador.
- **R2.** Mudar `redirect_uri` por descuido quebra o login inteiro. Mitigação: A2 é teste de
  regressão explícito.
- **R3.** A marca em `sessionStorage` fica órfã se o logout falhar antes do redirect. Mitigação: N2,
  e a change irmã trata a limpeza.
