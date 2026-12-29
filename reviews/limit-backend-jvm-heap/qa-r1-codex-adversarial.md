---
seq: 5
change: limit-backend-jvm-heap
gate: qa
kind: review
round: 1
reviewer: codex-adversarial
verdict: não informado
commit: 134b1fe
date: 2026-12-29
---
**REPROVADO — falta cumprir um gate explícito antes do merge.**

- **[Critical] [tasks.md:24](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:24)** — A tarefa 1.4 continua aberta: faltam duração da carga padrão, contadores e conferência de paridade entre ambientes. Sem essa linha de base, V3 não consegue demonstrar o limite de regressão de 1,5×. **Ação:** registrar as evidências antes do merge; exigir V3 antes de promover a produção.

- **[Important] [docker/Dockerfile.cloud:69](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/docker/Dockerfile.cloud:69)** — O teto de memória direta de 64 MiB assume que integrações concorrentes cabem nesse orçamento. V3 exercita geração em lote; V2 verifica ingestão e análise separadamente, sem exigir sobreposição. Portanto, passar ambos não demonstra segurança sob carga combinada. A própria proposta reconhece que esgotamento direto pode falhar chamadas sem encerrar a JVM: reinício automático não resolve necessariamente. **Ação:** incluir carga simultânea representativa e registrar consumo direto, erros e latência antes da promoção. É uma lacuna de validação, não uma falha já reproduzida.

- **[Minor] [docker/Dockerfile.cloud:62](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/docker/Dockerfile.cloud:62)** — A explicação sobre devolver memória “abaixo do heap inicial” está invertida em relação ao piso definido por `-Xms`. Omiti-lo também não garante redução imediata após um pico. **Ação:** corrigir o comentário para não orientar ajustes futuros com uma premissa falsa. [Referência Java 21](https://docs.oracle.com/en/java/javase/21/docs/specs/man/java.html).

**OpenSpec:** `limit-backend-jvm-heap` identificado; flags e escopo conferem. Somente um Dockerfile mudou, sem alteração de API, isolamento ou migrations.

**Testes:** `tasks.md` registra imagem validada e `clean verify` aprovado; relatórios locais corroboram ausência de falhas, incluindo resumo Failsafe com 531 testes. Não reexecutei comandos que escrevem arquivos.

**Riscos residuais:** os tetos podem provocar OOM mesmo com memória disponível nos 8 GB; OOM repetido pode esgotar três reinícios. Folga de 1,5 GB, ausência de healthcheck e code cache padrão permanecem riscos aceitos, sem nova objeção.
