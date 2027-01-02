---
seq: 1
change: add-client-ip-diagnostic
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: a16849b9ff8d4e0427fa757672422b7c9b3ee674210f24a00fe295c1fecd77f4
spec_files: proposal.md=d89e7f6ded40 design.md=94cf998eec1d
commit: 81fc4405
date: 2027-01-02
---
**DoR, rodada 1, `add-client-ip-diagnostic`: NOT READY** (um Major, de correção em uma linha). Não li `reviews/`. O `proposal.md` da change de correção resume uma DoR anterior dela.

**Major**
- **M1. Cabeçalho repetido** (`proposal.md:29`, `design.md:3-5`). A spec não manda registrar todas as linhas de um cabeçalho, e `getHeader` devolve só a primeira. Cenário: na V1 (`tasks.md:10`), o cliente forja `X-Forwarded-For` e a borda acrescenta o IP real em outra linha. O log mostra só o valor forjado e o design da correção sai errado. O comportamento da borda não foi verificado, e a correção precisa da regra para cabeçalho duplicado (`fix-public-rate-limit-ineffective/proposal.md:19`). **Corrigir:** A1 exigir todos os valores (`getHeaders`), com teste de duas linhas de XFF.

**Minor**
- Truncar em 200 caracteres (`proposal.md:31`) corta o fim da cadeia, onde entra o IP anexado. Usar forjados curtos ou preservar o fim.
- Variável definida e vazia deve contar como ausente. `MessageDigest.isEqual` de dois vazios dá verdadeiro.
- "Desliga sem deploy" (`design.md:13`): a variável é lida no processo, então exige reinício ou redeploy, sem deploy de código.
- A task 1.1 (`tasks.md:5`) só prova o XFF. Incluir o `remoteAddr` original, os demais cabeçalhos e A3.

**Lentes**
- L1, L2, L3: não se aplicam (sem escrita em banco nem estado).
- L5: não se aplica (sem endpoint novo). L6: não se aplica (sem janela ou prazo).
- L4: aplica (IP é dado pessoal).
  - L4.1: não há delete.
  - L4.2: IP sem máscara vai para console e arquivo com 30 dias (`logback-spring.xml:39-50`), só de sondas com o token. Retenção no Railway não verificada.
  - L4.3: não há gate legal novo identificado.
- L7: aplica (comportamento de biblioteca).
  - L7.1 e L7.2: não se aplicam (sem front).
  - L7.3: nenhum módulo lazy.
  - L7.4: o `javap` citado não tem log salvo e não abri o jar. O teste com servidor real prova.
- L8:
  - L8.1: "original" está definido no design.
  - L8.2: integração e `verify`. A classe precisa terminar em `IT`.
  - L8.3: o teste captura a linha de log.
  - L8.4: é funcionalidade nova, sem defeito de base.
  - L8.5: cabeçalho repetido não coberto (M1).
  - L8.6: servidor real. Há precedente em `LogSecretHygieneServerIT`.
  - L8.7: coerentes. Não há spec delta.
  - L8.8: ambientes nomeados em V1 a V3, sem dono nem data.
- L9:
  - L9.1: duas lentes além de L8 e L9. O diagnóstico já foi separado da correção.
  - L9.2: não depende de outra change.
  - L9.3: sem migration.
  - L9.4: a promoção levar o resto de `develop` está declarada (`proposal.md:44`).

**Decisões conferidas**
- `forward-headers-strategy=framework` (`application.yml:9`): sustenta como default. Valor da variável nos ambientes não verificado.
- Rodar antes do rate-limit: sustenta, há ordem explícita (`PublicEndpointRateLimitFilter.java:44`).
- Proxy `/api/` do front (`nginx.conf.template:56-67`): sustenta.
- Remoção do filtro como task da correção (`fix…/tasks.md:11`): sustenta.
- Não conferidas: wrappers do `spring-web` e ordem do `ForwardedHeaderFilter`, `BACKEND_URL` na rede privada.

Arquivos em `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-client-ip-diagnostic/`.

VEREDITO: NOT READY
