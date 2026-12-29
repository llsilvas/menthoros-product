---
seq: 7
change: reduce-backend-runtime-surface
gate: qa
kind: review
round: 1
reviewer: security-reviewer
verdict: não informado
commit: fc84318
date: 2026-12-29
---
**Veredito:** com `API_DOCS_ENABLED` ausente e o perfil `cloud` ativo, não achei caminho anônimo para o OpenAPI, a UI ou o actuator sensível. Conclusão por leitura de código e bytecode, sem build.

**Crítico:** nenhum.

**Importante**

1. `src/main/resources/application-cloud.yml:93,95`: a variável falha aberta. O springdoc 2.8.5 usa `@ConditionalOnProperty` sem `havingValue` (`matchIfMissing=true`), e no Spring Boot 3.5.4 qualquer valor diferente de `false` habilita. `API_DOCS_ENABLED=""` (variável em branco no Railway), `0`, `no` ou `off` publicam `/api-docs` e a UI para anônimos.
   - Correção: falhar o boot se o valor não for `true` ou `false`. Alternativa: `enabled: false` literal no `cloud`, com reabertura por um perfil `api-docs`, ajustando a proposal.
   - Teste: cobrir `""` e `0` esperando 404.

**Menor**

2. `docker/Dockerfile.cloud:70`: o fechamento depende de o perfil incluir `cloud`. Com `SPRING_PROFILES_ACTIVE=dev` no Railway, a documentação fica aberta e o log raiz em `debug`. Não verifiquei a variável do ambiente; conferir antes do deploy.
3. `config/core/CoreSecurityConfig.java:53` e `application.yml:129,134` (anterior ao diff): qualquer autenticado, atleta inclusive, lê `/actuator/prometheus` e os detalhes de health. As métricas HTTP expõem os templates de URI já chamados, um mapa parcial da API. Correção: exigir role administrativa nesses endpoints.
4. `ApiDocsCloudIT.java:24-25`: faltam `/swagger-ui/swagger-initializer.js`, `/api-docs.yaml`, `/webjars/swagger-ui/index.html` e `/actuator/prometheus` (esperado 401 ou 404).

**Rotas conferidas (anônimo)**
- `/swagger-ui/**`, `/api-docs/**` e `/v3/api-docs/**` seguem em `permitAll`, mas sem handler com o springdoc desligado.
- `/webjars/**`, `/actuator` e `/actuator/prometheus` caem em `anyRequest().authenticated()`.
- `/actuator/health` devolve só o status (`when-authorized`).

**TenantContext e SecurityContext:** `allowCoreThreadTimeOut` nos 6 executores não afeta a propagação. O `TenantContext` é `ThreadLocal` não herdável, e não vi `InheritableThreadLocal`, `TaskDecorator` nem mudança de estratégia do `SecurityContextHolder` em `src/main/java`. A thread recriada nasce limpa, e o código `@Async` já não podia contar com contexto herdado. O `batchPlanExecutor` (virtual threads) não mudou.

Base: `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-reduce-backend-runtime-surface`
