---
seq: 1
change: reduce-backend-runtime-surface
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 30c7336992ede3d1a917fc6d17d5ea0016ae75d127d81e2affcfd0c06157d207
spec_files: proposal.md=e52950e7a918 design.md=63a44e3a7c89 specs/backend-jvm-runtime/spec.md=6be7f1a9d688
commit: bc949211
date: 2026-12-29
---
## DoR: reduce-backend-runtime-surface

Não li `reviews/`. Passou um pouco de 500 palavras para responder cada pergunta das lentes.

### Major
**M1. A reabertura da documentação está errada para o Swagger UI.**
- A spec diz que a documentação fecha e "reabre com `SPRINGDOC_API_DOCS_ENABLED=true`" (`proposal.md:29-30`, mitigação em `:103`).
- A própria mudança grava `springdoc.swagger-ui.enabled=false` no `cloud` (`design.md:8-9`), e hoje ele é uma chave separada (`application.yml:141-143`). A variável não altera essa chave.
- Cenário: alguém liga a variável no ambiente de testes, `/api-docs` volta e `/swagger-ui.html` continua 404.
- Correção: citar também `SPRINGDOC_SWAGGER_UI_ENABLED=true`, ou dizer que só o JSON reabre.

### Minor
1. A5 e o delta (`spec.md:16`, SHALL < 40) contradizem `proposal.md:100`, que manda "registrar e seguir". Definir o que acontece com o requisito se falhar, para não arquivar um SHALL falso.
2. V1 não diz como tirar o dump. A imagem é JRE alpine (`Dockerfile.cloud:33`); indicar `kill -3` ou `/proc/<pid>/task/*/comm`.
3. A parte de configuração pode entrar antes (`tasks.md:1`). Se chegar a `develop` antes da promoção da onda 1, a promoção a leva à produção antes do V1 e mistura as medições.
4. A tarefa 1.2 deve pedir contexto completo (`@SpringBootTest`). `/v3/api-docs` não serve de contraprova, pois o caminho configurado é `/api-docs` (`application.yml:140`).
5. V3 depende de haver um lote em produção nos 7 dias; prever o que fazer se não houver.

### Lentes
L1, L2, L3, L4 e L6: não se aplicam (sem escrita em banco, estado novo, dado pessoal ou regra temporal).

**L5: aplica**
- L5.1: 404 com `status`, `error` e `message` (`GlobalExceptionHandler.java:388-394`).
- L5.2: a mensagem ecoa o caminho pedido (`:394`); comportamento já existente.
- L5.3: não há identificadores.
- L5.4: GET repetido dá o mesmo resultado.
- L5.5: rotas públicas, sem tenant (`application.yml:362-369`).
- L5.6: `backend-jvm-runtime` ainda não existe em `openspec/specs/`; nasce na onda 1.
- L5.7: no front, a busca achou só `package.json` (excluído `src/api`).

**L7: aplica**
- L7.1 a L7.3: não se aplicam (sem ciclo de navegador).
- L7.4: não li o bytecode do springdoc 2.8.5. O 404 e a contagem de threads vêm da medição local relatada, sem log salvo que eu tenha visto. Strava, intervals.icu e Garmin usam `HttpClient.create()`, com loops compartilhados. O LLM síncrono usa `SimpleClientHttpRequestFactory` (`MultiModelConfig.java:201`). O uso do caminho de streaming (`:197`) não foi conferido.

**L8**
- L8.1: "ocioso" não está definido.
- L8.2: A1 a A4 são verificáveis; A5 é manual.
- L8.3: A5 mede o efeito, a contagem de threads.
- L8.4: A1 falha hoje em `/api-docs` por responder 200.
- L8.5: antes e depois do lote está coberto.
- L8.6: não há E2E.
- L8.7: ver Minor 1.
- L8.8: V1 a V4 têm responsável e prazo relativo; ver Minor 5.

**L9**
- L9.1: duas lentes além de L8 e L9; não exige divisão.
- L9.2: a onda 1 não foi mergeada (`Dockerfile.cloud:65` ainda usa `MaxRAMPercentage`); a sequência está declarada.
- L9.3: não há migration.
- L9.4: a margem curta do A5 está descrita.

### Decisões conferidas
| Decisão | Resultado |
|---|---|
| 1. Desligar por configuração, rotas públicas, 404 | sustenta; a reabertura não (M1) |
| 2. `min-spare` 2, sem configuração atual do Tomcat | sustenta |
| 3. Scheduler fica em 5 | sustenta o tamanho; não conferi o cálculo das 3 threads simultâneas |
| 4. Seis executores sem `allowCoreThreadTimeOut` | sustenta |
| 5. `ioWorkerCount=2` | sustenta |
| 6. Flags de GC | não conferido (efeito em threads e pausas) |
| 7. Jar do OTel copiado e não usado (`Dockerfile.cloud:41,62-71`) | sustenta |
| `JAVA_OPTS` morto no compose (`docker-compose.cloud.yml:96-102`) | sustenta |

Também não conferi as 67 threads e o 200 em produção.

Arquivo a corrigir: `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/reduce-backend-runtime-surface/proposal.md`

VEREDITO: NOT READY
