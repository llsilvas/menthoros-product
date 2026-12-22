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
- [x] 0.4 Respostas do fundador registradas (HND-decisoes-onda-atleta-20261221), 2026-12-21. Q2 a
      Q10 levadas a proposal, spec e tasks; Q1 registrada como **em conflito com o código** (o
      fechamento do plano não é o domingo: `CONCLUIDO` sob demanda a partir do `semanaFim` ou pelo
      fallback em `semanaFim` + 3 dias) e pendente de nova decisão; D3 candidata a Gate 3 (T2), sem
      change aberta.
- [x] 0.5 Q1: fundador escolhe a referência da janela (evento `CONCLUIDO` ou data `semanaFim`). Sem
      ela o DoR não passa. — 2026-12-22: **data `semanaFim`** (fim do domingo, no "hoje" do atleta).
      Buraco de até 3 dias até o encerramento aceito como risco (R8). Levada a A1, N1, N3, N5, spec e
      design. Q10 confirmada no mesmo dia (mantém o primeiro `pulado_em`; task 2.9 inalterada).
- [x] 0.2 Respostas do fundador às perguntas Q1 a Q4 e Q6 a Q10 do `proposal.md` (janela, estado
      derivado ou enum, aderência como crédito, gap não fecha no merge, forma do A3, limiar da 5.1,
      rótulo do não declarado, motivo e limiar na fila, segunda declaração) e
      reescrita dos trechos "conforme Q<n>" da spec. A Q2 espera a Q1 de
      `fix-athlete-partial-execution`. A Q5 está fora do DoR. Sem as respostas, o DoR não passa.
      — 2026-12-21: Q2 a Q10 respondidas (ver 0.4); falta a Q1 (0.5).
      — 2026-12-22: Q1 respondida (0.5) e os trechos "conforme Q1" da spec reescritos. As perguntas
      novas do pre-mortem (Q11 a Q13) têm tasks próprias (0.6 a 0.8).
- [x] 0.3 Pre-mortem (trilha Full). — 2026-12-21: rodada parcial do Codex (cota esgotada); achados
      incorporados como R5 a R7 do `proposal.md` (R5 e R6 verificados no código, R7 suposição). Falta
      concluir e definir na spec o resultado da disputa declaração × fechamento (R7).
      — 2026-12-21, segunda rodada (`codex exec --sandbox read-only`): **pre-mortem NÃO FEITO** — o
      Codex leu a change e o código e parou por limite de uso antes de emitir achados. Nenhum achado
      incorporado; nada simulado. Repetir depois da renovação da cota.
      — 2026-12-22, terceira rodada (Codex, backend `621e6fd`, front `85eb2ab`): **concluído, veredito
      NO-GO**. 7 achados, cada um conferido no código: 6 confirmados (R-1, R-2, R-4 a R-7) e 1 parcial
      (R-3), nenhum refutado; entram no `proposal.md` como R9 a R15. Engenharia: R12 (tasks 1.12,
      2.10, 3.4), R14 (3.3, 3.5), R15 (1.8, 2.4, 3.6, 3.7), R11 (2.8, conforme Q12). Produto: Q11 (R9),
      Q12 (R10), Q13 (R13). A disputa R7 continua sem resultado definido.
- [ ] 0.6 Decisão do fundador — Q11: como o `DOR` declarado chega ao treinador quando a severidade
      fica abaixo do corte da fila (R9). Muda o A8 e o teste 1.7. Sem ela o DoR não passa.
- [ ] 0.7 Decisão do fundador — Q12: plano `CONCLUIDO` antes do fim do `semanaFim` aceita declaração
      (R10). Muda N1/N5 e os testes 1.2 e 1.6, e decide se a 2.8 trava o plano (R11). Sem ela o DoR não
      passa.
- [ ] 0.8 Decisão do fundador — Q13: plano reaberto (visível ao atleta) aceita declaração nos treinos
      não congelados (R13). Muda N4 e o teste 1.6. Sem ela o DoR não passa.

