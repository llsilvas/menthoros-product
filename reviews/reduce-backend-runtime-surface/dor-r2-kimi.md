---
seq: 4
change: reduce-backend-runtime-surface
gate: dor
kind: review
round: 2
reviewer: kimi
verdict: READY
spec_hash: 1e03448363d7e49ef3bb181e35d51276138fb55924f9297d041f125af176b3dc
spec_files: proposal.md=7a42a7f4721e design.md=0f865819dc17 specs/backend-jvm-runtime/spec.md=833fc9634d14
commit: fbe3ac14
date: 2026-12-29
---
**Minor**

- `spec/reduce-backend-runtime-surface/tasks.md:20-21` — O gate diz **“verify: menos de 40”**, mas `proposal.md:58-61` estabelece **“não bloqueia deploy nem causa rollback”** e, acima de 40, manda registrar número e nomes sem novos ajustes. Falta esclarecer se o resultado bloqueia o PR e incluir os nomes na evidência. É divergência de validação, sem alterar a implementação.
- `tasks.md:20-21,28-32` — A5 exige **“executores não retêm threads”** após 30 minutos (`proposal.md:54-56`), mas as validações só exigem contagem total antes/depois do uso. Falta esperar mais que o `keepAlive` e verificar os seis pools individualmente; contagem abaixo de 40 pode passar com algum pool retendo threads. Os seis pools existem e hoje não configuram timeout, por exemplo `WorkoutAnalysisAsyncConfig.java:19-27` e `LLMConfig.java:26-34`.

**Decisões conferidas no código**

- Documentação no perfil base, ausência de override em `cloud`, rotas públicas e 404 para recurso inexistente: **sustains** — `application.yml:138-146,362-369`, `application-cloud.yml:1-96`, `CoreSecurityConfig.java:41-54`, `GlobalExceptionHandler.java:388-396`. `dev` e `local` também não sobrescrevem o Springdoc.
- Scheduler com cinco threads, ausência de configuração do Tomcat e seis `ThreadPoolTaskExecutor`: **sustains** — `application.yml:36-43` e as seis classes indicadas no spec.
- Lote com virtual threads: **sustains** — `BatchPlanAsyncConfig.java:24-26`.
- OTel copiado, mas ausente do `CMD`; `JAVA_OPTS` contém o agente e não é consumido: **sustains** — `Dockerfile.cloud:41,62-71`, `docker-compose.cloud.yml:96-109`.
- Pontos de inserção das flags de Reactor/GC e remoção do `COPY`: **sustains** — `Dockerfile.cloud:41,62-71`.

Não verifiquei as medições de produção, o `generate:api` do frontend nem o conteúdo de `limit-backend-jvm-heap`: esses artefatos não estão no repositório fornecido.

VEREDITO: READY
