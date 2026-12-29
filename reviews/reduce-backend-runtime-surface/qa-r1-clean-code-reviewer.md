---
seq: 8
change: reduce-backend-runtime-surface
gate: qa
kind: review
round: 1
reviewer: clean-code-reviewer
verdict: não informado
commit: fc84318
date: 2026-12-29
---
**Crítico**

Nenhum.

**Importante**

1. `src/test/java/br/com/menthoros/backend/config/documentation/ApiDocsCloudIT.java:15-16` (mesmo em `ApiDocsCloudReabertoIT.java:14`): a precedência de perfis é o contrário do que o comentário diz. `@ActiveProfiles` herda os perfis da classe base (`inheritProfiles = true`), e o Spring resolve primeiro os do pai, deduplicando. O resultado é `{integration, cloud}`, então `cloud` vence.
   - Efeito: os ITs usam `issuer-uri` e `jwk-set-uri` de `application-cloud.yml`, cujo default é `auth.menthoros.com` (produção), ou o que houver em `KEYCLOAK_*`. O `ddl-auto` passa de `validate` para `none`.
   - Passam hoje porque as requisições são anônimas. O datasource continua no Testcontainers por `@ServiceConnection`.
   - Correção: `@ActiveProfiles(value = {"cloud", "integration"}, inheritProfiles = false)` nas duas classes, mantendo o comentário.
   - Base: comportamento conhecido do resolvedor do Spring; não executei nada.

**Menor**

2. `src/test/java/br/com/menthoros/backend/config/external/ExecutoresSemThreadRetidaTest.java:23-30`: a lista é manual, então um sétimo `ThreadPoolTaskExecutor` sem `allowCoreThreadTimeOut` passa despercebido. Aceitável para o pilot; não vale criar factory nem customizer por isso.

3. `src/test/java/br/com/menthoros/backend/config/RuntimeSurfaceConfigTest.java:21-24`: as duas asserções de `enabled` repetem o que os ITs cloud já provam por comportamento. `min-spare` e `show-actuator` só são cobertos aqui. Pode ficar como está.

As seis linhas de produção e o bloco YAML estão adequados. Repetir uma linha em seis configurações não justifica abstração.
