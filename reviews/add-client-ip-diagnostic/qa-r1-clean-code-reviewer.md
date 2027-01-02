---
seq: 8
change: add-client-ip-diagnostic
gate: qa
kind: review
round: 1
reviewer: clean-code-reviewer
verdict: não informado
commit: 3c61acf
date: 2027-01-02
---
Revisão de design do commit 3c61acf: nenhum achado Critical, Important ou Minor que valha corrigir em código temporário. O filtro é pequeno, isolado (3 arquivos novos, sem tocar código existente), reaproveita `StructuredLoggingFilter.uriParaLog` e sai apagando os três arquivos.

Conferido por leitura, sem rodar os testes:
- A linha deve sair no profile `cloud`: `logback-spring.xml` fixa `br.com.menthoros.backend.security` em INFO, apesar de `root: warn` em `application-cloud.yml`.

Uma ressalva de operação, sem mudança de código. Antes de interpretar os logs, confirme que o ambiente não define `FORWARD_HEADERS_STRATEGY=native` (o padrão é `framework`, em `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-client-ip-diagnostic/src/main/resources/application.yml:9`). Com `native`, o Tomcat reescreve `remoteAddr` e os cabeçalhos `X-Forwarded-*` antes de qualquer filtro, então `remoteOriginal` e `X-Forwarded-For` deixariam de ser os originais. O IT só cobre o padrão.

Na remoção, apague também `APP_DIAG_PROBE_TOKEN` do Railway.
