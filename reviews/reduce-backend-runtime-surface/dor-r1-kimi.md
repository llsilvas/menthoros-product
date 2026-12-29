---
seq: 2
change: reduce-backend-runtime-surface
gate: dor
kind: review
round: 1
reviewer: kimi
verdict: NOT READY
spec_hash: 30c7336992ede3d1a917fc6d17d5ea0016ae75d127d81e2affcfd0c06157d207
spec_files: proposal.md=e52950e7a918 design.md=63a44e3a7c89 specs/backend-jvm-runtime/spec.md=6be7f1a9d688
commit: bc949211
date: 2026-12-29
---
- **Major — A5 é simultaneamente obrigatório e dispensável.** Em “Critérios de aceite”, `spec/reduce-backend-runtime-surface/proposal.md:54-55` exige “menos de 40 threads”; em “Riscos”, `:100` determina: “Se ainda assim passar de 40, registrar e seguir”. Além disso, V4 manda remover as flags de GC (`tasks.md:30-31`), embora a própria proposta registre piso de 43 threads sem elas (`proposal.md:87-89`). Assim, o rollback previsto viola A5. É preciso decidir se A5 bloqueia deploy/rollback ou é apenas observacional. **not verified in code** — contradição documental.

- **Minor — V4 não define como obter a evidência de GC.** `tasks.md:30-31` exige comparar pausas com a onda 1; `proposal.md:39` delega “log de GC (onda 1)”. O Dockerfile atual não contém `-Xlog:gc` (`code-1/docker/Dockerfile.cloud:62-71`), e a especificação da onda 1 não está disponível. Registrar em V4 a origem dos logs, a consulta e o baseline evita uma validação operacional ambígua.

**Decisões conferidas no código**

- **sustains** — Springdoc permanece habilitado na base, sem overrides em `dev`/`local`; rotas são públicas e recursos ausentes viram 404: `application.yml:138-146,362-369`, `GlobalExceptionHandler.java:388-397`.
- **sustains** — Não há configuração atual de `min-spare`; scheduler usa 5 threads: `application.yml:36-43`.
- **sustains** — Os seis `ThreadPoolTaskExecutor` não habilitam timeout das threads centrais. Os cinco utilizados somam 9; `llmTaskExecutor` está declarado, mas sem consumidores: `LLMConfig.java:24-35` e demais `*AsyncConfig.java`.
- **sustains** — O lote usa virtual threads: `BatchPlanAsyncConfig.java:24-27`.
- **sustains** — Strava, intervals.icu e Garmin usam `HttpClient.create()` sem pool Reactor próprio; `.block()` aparece nos serviços chamadores.
- **sustains** — OTel é copiado, mas o `CMD` não usa `JAVA_OPTS` nem `-javaagent`: `Dockerfile.cloud:41,56-71`, `docker-compose.cloud.yml:95-109`.
- **does not sustain** — A5 como requisito obrigatório, pela contradição acima.
- **Não verificados** — contagens 37/67, produção, `generate:api` do frontend e conteúdo da onda 1: artefatos externos ou ausentes.

VEREDITO: NOT READY
