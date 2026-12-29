---
seq: 1
change: limit-backend-jvm-heap
gate: qa
kind: review
round: 1
reviewer: code-reviewer
verdict: não informado
commit: 134b1fe
date: 2026-12-29
---
**Veredito: APROVADO.** Nenhum achado Critical ou Important no diff (`origin/develop...134b1fe`). O merge ainda depende da task 1.4 da spec, que está aberta.

**Conferido**
- As flags do `CMD` (`docker/Dockerfile.cloud:64-75`) são exatamente as do `design.md`, e só esse arquivo mudou. O `-javaagent` não foi removido nem adicionado.
- A sintaxe de `-Xlog:gc*:stdout:time,level,tags` está correta. O `*` sem aspas dentro do `sh -c` só expandiria se houvesse em `/app` um arquivo começando por `-Xlog:gc`.
- Multi-tenancy, LLM, segurança e domínio não são tocados (não há Java no diff).
- Não rodei build, container nem testes. Os valores efetivos e o `BUILD SUCCESS` são os registrados nas tasks 1.2 e 1.3.

**Critical:** nenhum.

**Important:** nenhum.

**Minor**
1. `docker/Dockerfile.cloud:62`: o comentário diz que o G1 "só devolve memória ao sistema abaixo do heap inicial", o que se lê como o contrário do pretendido. O piso do encolhimento é o heap mínimo, que o `-Xms` fixaria. Sugestão: `# Sem -Xms: o G1 não encolhe o heap abaixo dele, e o Railway cobra a memória em uso.`
2. `docker/Dockerfile.cloud:63`: "Sem teto de code cache" não é literal, porque o padrão da JVM limita a 240 MB (`ReservedCodeCacheSize=251658240`, registrado na task 1.2). Sugestão: `# Code cache no padrão da JVM (240 MB): um teto menor, se enchesse, desligaria o JIT sem erro nem reinício.`
3. `docker/Dockerfile.cloud:68-69`: `-XX:+ExitOnOutOfMemoryError` não cobre o estouro de memória direta. Esse erro é lançado por código Java (`Bits.reserveMemory` ou Netty), então a chamada falha e o processo segue de pé. A `proposal.md` já registra o risco. Não peço mudança de código, mas na V3 e na V7 vale buscar também `Direct buffer memory` e `OutOfDirectMemoryError` no log.

**Observação para a validação (não é defeito do diff):** com o serviço ocioso o G1 pode passar muito tempo sem coletar, e aí o heap commitado após um pico não volta ao sistema, mesmo sem `-Xms`. Se a V5 ou a V6 mostrarem isso, `-XX:G1PeriodicGCInterval` é candidato para uma change posterior.

**Pendências de processo**
- A task 1.4 (linha de base em `develop`, limite de memória, retenção de log e `BATCH_PLAN_LLM_*`) precisa ser feita antes do merge. Sem ela, a V3 não tem com o que comparar a duração.
- A V3 precisa passar antes da promoção para `main`.
