# Tasks: fix-analysis-block-reason

`IMPLEMENTATION_AUTHORIZATION = GRANTED` pelo `/menthoros-workflow:implement init` de 2026-12-22 (DoR
fechado; instrução do fundador: init nas changes cujo DoR feche). DoR READY: re-revisão do spec-reviewer
sobre `a88301bb`; passada final do Codex dispensada pelo fundador. Histórico das rodadas na 0.12 e na
0.13. Minors da re-revisão com destino: 3.9 (fixture sem RPE, rota que muda depois do POST, path real
de `AthleteFeedbackService`), 3.1 (condição de `WorkoutDetailDrawer.tsx:80` com os estados novos) e
2.9 (comentário no código: a consulta do `afterCommit` só lê). Branches
`fix/fix-analysis-block-reason` no backend (base `621e6fd`) e no front (base `85eb2ab`), worktrees em
`.worktrees/`. Merge depois de `fix-weekly-close-jump-reason` (4.3); deploy do front antes ou junto do
backend (D2.1). O gap não fecha no
merge.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete` e `src/features/coach` (Q2 decidida: sim).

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
- [x] 0.0 Respostas do fundador registradas (HND-decisoes-onda-atleta-20261221), 2026-12-21. Q1 a Q5,
      Q7 a Q9 levadas ao `proposal.md`, à spec e ao design; Q4 registrada como derivada D5 candidata a
      Gate 3 (T2), sem change aberta. Q6 em conflito com o código (ver 0.8). Tamanho reavaliado para M.
- [x] 0.2 Respostas do fundador às Q1, Q2, Q3 e Q5 e reescrita dos trechos "conforme Q<n>" da spec. —
      2026-12-21. Fica pendente o treino sem RPE fora da janela (ver Q5 do `proposal.md`).
- [x] 0.5 Respostas do fundador às Q6 a Q9. — 2026-12-21: Q7, Q8 e Q9 registradas (3.4 fica; Q8 vira
      0.7; Q9 entra na 5.1). Q6 fechada pela 0.8 em 2026-12-22.
- [x] 0.7 Custo real por análise medido (Sonnet da análise + gerador do bloco + classificador +
      tradução, por relato) e teto fixado (Q8). O envelope de R$1,10 por atleta não foi localizado e
      não serve de referência.
      — 2026-12-22, medido em produção (só leitura, `tb_llm_call` e `tb_analise_workout`, últimos 30
      dias): 8 chamadas `complex` (claude-sonnet-4-6) somam US$ 0,2859, média US$ 0,0357 por análise;
      48 chamadas `simple` (gpt-6-luna: gerador, classificador, tradução e foco semanal juntos) somam
      US$ 0,0052; 8 análises `COMPLETED` no período; ledger desde 2026-09-17, 10 análises desde
      2026-11-05. Estimativa ~US$ 0,037 por análise; ~US$ 0,13/atleta/mês na meta da Q9 (20% com
      relato, ~18 realizados/mês) e ~US$ 0,67 no pior caso (relato em todo treino). Limite: amostra de
      8. **Teto do fundador: US$ 1,00 por atleta por mês, só alerta (não corta a análise).** Q8, A15,
      N9, design D5; tasks 1.14, 2.9 e 5.1.
- [x] 0.8 Nova decisão do fundador para a Q6 reformulada (o treinador vê que a mensagem ao atleta foi
      retida por sugerir mudança de plano?). A resposta de 2026-12-21 supõe pedido do atleta, e
      `AthleteMessageClassifier.java:40-50` classifica o texto da IA. Decide se 1.11, 2.4 e 3.5 ficam.
      — 2026-12-22: **sim**, o treinador vê, na leitura existente, que a mensagem da IA foi retida por
      sugerir mudança de plano (→ A13). 1.11, 2.4 e 3.5 ficam. Mostra o fato, não o texto retido (não é
      persistido, `WorkoutAnalysisListener.java:240,258-259`).
- [x] 0.9 Confirmar o estado público do treino sem RPE e fora da janela (a Q5 decidiu o caso com
      relato) e o estado do treinador para "fora da janela" (Q3 não tem um).
      — 2026-12-22, proposta (não confirmada): **atleta**, sem RPE e fora da janela = "sem análise",
      por consequência da Q3 (só três estados), da Q5 e da Q11 (a janela corta o disparo: um relato ali
      não gera análise, então "aguardando relato" e "em análise" seriam falsos). **Treinador** não fecha
      por consequência: sem RPE em qualquer idade já cai em "sem relato" (`useAnaliseTreinoRealizado.ts`,
      `temRpe`), mas com RPE, fora da janela e sem análise não cabe em nenhum dos quatro rótulos da Q3 e
      hoje vira "indisponível" depois de 12 consultas. Pergunta ao fundador: (a) rótulo diagnóstico
      próprio "fora da janela de análise", derivado de `data_treino`, sem coluna (recomendado);
      (b) reaproveitar "sem relato"; (c) manter "indisponível".
      — 2026-12-22, decidida pelo fundador: **atleta**, sem RPE e fora da janela = "sem análise" (a
      proposta acima fica confirmada; N8). **Treinador**, com RPE, fora da janela e sem análise =
      opção (a), quinto rótulo "Fora da janela de análise", derivado de `data_treino` sem coluna nova,
      no backend (design D3.1). Q3, A14 e N8 registrados; tasks 1.13, 2.8 e 3.7.
- [x] 0.10 Decisão do fundador (Q10 do `proposal.md`, pre-mortem R-1): realizado avulso de dia passado
      entra no A6 (dar entrada no app) ou fica fora do A6 e do denominador da 5.1. Recomendação: fora,
      com derivada. Muda o texto do A6 e a consulta de cobertura da 5.1.
      — 2026-12-22: opção (a), fora do A6 e do denominador da 5.1; dar entrada pela lista de recentes é
      a derivada D6 (sem change). A6, Métrica, R5 e 5.1 ajustados.
- [x] 0.11 Decisão do fundador (Q11 do `proposal.md`, pre-mortem R-4): análise pronta de treino com mais
      de 30 dias continua visível ao atleta? Recomendação: sim (a janela corta só o disparo). Se sim,
      entra task de engenharia: buscar a análise antes de cortar pela janela
      (`AtletaWorkoutAnalysisServiceImpl.java:79-84`), com teste.
      — 2026-12-22: opção (a), a análise pronta segue visível; a janela corta só o disparo. A Q5 vale
      para treino que nunca teve análise. Task de engenharia: 2.7. A6, N6, N7 e R8 ajustados.
- [x] 0.6 Ordem de merge com `fix-weekly-close-jump-reason` (mesmo `WorkoutDetailDrawer`; ver
      "Dependências" do `proposal.md`).
      — 2026-12-22 (decisão de engenharia, aceita pelo fundador): esta change entra **depois** de
      `fix-weekly-close-jump-reason`; o rebase sobre ela e a reconferência do drawer são a task 4.3.
- [x] 0.3 Pre-mortem (trilha Full). — 2026-12-21: **NÃO FEITO**; o `codex exec` parou no limite de uso
      antes de devolver achados. — 2026-12-22: feito (Codex, backend `621e6fd`, front `85eb2ab`,
      veredito NO-GO). Achados conferidos no código: R-1 parcial (avulso do dia tem caminho; passado
      não), R-2 a R-6 confirmados, nenhum refutado. Viraram os riscos R5 a R10 do `proposal.md`, as
      tasks 2.5, 2.6 e 3.6, o ajuste da 5.1 e as decisões 0.10 (Q10) e 0.11 (Q11).
- [x] 0.4 Confirmar a forma de gravar o desfecho (design D1) e a necessidade de migration aditiva.
      — 2026-12-22 (decisão de engenharia, aceita pelo fundador): opção A do D1. Coluna nova
      `atleta_desfecho VARCHAR(20) NULL` em `tb_analise_workout`, com CHECK
      (`PUBLICADO`, `BLOQUEADO`, `VAZIO`, `FALHA`) no padrão da V94 (`tb_llm_call.result`), migration
      aditiva **V127** (V125 é a última em `develop` `621e6fd`; V126 reservada por
      `fix-athlete-partial-execution`). Sem backfill: análise anterior fica nula e cai no comportamento
      atual (N2). Rollback: reverter o código; a coluna fica inerte. O motivo continua em
      `atleta_bloqueado_motivo`. Tasks 2.1 e 2.6 ajustadas.
- [x] 0.12 DoR 2026-12-22 rodada 1: spec-reviewer A NOT READY, B READY, Codex NOT READY sobre
      266e85d4 — correções aplicadas. Achados conferidos em backend `621e6fd` e front `85eb2ab`:
      M1 confirmado (switch só lido na leitura, `AtletaWorkoutAnalysisServiceImpl.java:79`) → D1, N5,
      2.1, 1.9. M2 confirmado (listener inteiro em `REQUIRES_NEW`, `WorkoutAnalysisListener.java:90-92`)
      e M3 confirmado (pool 2-4, `WorkoutAnalysisAsyncConfig.java:20-21`; `PENDING` invisível até o
      commit) → contagem em `afterCommit`, D5, N10, 1.14, 2.9. M4 confirmado (`AthleteHomePage.tsx:90`,
      `selectTodayState.ts:18`) → D2.2, 3.8. M5 confirmado (`apps/menthoros-front/CLAUDE.md`, "E2E is
      mandatory": entrada de dados que alimenta o motor e contrato de API; o
      `tests/e2e/athlete/workout-analysis.spec.ts` hoje afirma que `204` não deixa card) → 3.9. M6
      parcial (o card só exige `id`, os demais campos de `AthleteRealizadoHoje` são opcionais,
      `AthleteHome.ts:34-47`) → D2.2, 3.4. Minors: reanálise com desfecho velho parcial (o `PENDING`
      só fica visível no commit, mas a linha reaproveitada carrega o valor) → D1, 2.1; DTO → D2.1, 2.2;
      A6 x N2 → A6; assinatura do gerador → D1, 2.6; concorrência no mesmo treino → 2.5; reanálise no
      alerta (conta uma vez, não duas) → D5; verify em 2.2-2.4 e 3.1-3.5. Também corrigidos: o
      repositório é `AiWorkoutAnalysisRepository` e o índice é `idx_treino_realizado_atleta` (V1:305);
      `idx_realizado_atleta_data` não existe.

- [x] 0.13 DoR 2026-12-22 rodada 2: spec-reviewer READY, Codex NOT READY (1 Major) sobre 42f1bfaa —
      correções aplicadas. Conferido em backend `621e6fd` e front `85eb2ab`. Major confirmado: o
      `estado` não chegava ao `buildWorkoutAnalysisView` (`:95` mapeia não-`COMPLETED` para
      `pending`), usado também no pós-registro (`ManualTrainingFormPage.tsx:40-48`) → D2.1, A4.1, 3.10.
      Minors: prova do commit no IT por conexão independente e erro SQL real → 2.9; mês derivado do
      `analyzed_at` gravado (`WorkoutAnalysisListener.java:225`, e `:182` no `FAILED`), em
      `America/Sao_Paulo`, com teste de virada → D5, N11, 2.9, 5.1; consulta só de leitura e sem
      filtro de tenant do Hibernate (não existe) → D5; afterCommit provado em IT, não em Mockito →
      1.14; reanálise conta uma vez, limite aceito (o texto já dizia isso; agora explícito) → D5, spec.

## 1. RED — backend

- [x] 1.1 Teste: bloco bloqueado grava motivo e a leitura o devolve ao diagnóstico (A1).
- [x] 1.2 Teste: bloco vazio grava desfecho distinguível (A2).
- [x] 1.3 Teste: falha distinguível de vazio (A3).
- [x] 1.4 Teste: em processamento preservado — `200 PENDING` no atleta, `204` no treinador (A5, N1).
- [x] 1.5 Teste: análise sem o campo novo não quebra (N2).
- [x] 1.6 Teste: a leitura do atleta devolve "aguardando relato" para sem RPE na janela, "em análise"
      para processamento e "sem análise" para bloqueado, vazio, `FAILED`, relato fora da janela e sem
      RPE fora da janela (A6, N6, N8; Q1, Q3, Q5, 0.9).
- [x] 1.7 Teste: resposta do atleta para análise bloqueada não contém o motivo interno (A9, N4).
- [x] 1.8 Teste: `translation_failed = true` com bloco completo segue mostrando o bloco (N3).
- [x] 1.9 Teste: recurso desligado mantém o comportamento atual (N5) e não para a escrita do desfecho.
      verify: `AtletaWorkoutAnalysisServiceImplTest` — switch desligado → vazio (`204`) para análise
      bloqueada, sem `estado`; `WorkoutAnalysisListenerTest` — switch desligado, bloco bloqueado →
      `atleta_desfecho = 'BLOQUEADO'` gravado; mesma linha lida com o switch religado → "sem análise"
      ao atleta e "bloqueado" ao treinador.
- [x] 1.10 Teste: a leitura do treinador distingue `FAILED`, bloqueado e vazio, com o motivo na
      bloqueada (A8; Q2 decidida).
- [x] 1.11 Teste: a leitura do treinador sinaliza a mensagem da IA retida por sugerir mudança de plano
      (`PRESCRICAO_CLASSIFICADOR`), distinta do bloqueio do validador, sem o texto retido e sem fila
      nova (A13; Q6 decidida em 2026-12-22).
- [x] 1.12 Teste: a leitura (atleta e treinador) não chama LLM (A12, Q8).
- [x] 1.13 Teste: a leitura do treinador devolve o desfecho "fora da janela" para treino com RPE, fora
      da janela e sem análise `COMPLETED`/`FAILED` (A14; 0.9).
      verify: teste em `AnaliseWorkoutServiceImplTest` — treino com RPE e `data_treino` de 31 dias
      atrás, sem linha → desfecho "fora da janela"; idem com linha `PENDING` → mesmo desfecho; 31 dias
      com análise `COMPLETED` → análise devolvida como hoje; 29 dias sem linha → vazio (`204`);
      `data_treino` nula sem linha → vazio (`204`).
- [x] 1.14 Teste: análise que leva o atleta acima do teto mensal de custo (US$ 1,00) emite o alerta e
      segue normalmente (A15, N9; 0.7, design D5).
      verify: teste em `WorkoutAnalysisListenerTest` — com a sincronização de transação ativa, o
      listener registra um `afterCommit`; executá-lo com contagem de 28 → counter
      `atleta_analise_teto_custo_excedido_total` +1 e WARN com `tenantId` e `atletaId`; com 27 → counter
      inalterado; a análise é gravada `COMPLETED` como sem o teto (`ModelRouter` chamado) e a contagem
      não é chamada antes do commit. A contagem por atleta, tenant e mês está na 2.9. O teste unitário
      só executa a sincronização à mão (Mockito não faz commit nem dispara `afterCommit`); que ela
      roda depois do commit real é provado no IT da 2.9.

## 2. GREEN — backend

> 2026-12-24, backend `fix/fix-analysis-block-reason` (base `origin/develop` em dia, V126 já em
> `develop`, V127 livre). 1.12 provado por construção: nenhuma das leituras recebe `ModelRouter` nem
> `ChatClient` (teste `leituras_nao_dependem_de_llm`). Contrato dos testes antigos do atleta mudou de
> propósito (Q3): "sem RPE → 204" e "fora da janela → 204" viraram `AGUARDANDO_RELATO` e
> `SEM_ANALISE`; o `AthleteMessageGeneratorTest` passou a esperar a exceção (2.6). ITs:
> `AnaliseWorkoutDesfechoMigrationIT` e `WorkoutAnalysisListenerIT` (concorrência do 2.5, afterCommit com
> leitura por conexão independente e `SELECT 1/0`, alerta concorrente N10, contagem por atleta/tenant/mês
> e virada N11).

- [x] 2.1 Migration `V127__add_atleta_desfecho_to_tb_analise_workout.sql` (design D1, 0.4) e gravação do
      desfecho no `WorkoutAnalysisListener`: `PUBLICADO` (bloco gravado), `BLOQUEADO` (validador ou
      classificador, com `atleta_bloqueado_motivo`), `VAZIO` (bloco ausente ou incompleto), `FALHA`
      (gerador falhou, 2.6, ou análise `FAILED`). A escrita ignora o kill switch (N5 é só leitura;
      design D1). `limparBlocoAtleta` zera também `atleta_desfecho` e `createPending` o chama: linha em
      `PENDING` tem desfecho nulo. A leitura usa a coluna; nula cai na derivação atual (N2). V127 ainda
      livre em `develop` no momento do PR.
      verify: migration aplica do zero e sobre `develop` (IT com Testcontainers/Flyway, no padrão de
      `AtletaSexoMigrationIT`), CHECK recusa valor fora da lista e aceita nulo, com `./mvnw verify`
      (o surefire não roda `*IT`); `WorkoutAnalysisListenerTest` — um caso por desfecho grava o valor
      esperado (publicado, bloqueado pelo validador, bloqueado pelo classificador, vazio, falha do
      gerador, `FAILED`), inclusive com o switch desligado; reanálise de linha `FAILED` com
      `atleta_desfecho = 'FALHA'` → no `save` do `createPending` o desfecho é nulo, e ao fim é o novo
      desfecho; testes de leitura (1.1, 1.2, 1.3, 1.5, 1.10) verdes lendo a coluna, e linha com coluna
      nula lida como hoje.
- [x] 2.2 Exposição do estado na leitura do atleta: elegibilidade com motivo (sem RPE vs. fora da
      janela; fora da janela vence quando os dois valem) e os três estados públicos da Q3 (design D2).
      Contrato (D2.1): campo `estado` (`AGUARDANDO_RELATO`, `SEM_ANALISE`) com `status` nulo; "em
      análise" segue `status = PENDING` e a pronta `COMPLETED`, sem `estado`; `204` só para o switch e
      para a análise anterior à change sem bloco.
      verify: 1.6, 1.7 e 1.9 verdes; `WorkoutAnalysisEligibilityTest` — motivo `SEM_RPE`,
      `FORA_DA_JANELA` (inclusive sem RPE e fora), elegível, e `data_treino` nula elegível;
      `AtletaTreinoControllerTest` — `200` com `estado` e sem `status` para os dois estados novos,
      `200 PENDING` sem `estado`, `204` com o switch desligado.
- [x] 2.3 Desfecho e motivo no DTO da leitura do treinador (A8; design D3).
      verify: 1.10 verde; `AnaliseWorkoutControllerTest` — o JSON traz o desfecho e o motivo da
      bloqueada; linha com `atleta_desfecho` nulo responde como hoje (N2).
- [x] 2.4 Sinal da mensagem retida na leitura do treinador (1.11; A13).
      verify: 1.11 verde; `AnaliseWorkoutControllerTest` — bloqueada com `PRESCRICAO_CLASSIFICADOR`
      traz o sinal, bloqueada pelo validador não, e nenhuma traz texto do bloco.
- [x] 2.5 Re-sync do Strava que preenche o RPE de treino já existente publica `TreinoRegistradoEvent`,
      como o `enriquecerTreinoComStrava` já faz (`StravaActivityServiceImpl.java:414-425`); hoje
      `mergeActivityIntoTreino` (`:672-674`) preenche e `registrar` não publica em UPDATE
      (`IngestaoTreinoRealizadoServiceImpl.java:86-88`). Pre-mortem R-2, risco R6.
      verify: teste em `StravaActivityServiceImplSyncTest` — treino existente sem RPE + atividade com
      `perceivedExertion` → evento publicado uma vez; treino que já tinha RPE → `never()`. A 2.5 torna
      provável dois eventos do mesmo treino ao mesmo tempo (re-sync e "Como foi?"): IT PostgreSQL com
      o listener real (base: `AtletaTreinoFeedbackAnaliseIT`), dois `onTreinoRegistrado` do mesmo treino
      em paralelo com o `ModelRouter` segurado por latch → uma linha só em `tb_analise_workout`
      (`uq_analise_treino`, V26:17), `COMPLETED`, e a execução perdedora só loga (não deixa `FAILED`
      sobre a vencedora). Comando: `./mvnw verify -Dit.test=<IT>` (o `*IT` roda no failsafe).
- [x] 2.6 Falha do gerador do bloco gravada como falha de geração, distinta de bloco incompleto
      (`AthleteMessageGenerator.java:73-76` hoje devolve `Optional.empty()` e o listener grava vazio,
      `WorkoutAnalysisListener.java:242-243`); a análise do treinador continua `COMPLETED`. Forma (D1,
      0.4): a falha grava `atleta_desfecho = 'FALHA'`; o incompleto grava `'VAZIO'`. Pre-mortem R-5,
      risco R9; A3. Assinatura (design D1): `gerar` mantém `Optional<AthleteMessageDto>`, perde o
      `try/catch` (`AthleteMessageGenerator.java:61-76`) e propaga a exceção; `Optional.empty()` = o
      modelo respondeu nada. O listener captura a exceção em volta de `:153`, sem cair no `catch` de
      `:168`. O teste `falha_da_chamada_vira_empty_sem_propagar` do `AthleteMessageGeneratorTest` muda
      de contrato de propósito (a exceção propaga).
      verify: teste em `WorkoutAnalysisListenerTest` — gerador lança → `atleta_desfecho = 'FALHA'`;
      gerador devolve bloco incompleto → `'VAZIO'`; gerador devolve vazio → `'VAZIO'`; os três com
      `status = COMPLETED`; `AthleteMessageGeneratorTest` — exceção da chamada propaga, resposta nula →
      vazio.
- [x] 2.7 `buscarAnalise` busca a análise existente antes de cortar pela elegibilidade
      (`AtletaWorkoutAnalysisServiceImpl.java:79` antes de `:83`): `COMPLETED` com bloco publicado é
      devolvida em qualquer idade; o kill switch (N5) continua cortando antes de tudo; fora da janela
      sem análise pronta (inclusive `PENDING` presa) cai no estado de fora da janela, não em "em
      análise". Q11, risco R8; A6, N6, N7.
      verify: teste em `AtletaWorkoutAnalysisServiceImplTest` — análise `COMPLETED` com bloco de treino
      com 31 dias → devolvida; treino com RPE e 31 dias sem análise → estado de fora da janela ("sem
      análise"), sem `PENDING`.

- [x] 2.8 `AnaliseWorkoutServiceImpl.buscarAnalise` deriva "fora da janela" pela
      `WorkoutAnalysisEligibility` (motivo da 2.2) sobre o treino já carregado (`:36-38`), sem coluna
      nova, e o expõe no campo de desfecho do `AnaliseWorkoutOutputDto` (2.3). Design D3.1; A14.
      verify: 1.13 verde; `AnaliseWorkoutControllerTest` — o caso fora da janela responde `200` com o
      desfecho, e o caso em processamento dentro da janela segue `204` (A5).
- [x] 2.9 Alerta do teto de custo no `WorkoutAnalysisListener` (design D5; A15, N9, N10): depois de
      `createPending`, registrar uma `TransactionSynchronization.afterCommit` (padrão de
      `BatchPlanServiceImpl.java:63-68`) com `tenantId`, `atletaId` e a entidade (o `TenantContext`
      já está limpo quando ela roda). Nela, derivar os limites `[início, fim)` do mês civil em
      `America/Sao_Paulo` a partir do `analyzedAt` já gravado (`WorkoutAnalysisListener.java:225` e
      `:182`; não capturar o mês antes do LLM) e contar as análises do atleta com `analyzed_at` nesses
      limites (consulta nova, só leitura, em `AiWorkoutAnalysisRepository`, junção em
      `tb_treino_realizado.atleta_id`, tenant por parâmetro, sem depender de filtro do Hibernate); se `contagem × custo-referencia-usd >
      teto-atleta-mes-usd` (propriedades novas em `WorkoutAnalysisProperties`, padrão 0,037 e 1,00),
      incrementar `atleta_analise_teto_custo_excedido_total` (tag `tenant`) e logar WARN. Nunca corta a
      análise; exceção no `afterCommit` é capturada e logada. Limites declarados no D5: reanálise de
      `FAILED` conta uma vez; alerta concorrente pode duplicar.
      verify: 1.14 verde; IT do repositório (PostgreSQL/Testcontainers) — a contagem só soma análises
      do atleta e do tenant com `analyzed_at` nos limites (outro atleta, outro tenant e mês anterior
      fora); teste unitário dos limites — `analyzedAt = 2027-01-01T02:59:59Z` (31/12 23:59:59 em
      Brasília) cai em dezembro e `2027-01-01T03:00:00Z` cai em janeiro; IT de virada — análise com
      `analyzed_at` de 01/01 00:00:30 em Brasília e outra de dezembro → a contagem do afterCommit
      soma só a de janeiro (N11); IT do listener (base `AtletaTreinoFeedbackAnaliseIT`, transação
      real) — no `doAnswer` da contagem (bean espiado), uma leitura em **outra thread** (um
      `CompletableFuture` com `JdbcTemplate` sobre o `DataSource`, que pega conexão própria do pool,
      não a vinculada à thread do listener) vê a linha `COMPLETED`, o que prova o commit; depois, a
      mesma chamada executa SQL inválido no PostgreSQL (por exemplo `SELECT 1/0` pelo `JdbcTemplate`
      da thread) e deixa a exceção real sair → após o listener terminar, leitura por conexão
      independente vê a análise `COMPLETED`, com o bloco, e uma segunda análise no mesmo pool conclui
      normalmente; IT
      concorrente — 26 análises commitadas no mês e duas análises do mesmo atleta em paralelo, com o
      `ModelRouter` segurado por latch até as duas estarem em voo → counter ≥ 1 depois das duas (N10).
      Comando: `./mvnw verify`.

## 3. GREEN — front

- [x] 3.1 Renderizar os estados distinguíveis no app do atleta em vez de esconder o card (A4, A6).
      `useAthleteWorkoutAnalysis` lê `estado` antes de `status` (design D2.1) e expõe status próprios
      sem polling; `204` segue `empty`.
      verify: `useAthleteWorkoutAnalysis.test.ts` com timers falsos — `estado = AGUARDANDO_RELATO` e
      `SEM_ANALISE` → status próprio, `getByRealizado` chamado uma vez mesmo depois de
      `INTERVALO_MS * MAX_CONSULTAS`; `PENDING` segue reconsultando; `204` → `empty`;
      `WorkoutDetailDrawer.test.tsx` — o card aparece para os dois estados novos e não aparece em `204`.
- [x] 3.2 Texto público da Q3 ("aguardando relato", "em análise", "sem análise"), sem motivo interno,
      sem chamar o guardrail de "bloqueado" e sem prometer aviso ao treinador (A7, A9, N4), com teste
      de componente por estado.
      verify: `WorkoutAnalysisCard.test.tsx` (ou o componente de estado) — um caso por estado com o
      texto da Q3; nenhum texto contém "bloquead", "falha", "treinador foi avisado" nem
      `PRESCRICAO_CLASSIFICADOR`.
- [x] 3.3 Mostrar o desfecho no `ExecucaoAnaliseBanner` (bloqueado, vazio, falha, sem relato; hoje a
      falha some e bloqueado/vazio se juntam) (A8).
      verify: `useAnaliseTreinoRealizado.test.ts` — `FAILED` com desfecho vira status próprio, não
      `erro`; `ExecucaoAnaliseBanner.test.tsx` — um texto distinto por desfecho (bloqueado com motivo,
      vazio, falha) e "sem relato" como hoje; resposta sem desfecho (N2) renderiza como hoje.
- [x] 3.4 Teste de componente (RED) e implementação: o estado "aguardando relato" abre o "Como foi?"
      existente (`POST /api/v1/atletas/me/realizados/{id}/feedback`), sem pedido ativo do relato (A11;
      Q1 e Q7 decididas; D5 fora). Forma (design D2.2): o drawer renderiza o `TodayFeedbackCard` com
      `realizado={{ id: treinoRealizadoId, percepcaoEsforco: rpeRealizado }}` (a prop só exige `id`),
      sem mudar o tipo da prop e sem buscar o realizado; `onSubmit` chama
      `useAthleteFeedback().enviar(treinoRealizadoId, input)`.
      verify: `WorkoutDetailDrawer.test.tsx` — com `estado = AGUARDANDO_RELATO` o "Como foi?" aparece;
      escolher RPE e enviar → `AthleteFeedbackService.registrarFeedback` chamado com o
      `treinoRealizadoId` do dia e o RPE; com qualquer outro estado o "Como foi?" não aparece;
      `TodayFeedbackCard.test.tsx` segue verde sem mudança.
- [x] 3.5 Teste de componente e implementação do sinal da mensagem retida no `ExecucaoAnaliseBanner`
      ("mensagem ao atleta retida por sugerir mudança de plano"; A13).
      verify: `ExecucaoAnaliseBanner.test.tsx` — bloqueada com sinal do classificador mostra a frase;
      bloqueada pelo validador mostra o texto de bloqueado sem a frase.
- [x] 3.6 Depois do envio do "Como foi?" aberto a partir do estado "aguardando relato", a leitura da
      análise recomeça (hoje `useAthleteWorkoutAnalysis.ts:76` só reconsulta com ID novo e
      `useAthleteFeedback.ts:10-22` só faz o POST). Pre-mortem R-3, risco R7; A11.
      verify: teste de componente do drawer — POST de feedback com sucesso → nova chamada a
      `AthleteAnalysisService.getByRealizado` com o mesmo ID e o card passa a "em análise".

- [x] 3.7 `useAnaliseTreinoRealizado` mapeia o desfecho "fora da janela" para status próprio, sem
      polling, e o `ExecucaoAnaliseBanner` mostra "Fora da janela de análise" (A14; design D3.1).
      verify: `useAnaliseTreinoRealizado.test.ts` com timers falsos — resposta com desfecho "fora da
      janela" → status próprio na primeira resposta, `AnaliseService.getAnaliseTreino` chamado
      **uma vez** mesmo depois de avançar `INTERVALO_MS * MAX_CONSULTAS`, e nunca `indisponivel`
      (não há mais polling de 12 consultas para esse caso); `ExecucaoAnaliseBanner.test.tsx` — o
      status mostra "Fora da janela de análise" e não o texto de "indisponível"; treino sem RPE segue
      `semRpe` sem chamada.
- [x] 3.8 Home consulta a análise do realizado de hoje sem depender de `feedbackRegistradoEm`
      (`AthleteHomePage.tsx:88-91`), para o RPE importado (Strava) e o avulso do dia (A6; design D2.2).
      Em `FEITO_SEM_FEEDBACK` o `TodayFeedbackCard` fica como está e o card de estado entra abaixo
      dele quando a leitura não é `AGUARDANDO_RELATO`; `handleFeedbackSubmit` reconsulta a análise com
      o mesmo id (mecanismo da 3.6).
      verify: `AthleteHomePage.test.tsx` — `realizadoHoje` com `percepcaoEsforco` e sem
      `feedbackRegistradoEm` → `getByRealizado` chamado com o id, "Como foi?" visível e o card "em
      análise" abaixo; com `AGUARDANDO_RELATO` → só o "Como foi?"; envio do feedback → nova chamada a
      `getByRealizado` com o mesmo id; estado `FEITO` segue mostrando a análise no
      `TodayCompletedCard`.
- [x] 3.9 E2E (`apps/menthoros-front/CLAUDE.md`, "E2E is mandatory on critical flows": o relato
      alimenta o motor e a leitura cruza o contrato da API). Atleta, em
      `tests/e2e/athlete/workout-analysis.spec.ts`: drawer de treino concluído sem RPE → "aguardando
      relato" → "Como foi?" → `POST .../feedback` → nova consulta de `.../analise` com o mesmo id →
      "em análise" → `COMPLETED` → card com o bloco; e "sem análise" para resposta `SEM_ANALISE`. O caso
      atual "204 não deixa card" fica restrito a `204`. Treinador, em
      `tests/e2e/coach/execucao-treino.spec.ts`: banner mostra bloqueado, vazio, falha, retida pelo
      classificador e "Fora da janela de análise" a partir das respostas do endpoint.
      verify: `npm run test:e2e -- tests/e2e/athlete/workout-analysis.spec.ts
      tests/e2e/coach/execucao-treino.spec.ts` verde; no teste do atleta, a rota de `.../analise`
      registra as chamadas e a asserção confere duas consultas com o mesmo id, antes e depois do POST.

- [x] 3.10 `buildWorkoutAnalysisView` e cards pós-registro leem o `estado` (D2.1, A4.1; DoR rodada 2).
      O adapter mapeia `AGUARDANDO_RELATO` e `SEM_ANALISE` para status próprios da
      `WorkoutAnalysisViewStatus` (hoje `:95` cai em `pending`); o `WorkoutAnalysisCard` os renderiza
      com o texto da 3.2. Consumidores: `WorkoutDetailDrawer.tsx:40-41`, `AthleteHomePage.tsx:91-93`
      (`TodayCompletedCard`) e `ManualTrainingFormPage.tsx:41-48` (`PostWorkoutFeedbackCard` e
      `FitUploadResultCard`). No pós-registro, "aguardando relato" abre o "Como foi?" como no drawer
      (D2.2: `TodayFeedbackCard` com `{ id: realizadoId }`, `useAthleteFeedback().enviar` e a
      reconsulta da 3.6).
      verify: `buildWorkoutAnalysisView.test.ts` — `estado = AGUARDANDO_RELATO` → status próprio,
      `SEM_ANALISE` → status próprio, `PENDING` → `pending`, `COMPLETED` → `done`;
      `ManualTrainingFormPage.test.tsx` — importação .fit sem RPE com leitura `AGUARDANDO_RELATO` → o
      card mostra "aguardando relato" e o "Como foi?", sem "Analisando…", e `getByRealizado` chamado
      uma vez depois de `INTERVALO_MS * MAX_CONSULTAS`; registro manual com leitura `SEM_ANALISE`
      (geração bloqueada ou falha) → "sem análise", sem "Analisando…"; envio do "Como foi?" no
      pós-.fit → nova consulta com o mesmo id; `AthleteHomePage.test.tsx` — `SEM_ANALISE` no
      `TodayCompletedCard` mostra "sem análise".


- 2026-12-24: front feito em `fix/fix-analysis-block-reason` (commits `c853906` atleta, `3cf4fee`
  treinador), sobre `origin/develop` `b59a289` (0 atrás). Gate: `npm run lint`, `npm run build`,
  `npm run test:run` (3556 testes) e `npm run test:e2e` (232: 230 na primeira rodada; o
  `training-loop.spec` falhou porque o coringa de `/api/**` respondia `[]` à análise que a Home agora
  consulta, e ganhou rota 204; o `smoke-tema.spec` estourou o tempo de fonte no screenshot e passou ao
  rodar de novo). O teste unitário da Home "sem feedback não consulta" mudou com a 3.8.

## 4. Verificação

- [x] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` e
      `npm run test:e2e` no front. Deploy: front antes do backend ou no mesmo deploy (design D2.1).
- [x] 4.2 Nenhum backfill; análises existentes seguem lendo como hoje.
- [x] 4.3 Gate de rebase (0.6): antes do `/pr`, `fix-weekly-close-jump-reason` já está mergeada em
      `develop` (front e backend, se tocar); as branches desta change fazem rebase sobre `origin/develop`
      e o `WorkoutDetailDrawer` é reconferido (card da análise desta change e entrada da declaração do
      pulo da outra convivem).
      verify: `git log origin/develop` contém o merge de `fix-weekly-close-jump-reason`; a branch não
      fica atrás de `origin/develop`; `WorkoutDetailDrawer.test.tsx` e os testes dos dois fluxos verdes
      depois do rebase. Se a outra change ainda não mergeou, esta não abre PR.
      — 2026-12-24: #299 (backend) e #261 (front) mergeadas; as duas branches com 0 commits atrás de
      `origin/develop`; o drawer mantém "Pulei este treino" e o card da análise, testes verdes.

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

Leitura do GAP-153 (A10, handoff HND-bloco-analise-20261220 A5). O gap não fecha no merge.

- [ ] 5.1 Leitura em produção, por tenant, só de treinos realizados **a partir do deploy em `main`**
      (recorte da revisão de 2026-12-21: as 4 bloqueadas anteriores não têm o campo novo, sem
      backfill). Direção esperada: sobe a fração com análise e com RPE; sobe a cobertura de estado
      distinguível. O baseline de 2026-12-20 (9 de 71 com análise; 9 de 71 com RPE; bloqueado 4,
      vazio 0, falha 0, sem relato 62) é referência de ordem de grandeza, não comparação direta.
      **Sucesso (Q9, decidida em 2026-12-21):** 100% dos realizados (vinculados a planejado, Q10) a partir do deploy com estado
      distinguível, e fração com relato (`percepcao_esforco` preenchido) ≥ 20% em 30 dias após o
      deploy (baseline 9/71 = 12,7%). Consultas de leitura:
      - com análise: em `tb_treino_realizado` com `data_treino` desde o deploy, quantos têm linha em
        `tb_analise_workout` com `status = 'COMPLETED'` ÷ total (linha `FAILED` ou `PENDING` não conta;
        pre-mortem R-6); com bloco publicado: dessas, `atleta_como_foi` não nulo; com RPE:
        `count(percepcao_esforco)` ÷ total. Denominador (Q10, 2026-12-22): só realizados com
        `treino_planejado_id` não nulo; o total de avulsos do recorte é registrado à parte;
      - por estado: em `tb_analise_workout` dessas linhas, contagem por desfecho gravado (bloqueado,
        vazio, falha), mais os realizados sem RPE (sem relato);
      - custo por atleta/mês (Q8, teto de US$ 1,00 da 0.7): por mês civil do recorte (em
        `America/Sao_Paulo`, pelo `analyzed_at`, como o alerta), custo unitário
        real = `sum(cost_usd)` de `tb_llm_call` nas rotas `complex` e `simple` ÷ análises do mês
        (`tb_analise_workout` com `status` `COMPLETED` ou `FAILED`); por atleta, análises do mês
        (`tb_analise_workout` → `tb_treino_realizado.atleta_id`) × custo unitário. Registrar o custo
        unitário real contra a referência de US$ 0,037, a mediana e o máximo por atleta contra o teto,
        e o total do counter `atleta_analise_teto_custo_excedido_total`. Acima do teto não reprova a
        change (só alerta); abre a revisão do teto com o fundador. A rota `simple` inclui o foco
        semanal, então o custo unitário sai superestimado (limite declarado);
      - cobertura: realizados vinculados a planejado do recorte sem estado distinguível = 0.
  - responsável: fundador · evidência: as duas leituras, com a data e o SHA em produção
