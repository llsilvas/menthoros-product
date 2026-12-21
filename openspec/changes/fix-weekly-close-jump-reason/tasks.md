# Tasks: fix-weekly-close-jump-reason

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. O gap não fecha no merge.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete`.

---

## 0. DoR / premissas

- [x] 0.1 Conferir em `develop` as linhas citadas. — 2026-12-20, backend `4596100`, front `afeb5d7`:
      batem `TreinoServiceImpl.java:500`, `AtletaTreinoHojeServiceImpl.java:73`,
      `AtletaTreinoController.java:103`, `MotivoPulo.java:8-11`, `AdherenceCalculator.java:73/107`,
      `dayStatus.ts:25`, `WeekAgendaRow.tsx:50`; `finalizarPendentes` em `:178` (chamada `:180`) e
      elegibilidade em `:188` batem com o handoff. Mudaram de linha:
      `EncerramentoSemanaServiceImpl.java` `:176-180`→`:178-182` e `:185-196`→`:188-197` (da
      proposal), `planejadoDeHoje` `:83`→`:85`, `App.tsx:155`→`:156`,
      `CoachAttentionQueueServiceImpl.java:237`→`:289`, `CoachAttentionSignalEvaluator.java:132`→`:143/147`.
      Não batia mais: A3 (aderência não lê status) e a trilha "backend". Achados novos:
      `selectTodayState.ts:23` e `WeekOverviewCard.tsx:30` também chamam todo `PERDIDO` de pulado; o
      tipo `TreinoPlanejado` do front não tem `motivoPulo`.
- [ ] 0.2 Respostas do fundador às perguntas Q1 a Q4, Q6 e Q7 do `proposal.md` (janela, estado
      derivado ou enum, aderência como crédito, gap não fecha no merge, forma do A3, limiar da 5.1) e
      reescrita dos trechos "conforme Q<n>" da spec. A Q2 espera a Q1 de
      `fix-athlete-partial-execution`. A Q5 está fora do DoR. Sem as respostas, o DoR não passa.
- [ ] 0.3 Pre-mortem (trilha Full).

## 1. RED — backend

- [ ] 1.1 Teste: declarar pulo para dia passado dentro da janela grava `motivo_pulo` (A1, A5).
- [ ] 1.2 Teste: fora da janela é recusado sem gravar (N1).
- [ ] 1.3 Teste: treino `REALIZADO` ou `PARCIAL` não aceita declaração; vínculo e realizado intactos
      (N2, A9).
- [ ] 1.4 Teste: declaração duplicada é idempotente (N3).
- [ ] 1.5 Teste: fechamento semanal distingue pulo declarado de não executado (A2, A4).
- [ ] 1.6 Teste: plano rejeitado ou em revisão não recebe declaração (N4); plano encerrado não é
      reaberto pela declaração (N5, A9).
- [ ] 1.7 Teste: fila de atenção com 1 pulo declarado e 1 falta dá razões separadas (A8).
- [ ] 1.8 Teste: aderência de semana com 1 pulo declarado e 1 falta tem o mesmo número que sem
      declaração; contagem exposta conforme Q6 (A3).

## 2. GREEN — backend

- [ ] 2.1 Escrita da declaração retroativa com validação de janela (Q1), estado e visibilidade.
- [ ] 2.2 Leitura: estado que distingue pulo declarado de não executado, conforme Q2.
- [ ] 2.3 Fila de atenção separa pulo declarado de não executado (A8).
- [ ] 2.4 Aderência: número inalterado; contagem de pulos declarados exposta só se a Q6 escolher
      (A3).

## 3. Front (RED → GREEN)

- [ ] 3.1 Teste: `statusDoDia` devolve status distintos para `PERDIDO` com e sem `motivoPulo`; o sem
      declaração não é `'pulado'` (A7).
- [ ] 3.2 Teste: hero (`selectTodayState`) não mostra `PULADO` para `PERDIDO` sem motivo (A7).
- [ ] 3.3 Teste de componente: agenda/detalhe do dia oferece "pulei" para dia passado na janela, envia
      o motivo e atualiza a linha; fora da janela não oferece (A6, N1).
- [ ] 3.4 `motivoPulo` no tipo `TreinoPlanejado`; `dayStatus.ts`, `selectTodayState.ts`,
      `WeekAgendaRow.tsx` e `WeekOverviewCard.tsx` com o rótulo novo (A7).
- [ ] 3.5 Entrada de declaração no detalhe do dia (ou linha da agenda), reaproveitando
      `SkipWorkoutDialog` (A6).

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
- [ ] 4.2 Nenhum backfill; contagem de `PERDIDO` históricos inalterada.

## Validação pós-deploy

Métrica de sucesso do handoff HND-pulo-declarado-20261220 (seção 3). O gap não fecha no merge (Q4).

- [ ] 5.1 Leitura em produção, por semana, a partir do deploy em `main` (D0): taxa de `PERDIDO` com
      `motivo_pulo` (baseline 0/30, 90 dias até 2026-12-20) e dias exibidos como "pulado" sem
      declaração (baseline 30/30; alvo 0). Consultas de leitura, por tenant:
      - declaração: em `tb_treino_planejado` com `data_treino >= D0` e `status_treino = 'PERDIDO'`,
        `count(motivo_pulo)` ÷ `count(*)`;
      - rótulo: os mesmos `PERDIDO` com `motivo_pulo is null` conferidos na agenda de um atleta de
        teste; nenhum exibido como "pulado".
  - responsável: fundador · limiar: Q7 (pendente) · evidência: as duas leituras por semana, com a
    data
