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
- [ ] 0.2 Respostas do fundador às perguntas Q1 a Q4 e Q6 a Q10 do `proposal.md` (janela, estado
      derivado ou enum, aderência como crédito, gap não fecha no merge, forma do A3, limiar da 5.1,
      rótulo do não declarado, motivo e limiar na fila, segunda declaração) e
      reescrita dos trechos "conforme Q<n>" da spec. A Q2 espera a Q1 de
      `fix-athlete-partial-execution`. A Q5 está fora do DoR. Sem as respostas, o DoR não passa.
- [ ] 0.3 Pre-mortem (trilha Full). — 2026-12-21: rodada parcial do Codex (cota esgotada); achados
      incorporados como R5 a R7 do `proposal.md` (R5 e R6 verificados no código, R7 suposição). Falta
      concluir e definir na spec o resultado da disputa declaração × fechamento (R7).

## 1. RED — backend

- [ ] 1.1 Teste: declarar pulo para dia passado dentro da janela grava `motivo_pulo` (A1, A5).
- [ ] 1.2 Teste: fora da janela é recusado sem gravar (N1).
- [ ] 1.3 Teste: treino `REALIZADO` ou `PARCIAL` não aceita declaração; vínculo e realizado intactos
      (N2, A9). O caso `PARCIAL` exercita a guarda nova da declaração retroativa, não herdada de
      `pularHoje`, que aceita `PARCIAL` (R5).
- [ ] 1.4 Teste: declaração duplicada deixa uma única declaração e nenhum estado novo; a asserção
      sobre o motivo (sobrescreve ou mantém o primeiro) segue a Q10 (N3).
- [ ] 1.5 Teste: fechamento semanal distingue pulo declarado de não executado (A2, A4).
- [ ] 1.6 Teste: plano rejeitado ou em revisão não recebe declaração (N4); plano encerrado não é
      reaberto pela declaração (N5, A9).
- [ ] 1.7 Teste: fila de atenção com 1 pulo declarado e 1 falta dá razões separadas (A8).
- [ ] 1.8 Teste: aderência de semana com 1 pulo declarado e 1 falta tem o mesmo número que sem
      declaração; contagem exposta conforme Q6 (A3).
- [ ] 1.9 Teste: treino declarado e ainda `PENDENTE` no fechamento sai lido como declarado — com a Q2
      em derivar, vira `PERDIDO` com `pulado_em` e `motivo_pulo` preservados; com valor próprio, não é
      rebaixado (N7).
- [ ] 1.10 Teste: declaração sem motivo grava `pulado_em` com `motivo_pulo` nulo e é lida como pulo
      declarado na resposta e na fila (marcador `pulado_em`, R6).
- [ ] 1.11 Teste de concorrência com duas transações: declaração retroativa e fechamento semanal no
      mesmo treino terminam no resultado definido no DoR, sem declaração perdida em silêncio (R7).

## 2. GREEN — backend

- [ ] 2.1 Escrita da declaração retroativa com validação de janela (Q1), estado e visibilidade;
      duplicada conforme Q10.
- [ ] 2.2 Leitura: estado que distingue pulo declarado de não executado, conforme Q2.
- [ ] 2.3 Fila de atenção separa pulo declarado de não executado (A8).
- [ ] 2.4 Aderência: número inalterado; contagem de pulos declarados exposta só se a Q6 escolher
      (A3).
- [ ] 2.5 Fechamento preserva a declaração do treino declarado ainda `PENDENTE`, conforme Q2 (N7).
- [ ] 2.6 Leitores (resposta, fila, contagem) usam `pulado_em` como marcador da declaração, não
      `motivo_pulo` (R6).
- [ ] 2.7 Guarda de `PARCIAL` explícita no caminho da declaração retroativa (R5).
- [ ] 2.8 Resultado da disputa declaração × fechamento implementado como definido no DoR (R7).

## 3. Front (RED → GREEN)

- [ ] 3.1 Teste: `statusDoDia` devolve status distintos para `PERDIDO` com e sem `puladoEm`
      (declarado sem motivo incluso); o sem declaração não é `'pulado'` (A7).
- [ ] 3.2 Teste: hero (`selectTodayState`) não mostra `PULADO` para `PERDIDO` sem declaração (A7).
- [ ] 3.3 Teste de componente: agenda/detalhe do dia oferece "pulei" para dia passado na janela, envia
      o motivo e atualiza a linha; fora da janela não oferece (A6, N1).
- [ ] 3.4 `motivoPulo` e `puladoEm` no tipo `TreinoPlanejado`; `dayStatus.ts`, `selectTodayState.ts`,
      `WeekAgendaRow.tsx` e `WeekOverviewCard.tsx` com o rótulo novo, texto conforme Q8 (A7).
- [ ] 3.5 Entrada de declaração no detalhe do dia (ou linha da agenda), reaproveitando
      `SkipWorkoutDialog` (A6).

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
- [ ] 4.2 Nenhum backfill; contagem de `PERDIDO` históricos inalterada.

## Validação pós-deploy

Métrica de sucesso do handoff HND-pulo-declarado-20261220 (seção 3). O gap não fecha no merge (Q4).

- [ ] 5.1 Leitura em produção, por semana, a partir do deploy em `main` (D0): taxa de `PERDIDO`
      declarados (baseline 0/30, 90 dias até 2026-12-20, medido por `motivo_pulo`; reconferir por
      `pulado_em` na primeira leitura) e dias exibidos como "pulado" sem
      declaração (baseline 30/30; alvo 0). Consultas de leitura, por tenant:
      - declaração: em `tb_treino_planejado` com `data_treino >= D0` e `status_treino = 'PERDIDO'`,
        `count(pulado_em)` ÷ `count(*)`; `count(motivo_pulo)` e a distribuição por motivo como detalhe;
      - rótulo: os mesmos `PERDIDO` com `pulado_em is null` conferidos na agenda de um atleta de
        teste; nenhum exibido como "pulado".
  - responsável: fundador · limiar: Q7 (pendente) · evidência: as duas leituras por semana, com a
    data
