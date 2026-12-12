# Tasks: fix-logout-redirect-to-login

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. Nada abaixo é executável antes de autorização
explícita do fundador. Merge, deploy e validação em produção também não estão autorizados aqui, e o
gap não fecha no merge.

TDD (teste primeiro). Em `apps/menthoros-front`, no worktree da change:

- **Inner loop:** `npm test -- --run`
- **Gate de entrega:** `npm run lint && npm run build && npm test -- --run`
- **E2E:** a suíte existente do fluxo de autenticação, sem credencial real

Branch: `fix/fix-logout-redirect-to-login`, criada pelo `/menthoros-workflow:implement init`.

---

## 0. Verificar as premissas antes de escrever a correção

- [ ] 0.1 Confirmar no `oidcConfig.ts` que `post_logout_redirect_uri` e `redirect_uri` compartilham a
      mesma constante (premissa 1) e registrar as linhas exatas no `design.md`.
- [ ] 0.2 Confirmar em `App.tsx` que `/` é `LandingPage` pública e `/auth/login` é a tela de login
      (premissa 2).
- [ ] 0.3 Ler o comentário de `oidcConfig.ts` sobre `createHashRouter` e registrar por escrito por que
      `redirect_uri` **não** pode mudar. Se 0.1–0.3 contradisserem este `proposal.md`, parar e
      reavaliar antes do bloco 1.
- [ ] 0.4 Medir no bundle publicado qual constante está no ar, para separar defeito de repositório de
      defeito de deploy.

## 1. Teste que falha (RED)

- [ ] 1.1 Teste de configuração: `post_logout_redirect_uri !== redirect_uri` e destino é rota real.
- [ ] 1.2 Teste de regressão: `redirect_uri === \`${window.location.origin}/\`` (A2).
- [ ] 1.3 Teste do `AuthProvider`: com a marca de logout, nenhuma chamada `prompt=none` (A3).
- [ ] 1.4 Teste do `AuthProvider`: sem a marca, restauração inalterada (A4).

## 2. Implementação (GREEN)

- [ ] 2.1 Definir a rota de destino conforme `D1` decidida no DoR.
- [ ] 2.2 Separar `post_logout_redirect_uri` de `redirect_uri` sem tocar no segundo.
- [ ] 2.3 Gravar e ler a marca de retorno conforme `D2` decidida no DoR.
- [ ] 2.4 Curto-circuitar a restauração quando a marca está presente, indo ao login.
- [ ] 2.5 Não alterar `LogoutButton` nem `UserManager` além do necessário.

## 3. Cenários negativos

- [ ] 3.1 `N1` storage indisponível.
- [ ] 3.2 `N2` logout repetido, sem laço.
- [ ] 3.3 `N3` retorno com `code` não aplica sessão.
- [ ] 3.4 `N5` PWA offline após logout.
- [ ] 3.5 `N6` convite pendente preservado.

## 4. Fechamento

- [ ] 4.1 `npm run lint && npm run build && npm test -- --run` verdes.
- [ ] 4.2 E2E do fluxo de autenticação sem credencial real, com conta sintética.
- [ ] 4.3 Atualizar `design.md` com o que a implementação descobriu e com as premissas refutadas.
- [ ] 4.4 Apresentar ao fundador; **não** mergear, **não** fazer deploy, **não** fechar GAP-185.

## Validação pós-deploy (autorização específica)

- [ ] 5.1 Em `develop`, com conta sintética: clicar em Sair e confirmar que a tela entregue é o login.
- [ ] 5.2 Confirmar que a sessão do provedor foi encerrada e que voltar à raiz não reautentica.
- [ ] 5.3 Registrar a observação com data, commit e ambiente. Só então avaliar fechamento de GAP-185.