## 1. RED — backend

- [ ] 1.1 Teste: declarar pulo para dia passado dentro da janela grava `pulado_em` e `motivo_pulo`,
      a partir de `PENDENTE` e de `PERDIDO` sem declaração em plano não fechado (A1, A5).
- [ ] 1.2 Teste: depois do `semanaFim` (hoje do atleta em `semanaFim` + 1) é recusado sem gravar,
      com o plano `CONCLUIDO` e com o plano ainda não encerrado; no próprio `semanaFim` é aceito (N1,
      N5, Q1). Plano `CONCLUIDO` antes do `semanaFim`: conforme Q12 (0.7).
      verify: os três casos de fronteira com `Clock` fixo; nenhuma linha alterada nos recusados
- [ ] 1.3 Teste: treino `REALIZADO` ou `PARCIAL` não aceita declaração; vínculo e realizado intactos
      (N2, A9). O caso `PARCIAL` exercita a guarda nova da declaração retroativa, não herdada de
      `pularHoje`, que aceita `PARCIAL` (R5).
- [ ] 1.4 Teste: declaração duplicada deixa uma única declaração e nenhum estado novo; dentro da
      janela o motivo é sobrescrito e o primeiro `pulado_em` mantido, inclusive no pulo de hoje
      repetido; depois do fechamento é recusada (N3, Q10).
- [ ] 1.5 Teste: fechamento semanal distingue pulo declarado de não executado (A2, A4).
- [ ] 1.6 Teste: plano rejeitado ou em revisão não recebe declaração (N4); plano encerrado não é
      reaberto pela declaração (N5, A9).
- [ ] 1.7 Teste: fila de atenção com 1 pulo declarado (motivo `DOR`) e 1 falta dá razões separadas,
      motivo visível, `DOR` marcado e severidade igual à de 2 não cumpridos (A8, Q9).
- [ ] 1.8 Teste: aderência de semana com 1 pulo declarado e 1 falta tem o mesmo número que sem
      declaração e expõe contagem de pulos declarados = 1 em `AderenciasSemanalDto` (A3, Q3, Q6, R15).
      verify: `GET /api/v1/atletas/me/aderencia` devolve o campo novo com 1; `totalPlanejado` e
      `totalRealizado` iguais aos da mesma semana sem declaração
- [ ] 1.9 Teste: treino declarado e ainda `PENDENTE` no fechamento vira `PERDIDO` com `pulado_em` e
      `motivo_pulo` preservados e sai lido como declarado (N7, Q2).
- [ ] 1.10 Teste: declaração sem motivo grava `pulado_em` com `motivo_pulo` nulo e é lida como pulo
      declarado na resposta e na fila (marcador `pulado_em`, R6).
- [ ] 1.11 Teste de concorrência com duas transações: declaração retroativa e fechamento semanal no
      mesmo treino terminam no resultado definido no DoR, sem declaração perdida em silêncio (R7).
- [ ] 1.12 Teste: `GET` da home do atleta expõe `puladoEm` em `proximoTreino` para `PERDIDO` declarado
      sem motivo e omite para `PERDIDO` sem declaração (R12, R6).
      verify: os dois casos no mesmo dia; campo aditivo, os demais campos de `ProximoTreino` inalterados

## 2. GREEN — backend

- [ ] 2.1 Escrita da declaração retroativa com validação de janela (Q1), estado e visibilidade;
      duplicada sobrescreve o motivo e mantém `pulado_em` (Q10).
- [ ] 2.2 Leitura: pulo declarado derivado de `PERDIDO` + `pulado_em`, sem valor novo no enum (Q2).
- [ ] 2.3 Fila de atenção separa pulo declarado de não executado, mostra o motivo, marca `DOR` e mantém
      o declarado no limiar (A8, Q9). Mesmas linhas de `fix-athlete-partial-execution`
      (`CoachAttentionQueueServiceImpl.java:286-291`, `CoachAttentionSignalEvaluator.java:137-148`).
