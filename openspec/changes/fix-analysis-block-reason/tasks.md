# Tasks: fix-analysis-block-reason

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. O gap não fecha no merge.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete` (e `src/features/coach` se a Q2 responder sim).

---

## 0. DoR / premissas

- [x] 0.1 Conferir em `develop` `AtletaWorkoutAnalysisServiceImpl.java:92` e
      `AnaliseWorkoutController.java:39,50`. — 2026-12-20, backend `4596100`, front `afeb5d7`: `:92`
      bate (bloco `:91-93`); `AnaliseWorkoutController.java:39,50` bate, mas é o endpoint do
      treinador (a leitura do atleta devolve `200 PENDING` em processamento e `204` para "sem
      análise", `AtletaTreinoController.java:152`). Do handoff: `WorkoutAnalysisEligibility.java:35` e
      `:43-44`, `AtletaTreinoController.java:143` e `:124`, `AthleteMessageClassifier.java:28` batem;
      o retorno por elegibilidade mudou de `:80-82` para `:79-81` e inclui o kill switch. Lidos também
      `WorkoutAnalysisListener.java:140-153`, `:238-265`, `AnaliseWorkoutServiceImpl.java:40-66`,
      `AtletaTreinoFeedbackServiceImpl.java:73`, `useAthleteWorkoutAnalysis.ts:10,49-52` e
      `WorkoutDetailDrawer.tsx:80`.
- [ ] 0.2 Respostas do fundador às perguntas Q1, Q2, Q3 e Q5 do `proposal.md` (estado "sem relato",
      leitura do treinador, vocabulário público em coerência com a Q1 de
      `fix-athlete-partial-execution`, treino fora da janela) e reescrita dos trechos "conforme Q<n>"
      da spec. A Q4 está fora do DoR. Sem as respostas, o DoR não passa.
- [ ] 0.3 Pre-mortem (trilha Full).
- [ ] 0.4 Confirmar a forma de gravar o desfecho (design D1) e a necessidade de migration aditiva.

## 1. RED — backend

- [ ] 1.1 Teste: bloco bloqueado grava motivo e a leitura o devolve ao diagnóstico (A1).
- [ ] 1.2 Teste: bloco vazio grava desfecho distinguível (A2).
- [ ] 1.3 Teste: falha distinguível de vazio (A3).
- [ ] 1.4 Teste: em processamento preservado — `200 PENDING` no atleta, `204` no treinador (A5, N1).
- [ ] 1.5 Teste: análise sem o campo novo não quebra (N2).
- [ ] 1.6 Teste: a leitura do atleta devolve estado distinto para sem RPE, bloqueado, vazio e
      `FAILED` (A6; o caso sem RPE conforme Q1, o fora da janela conforme Q5).
- [ ] 1.7 Teste: resposta do atleta para análise bloqueada não contém o motivo interno (A9, N4).
- [ ] 1.8 Teste: `translation_failed = true` com bloco completo segue mostrando o bloco (N3).
- [ ] 1.9 Teste: recurso desligado mantém o comportamento atual (N5).
- [ ] 1.10 Teste: a leitura do treinador distingue `FAILED`, bloqueado e vazio, com o motivo na
      bloqueada (A8, só se a Q2 responder sim).

## 2. GREEN — backend

- [ ] 2.1 Persistência do desfecho do bloco (design D1; migration aditiva se necessária).
- [ ] 2.2 Exposição do estado na leitura do atleta, incluindo "sem relato" conforme Q1 (design D2).
- [ ] 2.3 Desfecho e motivo no DTO da leitura do treinador (A8, só se a Q2 responder sim; design D3).

## 3. GREEN — front

- [ ] 3.1 Renderizar os estados distinguíveis no app do atleta em vez de esconder o card (A4, A6).
- [ ] 3.2 Texto público conforme Q3, sem motivo interno e sem chamar o guardrail de "bloqueado" (A7,
      A9, N4), com teste de componente por estado.
- [ ] 3.3 Mostrar o desfecho na tela de análise do treinador (A8, só se a Q2 responder sim).

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
- [ ] 4.2 Nenhum backfill; análises existentes seguem lendo como hoje.

## Validação pós-deploy

Leitura do GAP-153 (A10, handoff HND-bloco-analise-20261220 A5). O gap não fecha no merge.

- [ ] 5.1 Leitura em produção, por tenant, nos 90 dias até a data da leitura, a partir do deploy em
      `main`: contagem por estado e total de treinos com análise, comparados com o baseline de
      2026-12-20 (9 de 71 com análise; 9 de 71 com RPE; bloqueado 4, vazio 0, falha 0, sem relato 62).
      Consultas de leitura:
      - com análise: em `tb_treino_realizado` com `data_treino` nos 90 dias, quantos têm linha em
        `tb_analise_workout` ÷ total; com RPE: `count(percepcao_esforco)` ÷ total;
      - por estado: em `tb_analise_workout` dessas linhas, contagem por desfecho gravado (bloqueado,
        vazio, falha), mais os realizados sem RPE (sem relato).
  - responsável: fundador · evidência: as duas leituras, com a data e o SHA em produção
