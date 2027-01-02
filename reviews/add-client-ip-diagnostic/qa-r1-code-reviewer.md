---
seq: 6
change: add-client-ip-diagnostic
gate: qa
kind: review
round: 1
reviewer: code-reviewer
verdict: não informado
commit: 3c61acf
date: 2027-01-02
---
Revisão do commit 3c61acf (`add-client-ip-diagnostic`), só leitura; não rodei a suíte.

**Critical:** nenhum.
**Important:** nenhum.

**Minor** (nenhum bloqueia o PR; caminhos relativos a `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-client-ip-diagnostic/`):

1. `src/test/java/br/com/menthoros/backend/security/ClientIpDiagnosticServerIT.java:53-56`: o A1 pede nove cabeçalhos, mas os testes só conferem os valores de `X-Forwarded-For` e `Forwarded` (este no unitário). A task 1.1 diz "todos os cabeçalhos". Um erro de digitação em `CF-Connecting-IP` ou `X-Envoy-External-Address` passaria verde e só apareceria na medição, como `[]`, que se lê como "o proxy não envia". Conferi os nomes da lista contra a spec e estão corretos.
   - Correção: no IT, enviar os demais (`Host` o `HttpClient` já manda) e afirmar `nome=[valor]` para cada um.
2. `src/main/java/br/com/menthoros/backend/security/ClientIpDiagnosticFilter.java:85`: o valor truncado sai com 501 caracteres (`…` mais 500), e o A3 pede no máximo 500. É cosmético; usar `length() - MAXIMO_POR_VALOR + 1` se quiser o limite exato.

**Conferido, sem achado**
- **Ordem:** -103 fica antes do limite de tamanho (-102) e do rate-limit (-101), e depois do `ForwardedHeaderFilter` (`HIGHEST_PRECEDENCE` no Boot). O IT cobre o caso do 429.
- **Token:** comparação em tempo constante. Variável ausente, vazia ou em branco desliga o filtro. O token é mascarado antes do truncamento, então não sobra fragmento no corte.
- **Log:** sem quebra de linha nos valores; o caminho passa por `uriParaLog`. O pacote `security` está em `INFO` (`logback-spring.xml`), apesar do `root: warn` do perfil `cloud`.
- **Escopo:** o filtro não altera a requisição e não toca em tenant nem no banco.

**Para a medição (V1):** um `Forwarded` ou `X-Forwarded-*` malformado pode ser recusado com 400 pelo `ForwardedHeaderFilter` antes deste filtro, sem gerar linha. O `tasks.md` já pede para forjar só `Forwarded` válido; vale o mesmo para os `X-Forwarded-*`. Isso vem do comportamento conhecido do Spring; não testei aqui.
