---
seq: 4
change: limit-backend-jvm-heap
gate: qa
kind: review
round: 1
reviewer: codex
verdict: não informado
commit: 134b1fe
date: 2026-12-29
---
**REPROVADO para merge**, por validação obrigatória pendente. Não encontrei defeito funcional comprovado nas flags adicionadas.

- **Important — [tasks.md:24](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:24):** a tarefa 1.4 exige, antes do merge, medir a carga padrão e conferir memória, retenção de logs e configuração do ambiente. Continua desmarcada, sem resultados. Sem essa referência, a comparação posterior de desempenho fica comprometida. **Ação:** executar e registrar a validação.

- **Minor — [docker/Dockerfile.cloud:62](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/docker/Dockerfile.cloud:62):** o comentário inverte a regra do G1. A devolução de memória não ocorre “só abaixo” do heap inicial; `-Xms` estabelece um piso para a redução. Isso pode orientar ajustes futuros incorretamente. **Ação:** explicar que evitar `Xms=Xmx` permite reduzir o heap, respeitando o mínimo. [Referência Java 21](https://docs.oracle.com/en/java/javase/21/gctuning/ergonomics1.html).

**Flags e shell:** os valores e a sintaxe correspondem ao design. Não identifiquei quebra concreta pela expansão de `gc*` no conteúdo da imagem. As expansões de porta/perfil são preexistentes. As flags novas foram aceitas pelo Java 21 local; isso não substitui execução no Alpine.

**OpenSpec:** mudança `limit-backend-jvm-heap`, restrita ao arquivo previsto, sem impacto em API ou schema. Implementação alinhada; gate 1.4 pendente.

**Testes:** `tasks.md` registra imagem validada e `clean verify` aprovado. Os relatórios locais consultados apresentam zero falhas/erros, embora os totais divirjam dos registrados. Não reexecutei Maven nem alterei arquivos.

**Riscos residuais:** suficiência dos tetos e comportamento sob carga dependem das validações planejadas; limitar heap não limita toda a memória residente.
