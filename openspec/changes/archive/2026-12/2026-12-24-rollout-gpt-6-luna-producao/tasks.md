# Tasks — rollout-gpt-6-luna-producao

Prazo duro: `main` com a troca antes de **2027-01-14**. Todas as tasks são de ambiente (coach-fundador).

- [x] 1.1 Conferir na conta OpenAI se há modelo fine-tunado (CA1). — Nenhum modelo fine-tunado na conta (confirmado pelo coach-fundador em 2026-11-30).
- [x] 1.2 Congelar o baseline com a consulta de aceite do proposal arquivado; registrar valores e data (CA2).
      **Registrado em 2026-12-24** (leitura de `tb_llm_call` e `tb_plano_semanal` em produção), janela
      2026-10-24 a 2026-11-21: rota `plano` com `gpt-4o-2024-08-06`, 7 gerações (9 chamadas), 3 falhas
      (33,3% das chamadas), p95 68,0 s (máximo 70,6 s); aceite: 3 `APROVADO` e 1 `AGUARDANDO_REVISAO`
      (3 de 3 decididos aprovados).
- [x] 2.1 Smoke no `develop`: 1 plano por arquétipo, 1 `simple`, 1 `expert`, 1 análise de treino; conferir
      `tb_llm_call` (CA3).
- [x] 2.2 **Dispensada (2026-11-30): pulada antes da promoção a `main` por decisão do coach (ver Registro).** Ensaio do rollback: rebasear `chore/rollback-openai-para-gpt4o`, deploy num ambiente de teste,
      gerar 1 plano com gpt-4o; reaplicar e gerar 1 com gpt-6-luna (CA4).
- [x] 3.1 **Dispensada (2026-11-30): pulada antes da promoção a `main` por decisão do coach (ver Registro).** 1 semana de planos reais em `develop`; consulta de falha/p95 por semana e modelo (CA5).
- [x] 3.2 Avisar as assessorias do pilot; PR `develop → main`; registrar a data do merge (CA6).
      Front e backend **juntos**: menthoros-front#228 (política 2026-11-15) e o `develop → main` do backend,
      deploy em sequência. A versão da política é comparada por igualdade exata — com só um dos dois em
      produção, o aceite do cadastro e o consentimento de trajeto respondem 409 `CONSENT_VERSION_STALE`.
- [x] 4.1 4 semanas pós-`main`: aceite vs baseline, n ≥ 20 (CA7). Registrar o resultado e arquivar.
      **Encerrada como inconclusiva por n, em 2026-12-24, por decisão do fundador.** A janela
      2026-11-21 a 2026-12-19 fechou com n = 3 planos revisados (2 `APROVADO`, 1 `REJEITADO`); até
      2026-12-22, n = 4 (3 `APROVADO`, 1 `REJEITADO`), contra os n ≥ 20 do CA7. O volume é de 1 a 4
      planos por mês: esperar 20 levaria meses e passaria do prazo do rollback (2027-01-14). Observado
      no período, sem força estatística: rota `plano` com `gpt-6-luna`, 4 gerações (4 chamadas),
      0 falha (baseline 33,3%), p95 28,7 s (baseline 68,0 s), aceite 3/4 contra 3/3 do baseline. CA7
      não fecha e não dispara rollback.

## Registro

- 2.1: smoke no `develop` feito pelo coach-fundador (2026-11-20).
- 3.2: `main` com a troca em **2026-11-21** — menthoros-backend#253 (`97d714a`) e menthoros-front#228 (`e6267e6`),
  mergeados 10:12 UTC e deployados no mesmo dia, em sequência. Prazo de 2027-01-14 cumprido (CA6).
- Puladas antes da promoção, por decisão do coach: 1.2 (baseline), 2.2 (ensaio do rollback) e 3.1 (semana de
  medição em `develop`). O baseline (1.2) foi montado depois, com as 4 semanas anteriores a 2026-11-21.
- 1.2: baseline congelado em 2026-12-24 (valores na 1.2).
- 4.1: janela de 4 semanas até **2026-12-19**; encerrada como inconclusiva por n em **2026-12-24**, por
  decisão do fundador. Ledger em produção: 53 chamadas `gpt-6-luna` de 2026-12-07 a 2026-12-22 (48
  `simple`, 5 `plano`), 0 falha, US$ 0,018 no total; 0 chamada `gpt-4o` depois de 2026-11-21 (última em
  2026-11-10).

## Arquivamento (2026-12-24)

Encerrada e arquivada em 2026-12-24: 7/7 tasks fechadas (2.2 e 3.1 dispensadas pelo coach em 2026-11-30,
1.2 e 4.1 registradas em 2026-12-24). Sem código nesta change: a troca está em `main` desde 2026-11-21
(backend #253, `97d714a`; front #228, `e6267e6`) e em produção desde então. Fica aberta, sem dono por
esta change, a dívida de nunca ter ensaiado o rollback (2.2): a branch `chore/rollback-openai-para-gpt4o`
e o próprio `gpt-4o` expiram em 2027-01-14.