- [ ] 2.4 Aderência: número inalterado; contagem de pulos declarados exposta ao lado do número (A3,
      Q6), em `AderenciasSemanalDto` (campo aditivo; R15).
      verify: 1.8 verde; contrato OpenAPI só ganha o campo
- [ ] 2.5 Fechamento preserva a declaração do treino declarado ainda `PENDENTE` (N7, Q2).
- [ ] 2.6 Leitores (resposta, fila, contagem) usam `pulado_em` como marcador da declaração, não
      `motivo_pulo` (R6).
- [ ] 2.7 Guarda de `PARCIAL` explícita no caminho da declaração retroativa (R5).
- [ ] 2.8 Resultado da disputa declaração × fechamento implementado como definido no DoR (R7). Se a
      Q12 recusar plano `CONCLUIDO`, a declaração e o encerramento travam o plano
      (`findByIdAndTenantIdForUpdate`), porque os `@Version` do treino e do plano não se cruzam (R11).
      verify: 1.11 verde; com a Q12 em "recusa", o teste de duas transações cobre treino já `PERDIDO`
- [ ] 2.9 `pularHoje` mantém o primeiro `pulado_em` numa segunda declaração do mesmo treino (hoje
      regrava, `AtletaTreinoHojeServiceImpl.java:74`) (Q10).
- [ ] 2.10 `puladoEm` em `AtletaHomeDto.ProximoTreino` (`AtletaHomeDto.java:98-104`), preenchido em
      `AtletaProgressServiceImpl.java:282-292` (R12).
      verify: 1.12 verde

## 3. Front (RED → GREEN)

- [ ] 3.1 Teste: `statusDoDia` devolve status distintos para `PERDIDO` com e sem `puladoEm`
      (declarado sem motivo incluso); o sem declaração não é `'pulado'` (A7).
- [ ] 3.2 Teste: hero (`selectTodayState`) não mostra `PULADO` para `PERDIDO` sem declaração e mostra
      para `PERDIDO` com `puladoEm` sem motivo, lendo `proximoTreino.puladoEm` (A7, R12).
- [ ] 3.3 Teste de componente: a agenda oferece "pulei" para dia passado na janela nos dois caminhos —
      linha expandida (treino sem etapas e sem realizado, que não abre o drawer) e `WorkoutDetailDrawer`
      —, envia o motivo e atualiza a linha; fora da janela não oferece (A6, N1, R14).
      verify: um caso por caminho, mais o caso fora da janela
- [ ] 3.4 `motivoPulo` e `puladoEm` no tipo `TreinoPlanejado` e `puladoEm` no `proximoTreino` do tipo
      `AthleteHome`; `dayStatus.ts`, `selectTodayState.ts`, `WeekAgendaRow.tsx` e `WeekOverviewCard.tsx`
      com o rótulo novo "sem registro" (A7, Q8, R12).
- [ ] 3.5 Entrada de declaração na linha expandida da agenda e no detalhe do dia, reaproveitando
      `SkipWorkoutDialog` (A6, R14; hoje a linha expandida só tem ação no dia de hoje,
      `WeekAgendaRow.tsx:174`).
      verify: 3.3 verde
- [ ] 3.6 Teste: `buildAdherenceReading` soma a contagem de pulos declarados das 4 semanas e o
      `AdherenceBlock` a mostra ao lado do "N de M", sem mudar N, M nem o percentual (A3, Q6, R15).
      verify: leitura com 1 pulo declarado mostra a contagem 1; sem o campo (API antiga), nada aparece
- [ ] 3.7 Campo da contagem em `AthleteAderencia` (`types/AthleteProgress.ts`), em
      `buildProgressReadings.ts` e em `AdherenceBlock.tsx` (R15).
      verify: 3.6 verde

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
  - responsável: fundador · limiar (Q7, decidida 2026-12-21): ≥ 25% dos `PERDIDO` com `pulado_em` em
    30 dias a partir de D0, só treinos em dia com plano visível ao atleta · evidência: as duas leituras por semana, com a
    data
