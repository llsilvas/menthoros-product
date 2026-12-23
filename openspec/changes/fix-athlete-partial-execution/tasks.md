# Tasks: fix-athlete-partial-execution

`IMPLEMENTATION_AUTHORIZATION = GRANTED` pelo `/menthoros-workflow:implement init` de 2026-12-22 (DoR
fechado; instrução do fundador: init nas changes cujo DoR feche). DoR READY: re-revisão do spec-reviewer
sobre `4ddb2356`; Codex dispensado pelo fundador (limite de uso até 26/12). Minors com destino: 2.10
(`SemanaAdesaoDto`/`TaxaAdesaoWidget.tsx:84` inteiro), 3.8 (barra de `AdherenceBlock.tsx:23` com
decimal) e 4.6 (ordem de deploy). Branches `fix/fix-athlete-partial-execution` no backend (base
`621e6fd`) e no front (base `85eb2ab`), worktrees em `.worktrees/`. Merge antes de
`fix-weekly-close-jump-reason`. O gap não fecha no merge.

DoR 2026-12-22 rodada 1: spec-reviewer x2 NOT READY sobre b7186c17 (M1, M2); Codex não rodou (limite
de uso), passada pendente; correções aplicadas (design D16 a D21; spec com capability nova e cenários
N11, N12, N12b, N12c, C1 a C6, A7f; tasks 0.5, 1.21 a 1.28, 2.11 a 2.14; 1.6, 1.9, 1.19, 2.5 e 5.1
reescritas).

DoR 2026-12-22, confirmações e R5 (fundador): confirmados sem correção da fração pelo atleta, fração 0
recusada e "Concluí" com prescrito; alterado: o treinador pode marcar `PERDIDO` um `PARCIAL` (1.23 e
2.11 reescritas); R5: "Concluí" vincula o avulso do dia (design D22; tasks 1.29 a 1.31, 2.15; 1.5
reescrita). Residual do R5 (concluir → importar) aberto nesta rodada; decidido abaixo.

DoR 2026-12-22 rodada 2: spec-reviewer NOT READY (M-A) sobre d3aaafb1; Codex interrompido e
dispensado — correções aplicadas (M-A: lock por `lockRow` + `refresh`, D18, 2.13, 1.25; m1: evento
`AFTER_COMMIT` registrado no D18; m2: avulso na lista de pendentes como limite declarado, D22 e N11;
P1: `MEDIA` não chega à fila, critérios de 1.6, 1.14, A7 e A7b realinhados, D19; P2: contagens sem
arredondar na API, escala 3, D13, 1.18, 2.10, 3.7, 3.8; P3: tabela D16 conferida completa, linha do
mapper).

