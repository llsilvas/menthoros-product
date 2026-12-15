# Proposal: fix-weekly-close-jump-reason

**Tamanho:** M · **Trilha:** Full (backend; estado de fechamento semanal e escrita da declaração de
pulo)
**Iniciativa:** INI-04 — predicado único de visibilidade e publicação ao atleta
**Gaps:** GAP-149 (P1 · CONFIRMED · FRAGMENTED · HIGH · TWO_ROUTES)
**Evidências:** EV-20261205-286, EV-20261205-305, EV-20261205-332, EV-20261205-326
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (pre-mortem pela trilha Full).
- Backend conferido em `develop` `18a7ea65`.
- Gap **não** fecha no merge.

## Problema

O fechamento semanal marca em lote os treinos `PENDENTE` elegíveis como `PERDIDO`
(`EncerramentoSemanaServiceImpl.finalizarPendentes`, `:176-180`, elegibilidade em `:185-196`, com
`marcarTreinosPerdidos`).

O canal de declaração de pulo só alcança o dia corrente: o único chamador de `setMotivoPulo` é
`AtletaTreinoHojeServiceImpl.java:73`. Medido: **34 de 36** treinos dos últimos 90 dias estão
`PERDIDO` e **0 pulos declarados** em 36 de 36.

Consequência (E7): o rótulo `PERDIDO` é calendário, não comportamento. O atleta não tem como dizer
"pulei de propósito" depois do dia, e o treinador lê o mesmo valor para os dois casos.

Leitura refutada que a spec não deve repetir: o fechamento em lote **não** sobrescreve nem apaga
`motivo_pulo` — ele nunca escreve motivo. A causa é a janela do canal de declaração, não a
sobrescrita.

## Escopo

- Permitir a declaração de pulo para treino de dia passado dentro da janela do plano, gravando o
  motivo.
- Preservar a distinção entre **pulo declarado** e **não executado** no estado lido pelos
  consumidores (rótulo do dia e aderência).
- O fechamento semanal continua marcando os não executados como hoje.

## Fora de escopo

- Não altera a fórmula de aderência (só a leitura do estado).
- Não mexe em GAP-141 (plano reaberto) nem no congelamento.
- Não muda o fechamento para exigir aprovação.
- Sem backfill dos 34 `PERDIDO` históricos.

## Critérios de aceite

- **A1.** É possível declarar pulo para treino de dia passado dentro da janela, e `motivo_pulo` é
  gravado.
- **A2.** Depois do fechamento semanal, um treino com pulo declarado é distinguível de um treino não
  executado sem declaração, na resposta e na tela do atleta.
- **A3.** A leitura de aderência distingue os dois casos (sem mudar a fórmula).
- **A4.** O fechamento semanal continua marcando `PERDIDO` os pendentes elegíveis não declarados.
- **A5.** Teste exercita o dia corrente e um dia passado da mesma semana.

## Cenários negativos

- **N1.** Declaração fora da janela do plano: recusada com erro de negócio, sem gravar.
- **N2.** Declaração para treino já `REALIZADO`: não altera estado nem motivo.
- **N3.** Declaração duplicada: idempotente, um motivo por treino.
- **N4.** Treino de dia passado de plano rejeitado ou em revisão: não recebe declaração.
- **N5.** Semana já encerrada e reaberta: declaração tardia não reabre o plano.
- **N6.** Atleta sem plano na data: nada muda.

## Riscos

- **R1.** Esconder `PERDIDO` pode parecer relaxar a cobrança de execução. Mitigação: `PERDIDO` segue
  para não declarado; o que muda é o pulo declarado ser nomeado.
- **R2.** A distinção no estado pode afetar consumidores que leem `status_treino`. Mitigação: A3
  limita a leitura; nenhum consumidor novo.

## Rollback

Reverter o PR. Backend, sem migration destrutiva.
