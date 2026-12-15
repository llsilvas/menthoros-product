# Proposal: fix-analysis-block-reason

**Tamanho:** S · **Trilha:** Full (backend + front; persistência do desfecho do bloco de análise e
leitura no app do atleta)
**Iniciativa:** INI-04 — predicado único de visibilidade e publicação ao atleta
**Gaps:** GAP-153 (P2 · CONFIRMED · BROKEN · HIGH · TWO_ROUTES)
**Evidências:** EV-20261205-318, EV-20261205-297, EV-20261205-341
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (pre-mortem pela trilha Full).
- Backend conferido em `develop` `18a7ea65`.
- Gap **não** fecha no merge.

## Problema

O motivo do bloco de análise existe só na escrita e some na leitura.

- O `AtletaWorkoutAnalysisServiceImpl` trata `FAILED`, bloco bloqueado pelo validador e análise
  anterior à change como "sem card" (`AtletaWorkoutAnalysisServiceImpl.java:92`).
- A API colapsa os estados em duas respostas: o `AnaliseWorkoutController` devolve `204` sem corpo
  para "em processamento ou não iniciada" (`AnaliseWorkoutController.java:39,50`).
- Bloco vazio retorna sem gravar motivo; bloco bloqueado grava. Em produção coexistem **1 análise
  bloqueada com motivo** e **1 sem bloco**, indistinguíveis na resposta.
- O front não renderiza nada no estado vazio.

Consequência: falha de geração e ausência legítima de conteúdo ficam iguais para o atleta, o coach e o
suporte, sem rastro de causa.

## Escopo

- Gravar o desfecho do bloco em campo próprio, incluindo bloco vazio e falha de tradução.
- Expor o estado distinguível na leitura do atleta.
- O front renderiza o estado vazio/falho de forma distinguível (em vez de nada).

## Fora de escopo

- Não altera a geração da análise nem o prompt.
- Não muda o fluxo do coach nem cria fila nova.
- Não faz backfill das análises existentes.

## Critérios de aceite

- **A1.** Bloco bloqueado grava o motivo do bloqueio, e a leitura o devolve.
- **A2.** Bloco vazio grava desfecho próprio, distinguível de bloqueado.
- **A3.** Falha de geração também fica distinguível de bloco vazio.
- **A4.** O front mostra o estado distinguível; não há mais "nada" para três situações diferentes.
- **A5.** O `204` de "em processamento" mantém o comportamento atual.

## Cenários negativos

- **N1.** Análise ainda em processamento: `204` preservado (A5).
- **N2.** Análise anterior à change (sem campo novo): leitura não quebra e cai no estado atual.
- **N3.** Bloco com falha de tradução: fica como falha, não como vazio.
- **N4.** Motivo de bloqueio não é exposto ao atleta com detalhe interno do validador; só o estado
  público definido no DoR.

## Riscos

- **R1.** Expor estado de falha pode confundir o atleta. Mitigação: texto curto, sem jargão; detalhe
  técnico fica no lado do suporte.

## Rollback

Reverter o PR. Migration aditiva se necessária; sem backfill.