DoR 2026-12-22, resíduo R5 e auditoria da fração (fundador): concluir → importar fica limite declarado
com change derivada sugerida `dedup-concluir-importar-reconciliacao` (1.5 não testa essa ordem); a
fração anterior do `PARCIAL` marcado `PERDIDO` pelo treinador fica em log estruturado, sem schema novo
(1.23 e 2.11 detalhadas).

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete`.

---

## 0. DoR / premissas

- [x] 0.1 Confirmar em `develop` as linhas citadas: `TreinoExecucaoStatus.java:11`,
      `AthleteWorkoutPage.tsx:132`, `TreinoServiceImpl.java:618`,
      `TreinoPlanejadoRepository.java:158`. — 2026-12-20, backend `4596100`, front `afeb5d7`: todas
      batem. Também as do handoff: `MetricasAdesaoService.java:97-140`, `IntervalsIcuActivityMapper.java:87`,
      `TreinoServiceImpl.java:645-650`, `AtletaProgressServiceImpl.java:176-182`; a fila mudou de linha
      (`CoachAttentionQueueServiceImpl.java:289`, `CoachAttentionSignalEvaluator.java:143/147`). O teste
      da navegação ao log está em `AthleteWorkoutPage.test.tsx:69`.
- [x] 0.2 Respostas do fundador às perguntas Q1 a Q4 e Q6 a Q8 do `proposal.md` (representação do
      parcial, leitor que manda, importação, passo de relato, limiar do gap, quem declara o parcial,
      leitura do treinador) e reescrita dos trechos "conforme Q<n>" da spec. A Q5 está fora do DoR.
      — 2026-12-21, HND-decisoes-onda-atleta-20261221: todas decididas e levadas a proposal, design,
      spec e tasks. Q5: derivada D1 candidata a Gate 3 (T2), sem change aberta.
- [x] 0.2a Respostas do fundador registradas (HND-decisoes-onda-atleta-20261221), 2026-12-21.
- [x] 0.2b Pendentes que o fundador não decidiu, a fechar no DoR: (a) regra concreta do re-match de
      `PARCIAL` em `findFirstForManualMatch` (R11, N9); (b) se só `PARCIAL` na janela dispara o sinal
      `ADERENCIA` e se pesa na severidade (A7); (c) valor de um `PARCIAL` sem fração nos leitores (N10).
      — 2026-12-22: decidido pelo fundador (pacote DoR (a)-(f)): (a) `PARCIAL` fora dos elegíveis do
      re-match; (b) `PARCIAL` sozinho não dispara `ADERENCIA` nem pesa na severidade; (c) sem fração
      vale 0,5; e, no mesmo pacote, (e) parcial não cria realizado e (f) soma da fração com DTOs
      inteiros. Design D7, D8, D9, D11, D12; spec A3, A7b, A7c, N9, N10.
- [x] 0.2c Efeitos de (e) e (f) não cobertos pelo pacote, a decidir antes do DoR fechar (design D12,
      "Em aberto"): (i) o que mostram os campos `int` de contagem (`Aderencia4SemanasDto.realizado`,
      `AderenciasSemanalDto.totalRealizado`, `AderenciaJanela.cumpridos`) com fração; (ii)
      `AderenciaJanela` é record interno com `aderencia` `Double` sem arredondamento
      (`AdherenceCalculator.java:214-217`), não DTO inteiro; (iii) registro manual avulso no dia de um
      `PARCIAL` faz a aderência diária contar 100% (`MetricasAdesaoService.java:118-120` conta todo
      realizado do dia), contra a fração e contra divergência = 0 (A7, A10).
      — 2026-12-22: decidido pelo fundador. (i) contagens de feitos decimais ("1,5 de 4"), mudança de
      contrato em `Aderencia4SemanasDto.realizado`, `AderenciasSemanalDto.totalRealizado` e
      `DiaAdesaoDto.treinosRealizados` (`BigDecimal`; escala 1 na decisão, corrigida para escala 3 sem
      arredondar no DoR rodada 2, P2, design D13); percentual segue inteiro; emenda (f).
      (ii) a fração entra em `AderenciaJanela.aderencia` sem arredondamento; `cumpridos` vira `double`
      interno, sem exposição. (iii) dia com `PARCIAL` vale a fração (ou 0,5) mesmo com avulso; (a) e (e)
      mantidos. Design D13 a D15; spec A7c, A7d, A7e; proposal "Impacto de contrato"; tamanho M → L.
      Backend `621e6fd`, front `85eb2ab`. Conflito C1 (app do treinador, Q8) reportado ao fundador.
      — 2026-12-22: C1 decidido. App do treinador só formata (3.9); `calcularSemana` e visão da
      assessoria ficam limite declarado (candidata a derivada). Change única L, deploy coordenado.
- [x] 0.3 Confirmar se há migration necessária para o parcial. — 2026-12-21: sim, nenhum campo guarda
      fração nem etapas concluídas (P2); falta decidir onde vive a coluna aditiva e o tipo.
      — 2026-12-22: decidido pelo fundador (pacote DoR (a)-(f), item (d)): `fracao_execucao
      NUMERIC(4,3)` nula em `tb_treino_planejado`, migration V126 (V125 é a última em `develop`
      `621e6fd`; V126 livre), sem backfill; rollback do código deixa a coluna. Design D10; task 2.9.
- [x] 0.4 Pre-mortem (trilha Full). — 2026-12-20, Codex adversarial sobre backend `4596100` e front
      `afeb5d7`: 8 achados, 6 verificados no código e conferidos nesta sessão; viraram R5 a R10 no
      `proposal.md`, A5b e N8 na spec e as tasks 1.4, 1.5, 1.11, 1.12 e 2.6. Corrigiu um fato da
      proposal (o match manual já vincula). Revisão de produto (product-reviewer): Refine leve,
      incorporada (A8b, A9b, N3, N5, N7, Q7, Q8, consultas da 5.1).

- [x] 0.5 Gate de ordem com `fix-weekly-close-jump-reason` (design D21): esta change entra em
      `develop` primeiro.
      verify: antes do `/implement init`, `fix-weekly-close-jump-reason` não está mergeada em
      `develop` (`git log origin/develop` sem o merge dela); se estiver, rebasear esta sobre ela e
      conciliar `avaliarAderencia`, `AderenciasSemanalDto` e a guarda de `PARCIAL` em `pularHoje`
      antes de seguir
- [x] 0.6 Passada do Codex no DoR (não rodou na rodada 1 por limite de uso).
      verify: parecer registrado aqui, com os achados levados à spec ou descartados com motivo
      2026-12-22: no init, `fix-weekly-close-jump-reason` não está mergeada em `develop` (`621e6fd`);
      0.6: Codex dispensado pelo fundador (limite de uso até 26/12; a passada da rodada 2 foi interrompida
      sem veredito e as pistas P1 a P3 foram conferidas no código e levadas à spec, ver proposal).

## 1. RED — backend

- [x] 1.1 Teste: concluir treino planejado grava `REALIZADO` e vínculo ao realizado (A1, A6).
- [x] 1.2 Teste: plano fora de `VISIVEL_AO_ATLETA` não recebe vínculo; treino com `revisaoPendente` em
      plano visível também não; reaberto sem revisão pendente recebe (A5, A5b, N1).
- [x] 1.3 Teste: parcial declarado na tela grava `PARCIAL` + fração: por etapas, por duração sem etapas,
      e ausente com prescrito zero (A3, A3b, N10).
- [x] 1.4 Teste: clique duplo não duplica, com duas transações reais e retry após resposta perdida (N2,
      R6).
- [x] 1.5 Teste: atividade importada no mesmo dia não duplica na ordem importar → concluir, com a
      importação vinculada ou avulsa, e com falha da conciliação Garmin (N4, R5, D22).
      verify: importação vinculou → `concluir` 200 idempotente com o id dela (D17); importação avulsa
      (inclusive FIT `PENDENTE` com listener falho) → 1.29; nos dois, um único `TreinoRealizado` do
      atleta na data. A ordem concluir → importar **não é testada aqui**: é limite declarado
      (resíduo do R5, DoR 2026-12-22) e vai para a change derivada `dedup-concluir-importar-reconciliacao`
- [x] 1.6 Teste: divergência aderência × fila = 0 para um `PARCIAL` (A7, design D19).
      verify: `PARCIAL` 0,5, único do dia, nenhum `PERDIDO` em 14 dias → aderência diária do dia 50%,
      `AdherenceCalculator` soma 0,5 (quatro semanas, semanal, progressão) e
      `avaliarAderencia(0, 1)` vazio; na fila (`CoachAttentionQueueService`, que só exibe severidade
      ≥ `ALTA`, D19), 2 `PERDIDO` + 1 `PARCIAL` → nenhum item `ADERENCIA` (com o `PARCIAL` contando seria
      `ALTA`) e 3 `PERDIDO` + 1 `PARCIAL` → item `ALTA` com "Treinos perdidos (14d)" = 3 e "Treinos
      parciais (14d)" = 1, `sourceRules` sem `PARCIAL`; no evaluator, `avaliarAderencia(1, 1)` → `MEDIA`
      com as duas evidências = 1
- [x] 1.7 Teste: atividade importada em dia de treino planejado fica `REALIZADO`, nunca `PARCIAL` (A8).
- [x] 1.8 Teste: o "Como foi?" aceita os cinco sinais (RPE, dor, fadiga, sono, recuperação) e o
      realizado de conclusão direta aceita o relato; o readiness lê o RPE (A9); sem RPE, o fator vem
      ausente, não zero (A9b).
      2026-12-23: `AtletaTreinoExecucaoIT.Contrato.conclusaoDiretaAceitaRelato` (realizado do "Concluí" nasce com RPE nulo e aceita os cinco sinais); a leitura do RPE pelo readiness e o fator ausente sem RPE estão nos testes da 1.12 (`AtletaProgressServiceImplTest`).
- [x] 1.9 Teste de regressão: a conciliação automática existente continua vinculando planejado
      `PENDENTE` e não duplica ao reprocessar (A8b). Não é escrita nova.
      verify: atividade importada compatível com planejado `PENDENTE` → `VINCULADO_AUTOMATICO`,
      planejado `REALIZADO`; reprocessar a mesma atividade (mesmo `externalId`) não cria segundo
      realizado nem segundo vínculo
- [x] 1.13 Teste: registro manual na data e tipo de um planejado em `PARCIAL` não casa com ele (DoR (a),
      D7, N9, R11).
      verify: realizado manual gravado com `treino_planejado_id` nulo; planejado segue `PARCIAL` com a
      mesma `fracao_execucao`; com o mesmo planejado em `PENDENTE` o match continua vinculando
- [x] 1.14 Teste unitário de `CoachAttentionSignalEvaluator.avaliarAderencia` com `PARCIAL` na janela
      (DoR (b), D8, A7b; `MEDIA` não chega à fila, D19).
      verify: só `PARCIAL` em 14 dias → nenhum sinal; 1 `PERDIDO` + 2 `PARCIAL` → `MEDIA` e razão com
      os dois separados; 3 `PERDIDO` + `PARCIAL` → `ALTA`
- [x] 1.15 Teste: `PARCIAL` com `fracao_execucao` nula vale 0,5 (DoR (c), D9, N10).
      verify: único planejado do dia → aderência diária 50%; `AdherenceCalculator` (quatro semanas,
      semanal, janela fechada) soma 0,5; a coluna continua nula depois da leitura
- [x] 1.16 Teste: declarar parcial não cria `TreinoRealizado` (DoR (e), D11, A3).
      verify: contagem de `tb_treino_realizado` do atleta inalterada após a declaração; planejado com
      `PARCIAL`, fração e `treino_realizado` nulo; o `PARCIAL` sem vinculado não cai em `faltas` nem
      `pendentes` na janela fechada
- [x] 1.17 Teste: soma da fração com percentual arredondado e inteiro (DoR (f), D12, A7c).
      verify: 4 planejados (1 cumprido, 1 `PARCIAL` 0,5, 2 `PERDIDO`) → `percentual` = 38 em
      `Aderencia4SemanasDto` e `AderenciasSemanalDto`; JSON serializado com `percentual` inteiro
- [x] 1.18 Teste de contrato: contagens de feitos decimais (DoR 0.2c, D13, A7d).
      verify: no cenário da 1.17, JSON de `AtletaProgressController` (aderência semanal) com
      `totalRealizado` = 1.5 e do perfil do coach com `realizado` = 1.5 (valor numérico; serializado
      `1.500`); semana sem parcial com 2 cumpridos → 2 (`2.000`); fração 1/3 (0,333) somada a 1 cumprido
      → `1.333`, sem arredondar e sem ruído de ponto flutuante;
      `DiaAdesaoDto.treinosRealizados` serializado como decimal; o mesmo conjunto de campos de antes
- [x] 1.19 Teste: dia com `PARCIAL` 0,5 e avulso manual no mesmo dia vale 0,5 na aderência diária
      (DoR 0.2c, D15, A7e).
      verify: único planejado do dia em `PARCIAL` 0,5 + registro manual avulso na mesma data e tipo →
      `treinosRealizados` 0.5 e `percentual` 50.0 no dia; a fila não conta o treino em "Treinos
      perdidos (14d)" e não gera `ADERENCIA` (divergência = 0, D19); dia sem `PARCIAL` com 1 planejado
      e 2 realizados continua como hoje
- [x] 1.20 Teste: `AderenciaJanela` com fração sem arredondamento (DoR 0.2c, D14).
      verify: janela fechada com 2 cumpridos, 1 `PARCIAL` 0,5 e 1 falta → `cumpridos` 2.5 e
      `aderencia` = 2,5 ÷ 3,5 (0,714…, sem arredondar); `ProgressaoHistoricoResumo.treinosCumpridos`
      2.5; asserções existentes de `ProgressaoTreinoServiceImplTest` ajustadas só no tipo (3 → 3.0)
- [x] 1.21 Teste: conciliação automática não escolhe `PARCIAL` (D16, N11).
      verify: `CandidateSelector.buscarCandidatos` com um `PARCIAL` compatível na janela não o devolve;
      pelos três caminhos (`IntervalsIcuActivityPersister`, `FitWorkoutReconciler`,
      `DailyActivitySyncSchedulerImpl`), atividade no dia de um `PARCIAL` 0,5 único → realizado
      `NAO_PLANEJADO` sem vínculo, planejado `PARCIAL` com `fracao_execucao` 0.500, aderência do dia 50%;
      com um `PENDENTE` compatível ao lado, o `PENDENTE` continua candidato
      2026-12-22: seletor (`CandidateSelectorTest`), seletor + executor reais (`ReconciliacaoParcialTest`), scheduler (`DailyActivitySyncSchedulerImplCharacterizationTest`) e FIT ponta a ponta (`GarminActivityIngestionIT`). O caminho intervals.icu não tem teste próprio: chama o mesmo `buscarCandidatos` → `executar`. A aderência do dia 50% não é reafirmada aqui (a data do FIT fica fora da janela da aderência diária); é o caso da 1.19.
- [x] 1.22 Teste: treinador promove `PARCIAL` (D16, N12).
      verify: `ManualReconciliationServiceImpl.linkManually` sobre `PARCIAL` 0,5 → planejado
      `REALIZADO`, vínculo gravado, `fracao_execucao` nula, `reasonText` da auditoria com "0.500";
      `addTreino` (`marcar-realizado`) como treinador sobre `PARCIAL` → mesmo resultado; como atleta →
      422, nenhum realizado criado, planejado intacto
- [x] 1.23 Teste: `marcarTreinoPerdido` sobre `PARCIAL` por papel (D16, D17, N12b; DoR 2026-12-22).
      verify: atleta → 422, planejado `PARCIAL` com `fracao_execucao` 0.500; treinador → planejado
      `PERDIDO`, `fracao_execucao` nula, log estruturado capturado (`OutputCaptureExtension`) com
      `atletaId`, `treinoId` (id do planejado), fração anterior "0.500" e ator (id do treinador); na fila, "Treinos perdidos (14d)" = 1 depois da marcação do treinador; `PENDENTE`
      continua virando `PERDIDO` para os dois
      2026-12-22: "Treinos perdidos (14d)" = 1 não é observável na fila: 1 `PERDIDO` é `MEDIA`, que não chega à fila (D19). O IT usa 2 `PERDIDO` anteriores + o `PARCIAL`: antes, nenhum item `ADERENCIA`; depois da marcação do treinador, item com "Treinos perdidos (14d)" = 3.
- [x] 1.24 Teste de controller: contrato de `concluir` e `parcial` (D17, C1 a C5).
      verify: `@WebMvcTest` (ou IT) com JWT de atleta: cada linha da tabela de transições do D17
      responde o código e a mensagem dela; papel `TECNICO` → 403; sem token → 401; `etapasConcluidas`
      -1 → 400; `TreinoHojeDto` com `fracaoExecucao` e `treinoRealizadoId`; estado inalterado em todo
      422
- [x] 1.25 Teste: idempotência sob concorrência real (N2, R6, D18).
      verify: IT em PostgreSQL (`TestcontainersConfiguration`), duas threads chamam `concluir` no mesmo
      planejado → um único `TreinoRealizado` do atleta na data, um vínculo, as duas respostas 200 com o
      mesmo `treinoRealizadoId`; terceira chamada depois (retry) → 200 igual; `@Version` do planejado
      incrementado uma vez só (a segunda não regravou); um único `TreinoRegistradoEvent` tratado pelo
      `WorkoutAnalysisListener` (D18, m1)
      2026-12-22: `AtletaTreinoExecucaoIT.concorrencia`; o evento é contado por um ouvinte de teste `AFTER_COMMIT` (spy do `WorkoutAnalysisListener` não funciona no proxy `@Async`). Sem o `refresh` depois do `lockRow` o teste falha (mutação conferida).
- [x] 1.26 Teste: "Como foi?" com os cinco sinais (D17, C6, A9).
      verify: `FeedbackTreinoInputDto` com dor, fadiga, sono e recuperação grava as quatro colunas;
      valor 0 ou 11 → 400; sem RPE → 400 como hoje; segundo envio sem os quatro os limpa (substitui
      tudo)
      2026-12-23: `AtletaTreinoFeedbackServiceImplTest` (grava os quatro; segundo envio os limpa) e `AtletaTreinoControllerTest.PostFeedback.retorna400SinalForaDaFaixa` (0 e 11 nos quatro); sem RPE → 400 já coberto.
- [x] 1.27 Teste: aderência diária com mais de um planejado e um `PARCIAL` (D15, A7f).
      verify: dois planejados no dia (`PARCIAL` 0,5 + um com realizado vinculado) e um avulso →
      `treinosRealizados` 1.5, `percentual` 75.0; sem o avulso, o mesmo valor
- [x] 1.29 Teste: "Concluí" vincula o avulso do dia (R5, D22, N14).
      verify: planejado `PENDENTE` + avulso importado na mesma data, tipo compatível, `AMBIGUO` →
      `concluir` 200 com `treinoRealizadoId` = id do avulso; contagem de `tb_treino_realizado` do atleta
      inalterada; avulso com `treino_planejado_id`, `VINCULADO_MANUAL`, `reconciledBy` = subject do atleta,
      duração e distância originais; evento `TreinoReconciliacao` `VINCULAR_MANUALMENTE` com
      `ATLETA_CONCLUIU`; o mesmo com `NAO_PLANEJADO` do sistema e com `PENDENTE`; segunda chamada → 200
      com o mesmo id; "Como foi?" nesse id grava os cinco sinais
      2026-12-22: falta só o trecho "Como foi?" com os cinco sinais nesse id, que depende da 2.7 (fora da seção A); o id devolvido é o do avulso.
      2026-12-23: trecho fechado em `AtletaTreinoExecucaoIT.AvulsoDoDia.vinculaAvulso` (o "Como foi?" no id do avulso grava os cinco sinais).
- [x] 1.30 Teste: escolha determinística e elegibilidade do avulso (D22, N14b, N14c).
      verify: dois elegíveis com scores diferentes → vincula o de maior score; scores iguais → o de
      `criadoEm` mais antigo; mesmo `criadoEm` → menor `id`; o outro segue sem vínculo. Não elegíveis,
      cada um sozinho no dia → `concluir` cria realizado novo com duração e distância prescritas e o
      avulso não muda: tipo incompatível, `CANCELADO`, data de ontem, `NAO_PLANEJADO` com `reconciledBy`
      de treinador, de outro atleta
- [x] 1.31 Teste: parcial com avulso no dia não vincula (D22, N15).
      verify: planejado `PENDENTE` + avulso elegível → `parcial` com fração 0,5 → planejado `PARCIAL`
      0.500 sem vínculo; avulso sem `treino_planejado_id` e com o mesmo `reconciliationStatus`;
      aderência diária do dia 0.5 / 50.0; `linkManually` do treinador depois promove (1.22)
- [x] 1.10 Teste: falha no meio da conclusão não deixa estado nem realizado (N5); prova concluída
      mantém os campos de prova (N7).
- [x] 1.11 Teste: pulo do dia recusado em `PARCIAL` (N8, R9); conclusão concorrente com o fechamento
      semanal não perde o estado.
      2026-12-22: concorrência determinística em `AtletaTreinoExecucaoIT`: o fechamento lê `PENDENTE`, a conclusão comita, o `marcarTreinosPerdidos` do fechamento falha por `@Version` (`OptimisticLockingFailureException`) e o planejado fica `REALIZADO` com um realizado. O fechamento sobre um `PARCIAL` de hoje não o toca.
- [x] 1.12 Teste: readiness com vários realizados no mesmo dia lê o RPE da regra determinística
      definida (R7).
      2026-12-23: regra confirmada pelo fundador. 2026-12-22: regra fixada pela engenharia (a spec não a definia): último dia com treino; nele, o realizado mais recente com RPE (`criadoEm`, depois `id`); dia sem RPE → fator ausente (A9b), sem herdar de dia anterior.

## 2. GREEN — backend

- [x] 2.1 Escrita de conclusão no serviço de treino do atleta com vínculo.
- [x] 2.2 Regra de visibilidade aplicada ao vínculo por conclusão e ao match manual.
- [x] 2.9 Migration `V126__add_fracao_execucao_to_treino_planejado.sql`: `fracao_execucao NUMERIC(4,3)
      NULL` em `tb_treino_planejado`, sem default e sem backfill; campo no `TreinoPlanejado` (DoR (d),
      D10).
      verify: Flyway aplica no `clean verify`; coluna nula e `numeric(4,3)` no schema; nenhum
      `UPDATE` na migration; V126 ainda livre em `develop` no momento do PR
- [x] 2.3 Escrita de `PARCIAL` + fração pela tela, declarada pelo atleta, só no planejado, sem criar
      `TreinoRealizado` (DoR (e)); usa a coluna da 2.9. A importação não grava `PARCIAL`.
      verify: 1.3 e 1.16 verdes
- [x] 2.4 Aderência diária e `AdherenceCalculator` leem o status `PARCIAL` e a fração do planejado
      (0,5 se nula), antes do teste de vínculo; percentual com a soma fracionária e
      `(int) Math.round(x * 100.0 / total)` (`AdherenceCalculator.java:75`, `:109`), percentual
      inteiro; na aderência diária, dia com `PARCIAL` vale a fração e os realizados do dia contam até o
      número de planejados não `PARCIAL` (D15); `AderenciaJanela` soma a fração em `cumpridos`
      (`double`) e na razão sem arredondar (D14); a razão da fila separa `PARCIAL` de `PERDIDO`, tira o
      parcial do "não cumprido" e o sinal e a severidade contam só `PERDIDO` (A7, DoR (b), (c), (f),
      0.2c).
      verify: 1.6, 1.14, 1.15, 1.17, 1.19 e 1.20 verdes
- [x] 2.10 Contagens de feitos decimais nos DTOs (DoR 0.2c, D13): `Aderencia4SemanasDto.realizado`,
      `AderenciasSemanalDto.totalRealizado` e `DiaAdesaoDto.treinosRealizados` passam a `BigDecimal`,
      soma sobre a fração cheia, escala 3 (`setScale(3)`), sem arredondar na API (D13, P2 da rodada 2);
      `@Schema` com exemplo `1.5`; visão da assessoria grava
      `BigDecimal.ZERO`; `SemanaAdesaoDto` não muda.
      `SemanaAdesaoDto.treinosRealizados` (exibido em `TaxaAdesaoWidget.tsx:84`) continua inteiro: teste de
      `calcularSemana` com um `PARCIAL` mostra contagem inteira (minor da re-revisão do DoR).
      verify: 1.18 verde; `CoachDashboardServiceImpl` e `CoachAthleteProfileServiceImpl` compilam sem
      mudança de regra; `clean verify` verde
- [x] 2.5 `CandidateSelector.buscarCandidatos` descarta planejado em `PARCIAL`, depois do filtro de
      ocupação; o comentário "Critério é o vínculo" passa a dizer por que o `PARCIAL` é a exceção
      (D16). O vínculo automático já existe e não muda; visibilidade é do GAP-159.
      verify: 1.7, 1.9 e 1.21 verdes
- [x] 2.7 `FeedbackTreinoInputDto` e `AtletaTreinoFeedbackServiceImpl` aceitam dor, fadiga, sono e
      recuperação além do RPE (A9; contrato no D17).
      verify: 1.8 e 1.26 verdes
- [x] 2.8 Re-match manual mantém `PARCIAL` fora de `statusesElegiveis` (`TreinoServiceImpl.java:632-633`),
      com a regra declarada em comentário curto (DoR (a), N9, R11).
      verify: 1.13 verde
- [x] 2.6 Pulo do dia recusa `PARCIAL` (N8).
      verify: 1.11 verde
- [x] 2.11 Escritores manuais diante do `PARCIAL` (D16): `linkManually` e `addTreino` (treinador)
      promovem com `fracao_execucao = null` e a fração anterior no `reasonText`; `marcarTreinoPerdido`
      (treinador, `atletaResolver.atuaComoTreinador()`) grava `PERDIDO`, `fracao_execucao = null` e loga
      (log estruturado, sem schema novo) `atletaId`, `treinoId`, a fração anterior e o ator; `addTreino` e `marcarTreinoPerdido` do atleta recusam `PARCIAL` com
      `DomainRuleViolationException`.
      verify: 1.22 e 1.23 verdes
      2026-12-22: `addTreino` do treinador audita a promoção por `ManualReconciliationService.registrarPromocaoDoParcial` (realizado `VINCULADO_MANUAL`, `MANUAL_LINK`, fração anterior no `reasonText`); o ator do log e da auditoria é o `sub` do JWT (`AuthenticatedPrincipalResolver`), o mesmo `actorId` do `linkManually`. Mensagem do 422: "Execução parcial já declarada".
- [x] 2.15 `concluir` vincula o avulso elegível do dia (D22): consulta nova em
      `TreinoRealizadoRepository` (atleta, tenant, `dataTreino`, `treinoPlanejado` nulo, não
      `CANCELADO`); tipo por `ActivityTypeCompatibilityMatrix` e exclusão do `NAO_PLANEJADO` triado por
      humano em Java; ordem por `MatchingScoreCalculator` desc, `criadoEm`, `id`; vínculo pelo bloco do
      `linkManually` (status `VINCULADO_MANUAL`, auditoria `ATLETA_CONCLUIU`, `reprocessar`) dentro do
      `@Transactional` e do lock da 2.13; `parcial` não consulta avulsos.
      verify: 1.5, 1.29, 1.30 e 1.31 verdes; 1.25 continua verde
      2026-12-22: o bloco do `linkManually` foi dividido: lado do planejado em `TreinoService.vincularPlanejado` (o mesmo do registro manual), lado do realizado em `ManualReconciliationService.registrarVinculoPorConclusao`; o `setStatusSincronizacao(SINCRONIZADO)` do planejado, que o D22 não lista, não é aplicado.
- [x] 2.12 Endpoints `POST /api/v1/atletas/me/treinos/hoje/concluir` e `.../hoje/parcial` em
      `AtletaTreinoController`, no padrão de `pularTreinoHoje` (`@PreAuthorize("hasAnyRole('ATLETA','ADMIN')")`,
      `@ApiResponses` 200/400/401/403/404/409/422); `ExecucaoParcialInputDto`; `TreinoHojeDto` com
      `fracaoExecucao` e `treinoRealizadoId`; serviço em `AtletaTreinoHojeServiceImpl` com um
      `@Transactional` só, reaproveitando o bloco de vínculo de `TreinoServiceImpl.java:663-672`
      extraído (D17, D18).
      verify: 1.1, 1.2, 1.3, 1.16, 1.24 verdes
- [x] 2.13 `TreinoPlanejadoRepository.lockRow(id, tenantId)` nativo (`select id from tb_treino_planejado
      where id = :id and tenant_id = :tenantId for no key update`), no padrão de
      `AtletaRepository.lockRow`; `concluir` e `parcial`, nessa ordem: `planejadoDeHoje` → `lockRow` →
      `entityManager.refresh(tp)` → reavaliar o estado (D18; M-A da rodada 2: nada de `@Lock` em
      `@Query` nem `refresh(tp, PESSIMISTIC_WRITE)`, que devolvem o estado anterior à trava).
      verify: 1.25 verde; `clean verify` verde
- [x] 2.14 Fila: `contarNaoCumpridos` conta só `PERDIDO`, contagem separada de `PARCIAL`,
      `avaliarAderencia(long perdidos, long parciais)` com razão, evidências e `sourceRules` do D19.
      verify: 1.6, 1.14 e 1.19 verdes; testes existentes de `CoachAttentionSignalEvaluator` ajustados
      só na assinatura

## 3. GREEN — front

- [x] 3.1 "Concluí o treino" chama `POST /api/v1/atletas/me/treinos/hoje/concluir` em vez de navegar
      ao log manual (A1); 422 mostra a mensagem do backend; o botão some em `PARCIAL` e `PERDIDO`.
- [x] 3.2 Estado parcial visível na tela do treino (A3).
- [x] 3.3 Teste existente que assere a navegação para o registro manual é atualizado (A4 preservado
      para treino avulso).
- [x] 3.4 Passo de relato na conclusão direta, na mesma tela, opcional (A9), com teste de componente
      que assere que o passo aparece depois do toque e que pular não bloqueia a conclusão.
- [x] 3.6 Declaração de parcial na tela (etapas concluídas, ou duração feita sem etapas), sem custar
      mais passos que declarar completo (A3), via `POST .../me/treinos/hoje/parcial` com
      `etapasConcluidas` (contagem) ou `duracaoFeitaMin` (D17).
- [x] 3.5 Teste de componente: treino já pulado não oferece "Concluí o treino" (N3).
- [x] 3.7 Formatador de contagem PT-BR em `src/utils/` (DoR 0.2c, D13):
      `toLocaleString('pt-BR', { maximumFractionDigits: 1 })`.
      verify: teste unitário: 1.5 → "1,5"; 2 → "2"; 2.0 vindo do JSON → "2"; 0.5 → "0,5"; 1.3 → "1,3"; 1.333 → "1,3"; 1.500 do JSON → "1,5";
      0.04 → "0"; 0.1 + 0.2 → "0,3"
- [x] 3.8 App do atleta: tipos e exibição das contagens decimais (D13, A7d). Comentário em
      `types/AthleteProgress.ts:34` e `types/Metricas.ts:73` dizendo que a contagem pode ser
      fracionária; `AdherenceBlock.tsx:17` ("x de y") e `:30` ("x/y") usam o formatador da 3.7;
      `buildProgressReadings.ts:131` soma sem arredondar e a soma exibida passa pelo formatador.
      verify: teste de componente de `AdherenceBlock` com semanas 1,5 e 1 de 2 → "2,5 de 4" e "1,5/2";
      a barra de `AdherenceBlock.tsx:23` (`realizado/planejado*100`) aceita percentual decimal (teste com
      1,5 de 2 → 75);
      sem parcial → "2 de 4"; teste de `buildAdherenceReading` com `totalRealizado` 1.5; quatro semanas
      com `totalRealizado` 0.25 e 4 planejados cada → `realizado` 1 e `percentual` 6 (não 1,2 e 8);
      semanas 0.1 e 0.2 → exibe "0,3";
      `npm run lint && npm run build && npm run test:run` verde
- [x] 3.9 App do treinador: tipos e exibição das contagens decimais (D13; C1 decidido em 2026-12-22:
      só formatação, sem UI nova de fração). `types/AtletaPerfilCoach.ts:21` e `:31`, `types/CoachInbox.ts:49` e
      `:62` (comentário de contagem fracionária); `diagnosisChartsAdapters.ts:245` (tooltip "Adesão x%
      (a de b)") e `:285` (tile "a de b treinos planejados") usam o formatador da 3.7.
      verify: teste de `describeWeek` e `buildAdherenceTile` com `completed` 1.5 → "1,5 de 4"; com 2 →
      "2 de 4"; `buildWeeklyDiagnosis` mantém `houveTreino` verdadeiro com `totalRealizado` 0.5
- [x] 3.10 Teste de regressão do contrato no front (D13).
      verify: fixtures de MSW/mocks de `aderenciaSemanal`, `aderencia4Semanas` e aderência diária com
      valores decimais (`1.5`) passam em `aderenciaAdapter.test.ts`, nos testes de
      `diagnosisChartsAdapters` e de `AthleteProgressPage`; nenhum `Math.round`/`toFixed` novo sobre as
      contagens fora do formatador

## 4. Verificação

- [x] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
      2026-12-23: backend feito — `./mvnw clean verify` verde no commit 61fb00c (Surefire 15954, 0 falhas, 490 skipped; Failsafe 461, 0 falhas). Falta o front; a task fica aberta até ele rodar.
      2026-12-23: front feito — `npm run lint` (sem problemas), `npm run build` (ok) e `npm run test:run` (336 arquivos, 3465 testes, 0 falhas) verdes no commit 014cef1 do front; E2E `training-loop.spec.ts` e `progress.spec.ts` verdes localmente (10 testes, mocks de rede).
- [x] 4.2 Nenhum backfill; contagem de realizados sem vínculo inalterada pelo PR.
      2026-12-23: diff `origin/develop...HEAD` do backend: única migration é a V126 (coluna aditiva, sem default nem backfill). Nenhum escritor novo de vínculo em realizado existente além do D22 (`concluir` vincula o avulso do dia); o `linkManually` do treinador já existia e só passou a aceitar `PARCIAL` (1.22).
- [x] 4.6 Ordem de deploy: backend e front no mesmo release (o front antigo exibe "1.333" com ponto,
      `proposal.md:203-205`); registrar a ordem no corpo dos PRs. verify: PRs com a nota; release com os dois.
      2026-12-23: nota no corpo dos PRs backend #297 e front #260 (mesmo release).

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

PRs mergeados em `develop` em 2026-12-23: backend #297 (`a58f08a`), front #260 (`21a39dc`), no mesmo
release. Deploy em testes não observado; ainda não promovida a `main`. 5.1 tem D0 = deploy em `main`
e prazo D0 + 30 dias, data absoluta a gravar no dia da promoção.

Leitura do GAP-148 (A10, handoff HND-parcial-execucao-20261220 A4). O gap não fecha no merge.

- [ ] 5.1 Leitura em produção, por semana, a partir do deploy em `main` (D0): taxa de realizados com
      `treino_planejado_id` em dia com planejado (baseline recortado 8/12, 90 dias até 2026-12-20) e
      taxa semanal de `PARCIAL` entre os
      planejados da semana; mais a divergência entre aderência e fila em dia com parcial (alvo 0).
      Consultas de leitura, por tenant:
      - vínculo: em `tb_treino_realizado` com `data_treino >= D0` **e** com treino planejado visível
        do mesmo atleta na mesma data, `count(treino_planejado_id)` ÷ `count(*)`; fora do denominador
        o histórico (sem backfill) e as atividades em dia sem plano (nada a vincular);
      - parcial: em `tb_treino_planejado` com `data_treino` na semana, linhas com
        `status_treino = 'PARCIAL'` ÷ total da semana;
      - divergência (definição no design D19): para cada planejado `PARCIAL` da semana, (i) a
        aderência diária do dia (`GET` de `MetricasController.java:65`) traz o treino pela fração (ou
        0,5), nem 0 nem 1; e (ii) na fila do treinador (`GET /attention-queue`), a evidência
        "Treinos perdidos (14d)" do atleta é igual à contagem SQL de `status_treino = 'PERDIDO'` na
        mesma janela, e não há sinal `ADERENCIA` quando essa contagem é 0. Diverge o caso que falha em
        (i) ou (ii); listar;
      - invariante: `select count(*) from tb_treino_planejado where fracao_execucao is not null and
        status_treino <> 'PARCIAL'` = 0 (promoção pelo treinador zera a fração, D16).
  - responsável: fundador · limiar de fechamento (Q6, decidido em 2026-12-21): vínculo ≥ 80% em 30
    dias após o deploy, só realizados em dia com treino planejado visível (baseline 8/12 = 67%);
    divergência aderência × fila em dia com parcial = 0; taxa semanal de `PARCIAL` > 0 · evidência:
    as três leituras por semana, com a data
