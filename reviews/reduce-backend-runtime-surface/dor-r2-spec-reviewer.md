---
seq: 3
change: reduce-backend-runtime-surface
gate: dor
kind: review
round: 2
reviewer: spec-reviewer
verdict: READY
spec_hash: 1e03448363d7e49ef3bb181e35d51276138fb55924f9297d041f125af176b3dc
spec_files: proposal.md=7a42a7f4721e design.md=0f865819dc17 specs/backend-jvm-runtime/spec.md=833fc9634d14
commit: fbe3ac14
date: 2026-12-29
---
## DoR `reduce-backend-runtime-surface`: READY

Não li `reviews/`. Sem Critical nem Major. Excedi um pouco as 350 palavras por causa das lentes obrigatórias.

**Gaps (todos Minor)**
1. `tasks.md:21` exige "menos de 40" como `verify`, mas `proposal.md:58-61` diz que a meta não bloqueia. Trocar por "registrar a contagem".
2. `specs/.../spec.md:26-28`: threads de event loop e de GC são criadas sob demanda. Redigir como "no máximo 2".
3. `tasks.md:33-35` (V4) pressupõe 7 dias de log da onda 1 em produção, e nada exige isso. Este deploy também altera a janela de 30 dias do V6 da onda 1.
4. A medição (`proposal.md:87-95`) não tem log salvo, e o efeito de `ioWorkerCount` não foi lido na biblioteca.

**Lentes**
- L1, L2, L3, L4 e L6 não se aplicam: não há escrita, estado, dado pessoal ou janela de negócio.
- L5 aplica.
  - L5.1: 404 com `{status,error,message}` (`GlobalExceptionHandler.java:388-396`).
  - L5.2: a mensagem ecoa o caminho pedido (`:394`), comportamento já existente.
  - L5.3: sem identificadores.
  - L5.4: GET idempotente.
  - L5.5: rotas anônimas, sem tenant (`application.yml:362-369`).
  - L5.6: `backend-jvm-runtime` não existe em `openspec/specs/`; nasce com os deltas `ADDED`.
  - L5.7: o front gera o cliente do backend local (`package.json:11`).
- L7 aplica.
  - L7.1 e L7.2: não há front.
  - L7.3: nenhum módulo lazy de front.
  - L7.4: gap 4.
- L8 aplica.
  - L8.1: "ocioso" está definido no A5.
  - L8.2: tasks têm comando.
  - L8.3: os testes de rota provam o efeito; threads são contadas em V2 e V3.
  - L8.4: no baseline `/api-docs` dá 200.
  - L8.5: repetição não checada.
  - L8.6: porta e mecanismo não definidos na 1.2.
  - L8.7: gaps 1 e 2.
  - L8.8: V1 a V4 têm responsável e prazo ou gatilho.
- L9 aplica.
  - L9.1: duas lentes além de L8 e L9.
  - L9.2: a onda 1 não está no código (`Dockerfile.cloud:65`) e está sequenciada.
  - L9.3: sem migration.
  - L9.4: a margem da meta está descrita.

**Decisões conferidas**
- Docs desligadas no `cloud`, mantendo `public-paths`: sustenta (`application.yml:138-146`, `CoreSecurityConfig.java:43-44`, handler `:388`).
- `min-spare` 2: sustenta, não há configuração de Tomcat hoje.
- Scheduler em 5: sustenta (`application.yml:36-39`).
- Seis executores: sustenta. O `LLM-` não tem uso encontrado, o que bate com "até 9 threads".
- Remover o agente OTel: sustenta (`Dockerfile.cloud:41,62-71`).
- `JAVA_OPTS` morto no compose: sustenta (`docker-compose.cloud.yml:96-102`).

**Não checado:** efeito de `ioWorkerCount` e das flags de GC em execução, contagens de threads e o 404 do Swagger UI em execução.

VEREDITO: READY
