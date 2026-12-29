---
seq: 3
change: limit-backend-jvm-heap
gate: qa
kind: review
round: 1
reviewer: clean-code-reviewer
verdict: não informado
commit: 134b1fe
date: 2026-12-29
---
**Veredito: aprovado com ressalva.** As flags batem com o design (`docker/Dockerfile.cloud:67-73`). Os dois comentários são necessários, porque explicam ausências que alguém tenderia a "corrigir", mas a linha 62 precisa ser reescrita. Nada foi editado. O comportamento da JVM citado abaixo vem de conhecimento do HotSpot e não foi executado nesta revisão.

**Important**

- `docker/Dockerfile.cloud:62`: comentário incorreto e ambíguo (princípio: comentário deve explicar o porquê com exatidão).
  - "o G1 só devolve memória ao sistema abaixo do heap inicial" diz que a devolução acontece abaixo do heap inicial. É o contrário: o G1 não encolhe o heap abaixo do mínimo.
  - O limite é o heap mínimo (`MinHeapSize`), não o inicial. O `-Xms` fixa os dois, e por isso os conceitos se confundem.
  - Cenário: quem ler pode concluir que é preciso um heap inicial alto para haver devolução, e acrescentar `-Xms`, justamente o que o comentário quer impedir.
  - Sugestão: `# Sem -Xms: ele vira o piso do heap, e o G1 não devolve memória abaixo disso (o Railway cobra o que está em uso).`
  - A ausência do `-Xms` não garante devolução no ocioso, porque o G1 só redimensiona o heap em ciclos de coleta. O comentário não deve prometer isso.

**Minor**

- `docker/Dockerfile.cloud:63`: a ideia está certa, mas a redação é imprecisa.
  - "Sem teto de code cache" sugere que não há limite. Há o padrão da JVM, de 240 MiB (`ReservedCodeCacheSize=251658240`, registrado na task 1.2).
  - "Sem erro" é quase certo: não há `OutOfMemoryError`, mas a JVM emite um aviso `CodeCache is full. Compiler has been disabled.`. Com o flushing padrão, o compilador pode voltar a ser ligado.
  - Sugestão: `# Code cache no padrão da JVM (240 MiB): um teto menor, se enchesse, pararia o JIT só com um aviso, sem OOM nem reinício.`
- `docker/Dockerfile.cloud:67` (opcional): o `1024m` é o valor com mais chance de ser alterado e não tem o porquê no arquivo. Uma linha bastaria: `# -Xmx: ponto de partida para manter o processo abaixo de 1,5 GB residentes; ainda não validado em produção.`

Os demais comentários do arquivo continuam válidos com a mudança, inclusive o das linhas 59-61 sobre flags inline. Não vi over-engineering no diff.

Arquivo: `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/docker/Dockerfile.cloud`
