# Tasks: fix-logout-silent-reauth

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. O bloco 0 é **medição**, não implementação, e também
depende de autorização por exigir conta sintética em `develop`.

TDD (teste primeiro). Em `apps/menthoros-front`, no worktree da change:

- **Inner loop:** `npm test -- --run`
- **Gate de entrega:** `npm run lint && npm run build && npm test -- --run`

Branch: `fix/fix-logout-silent-reauth`. Depende de `fix-logout-redirect-to-login` (change irmã).

---

## 0. Medir o desfecho ANTES de escrever qualquer correção

O gap é `CANDIDATE` porque o desfecho não foi observado. Esta change não começa pelo código.

- [ ] 0.1 Confirmar em código o mecanismo: `prompt: 'none'` na inicialização, marca em
      `sessionStorage`, `limparUsuario()` que não remove a marca. Registrar linhas exatas.
- [ ] 0.2 Com conta sintética em `develop`, executar o logout e inspecionar a chamada a
      `/protocol/openid-connect/logout` e o `prompt=none` seguinte: retorna `code` (sessão
      sobreviveu) ou `login_required` (sessão encerrada)?
- [ ] 0.3 Registrar o resultado como `REABRE` ou `NAO_REABRE`, com commit, ambiente, data e a
      sequência HTTP observada.
- [ ] 0.4 **Portão:** se `NAO_REABRE`, parar. Reescopar esta change ou encerrá-la, e encaminhar
      GAP-186 para mudança de estado em vez de produzir código para defeito inexistente (`A1`).
- [ ] 0.5 Se `REABRE`, escrever o teste de fluxo que reproduz a reabertura, vermelho, antes do bloco 1.

## 1. RED

- [ ] 1.1 Teste: após logout, a marca de restauração não existe (`A2`).
- [ ] 1.2 Teste: no retorno de logout, nenhuma chamada `prompt=none` (`A3`).
- [ ] 1.3 Teste de regressão: primeiro carregamento normal ainda restaura (`A4`).
- [ ] 1.4 Teste de fluxo da reabertura reproduzida em 0.5.

## 2. GREEN

- [ ] 2.1 Criar e limpar a marca conforme `D1`/`D2` do DoR.
- [ ] 2.2 Limpar a marca de restauração no logout.
- [ ] 2.3 Impedir `prompt=none` quando há marca de logout, consumindo-a uma única vez.
- [ ] 2.4 Não tocar em `signinSilent` nem em `ProtectedRoute` (`A6`).

## 3. Cenários negativos

- [ ] 3.1 `N1` logout que falha antes do redirect.
- [ ] 3.2 `N2` duas abas.
- [ ] 3.3 `N3` logout seguido de login imediato.
- [ ] 3.4 `N5` storage indisponível.
- [ ] 3.5 `N6` PWA offline.

## 4. Fechamento

- [ ] 4.1 `npm run lint && npm run build && npm test -- --run` verdes.
- [ ] 4.2 Atualizar `design.md` com o resultado de 0.2 e com as premissas refutadas.
- [ ] 4.3 Apresentar ao fundador; **não** mergear, **não** fazer deploy, **não** fechar GAP-186.
