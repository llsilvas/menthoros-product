---
seq: 2
change: add-client-ip-diagnostic
gate: dor
kind: review
round: 1
reviewer: sonnet
verdict: NOT READY
spec_hash: a16849b9ff8d4e0427fa757672422b7c9b3ee674210f24a00fe295c1fecd77f4
spec_files: proposal.md=d89e7f6ded40 design.md=94cf998eec1d
commit: 81fc4405
date: 2027-01-02
---
**DoR `add-client-ip-diagnostic`: NOT READY** (0 Critical, 2 Major). Não abri `reviews/` e não disparei requisições. Passa um pouco das 400 palavras por causa das lentes.

**Major**
1. **A medição não responde ao que a change consumidora pede** (`proposal.md:29`, `design.md:3-4`).
   - A1 só lê o `remoteAddr` original. A Q1 de `fix-public-rate-limit-ineffective/proposal.md:77` pergunta qual chega ao filtro de rate-limit, depois do `ForwardedHeaderFilter` (`PublicEndpointRateLimitFilter.java:159`).
   - Não exige todas as ocorrências de cada cabeçalho. Com `getHeader`, um XFF forjado numa linha e o do proxy em outra aparece só com a primeira. A consumidora precisa da regra para cabeçalho duplicado (linha 17).
   - Correção: registrar também o `remoteAddr` efetivo e usar `getHeaders` (todos os valores), com teste de cabeçalho repetido.
2. **Premissa de biblioteca na versão errada** (`proposal.md:19`). Cita `spring-web` 6.2.9, mas o projeto usa Boot 3.5.14 (`pom.xml:8`), que traz 6.2.18 (também no relatório do surefire). Reconferir na 6.2.18 e corrigir o texto. A conclusão deve se manter, mas não a verifiquei.

**Minor**
- `application-cloud.yml:107` põe root em `warn`. `INFO` só sai se o filtro ficar no pacote `security` (`logback-spring.xml:66`). Fixar o pacote ou usar `WARN`; o teste local não pega isso.
- Variável vazia: header vazio casaria. Tratar como desligado.
- A linha não tem método, path, `Host` nem `X-Forwarded-Proto`, então fica difícil casar cada linha com a chamada de V1.
- Truncar em 200 corta o fim do XFF, onde o proxy acrescenta.
- O teste precisa ser `*IT`; `@Component` entra nos slices `@WebMvcTest`.
- `FORWARD_HEADERS_STRATEGY` (`application.yml:9`) em `native` alteraria o "original". Conferir no Railway.

**Lentes**
- L1, L2, L3: não se aplicam (sem banco nem estado).
- L5: não se aplica (sem endpoint). L6: não se aplica (sem janela ou prazo).
- L4: aplica (IP é dado pessoal).
  - L4.1: sem delete.
  - L4.2: IP sem máscara só de requisições com token; retenção no Railway não conferida.
  - L4.3: sem gate de consentimento para requisições próprias.
- L7: aplica.
  - L7.1, L7.2, L7.3: sem front.
  - L7.4: não atende (Major 2).
- L8:
  - L8.1: "original" definido em `design.md:3-4`.
  - L8.2: nível e comando citados (`tasks.md:5-6`); fixture não descrita.
  - L8.3: asserção sobre o log, que é o efeito.
  - L8.4: sem contraprova (filtro novo).
  - L8.5: cabeçalho repetido não coberto (Major 1).
  - L8.6: servidor real; porta e isolamento não ditos.
  - L8.7: sem delta; proposal e design coerentes.
  - L8.8: V1-V3 sem dono nem data.
- L9:
  - L9.1: duas lentes além de L8/L9; divisão desnecessária.
  - L9.2: sem dependência; a remoção existe em `fix-public-rate-limit-ineffective/tasks.md:11`.
  - L9.3: sem migration.
  - L9.4: risco do token descrito corretamente.

**Decisões conferidas**
- Sustenta: `forward-headers-strategy=framework` (`application.yml:9`).
- Sustenta: o filtro pode ficar antes do rate-limit, de ordem `DEFAULT_FILTER_ORDER - 1` (`PublicEndpointRateLimitFilter.java:44`).
- Sustenta: o nginx repassa `/api/` com XFF (`nginx.conf.template:56-66`).
- Não sustenta: a verificação em `spring-web` 6.2.9.
- Não conferidas: wrappers na 6.2.18, ordem do `ForwardedHeaderFilter` e variáveis do Railway.

VEREDITO: NOT READY
