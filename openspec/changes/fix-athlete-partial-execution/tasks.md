# Tasks: fix-athlete-partial-execution

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (decisões técnicas (a)-(f) e 0.2c
registradas em 2026-12-22; conflito C1 e decomposição decididos em 2026-12-22). O gap não fecha no merge.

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
      `DiaAdesaoDto.treinosRealizados` (`BigDecimal` escala 1); percentual segue inteiro; emenda (f).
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

## 1. RED — backend

- [ ] 1.1 Teste: concluir treino planejado grava `REALIZADO` e vínculo ao realizado (A1, A6).
- [ ] 1.2 Teste: plano fora de `VISIVEL_AO_ATLETA` não recebe vínculo; treino com `revisaoPendente` em
      plano visível também não; reaberto sem revisão pendente recebe (A5, A5b, N1).
- [ ] 1.3 Teste: parcial declarado na tela grava `PARCIAL` + fração: por etapas, por duração sem etapas,
      e ausente com prescrito zero (A3, A3b, N10).
- [ ] 1.4 Teste: clique duplo não duplica, com duas transações reais e retry após resposta perdida (N2,
      R6).
- [ ] 1.5 Teste: atividade importada no mesmo dia não duplica, nas duas ordens (concluir → importar e
      importar → concluir) e com falha da conciliação Garmin (N4, R5).
- [ ] 1.6 Teste: um treino `PARCIAL` de fração 0,5, único do dia, dá 50% na aderência diária, 0,5
      cumprido no `AdherenceCalculator` (quatro semanas, semanal, progressão) e aparece como parcial,
      fora do "não cumprido", na razão da fila (A7).
- [ ] 1.7 Teste: atividade importada em dia de treino planejado fica `REALIZADO`, nunca `PARCIAL` (A8).
- [ ] 1.8 Teste: o "Como foi?" aceita os cinco sinais (RPE, dor, fadiga, sono, recuperação) e o
      realizado de conclusão direta aceita o relato; o readiness lê o RPE (A9); sem RPE, o fator vem
      ausente, não zero (A9b).
- [ ] 1.9 Teste: importação casando com o planejado visível grava o vínculo e não duplica ao
      reprocessar (A8b).
- [ ] 1.13 Teste: registro manual na data e tipo de um planejado em `PARCIAL` não casa com ele (DoR (a),
      D7, N9, R11).
      verify: realizado manual gravado com `treino_planejado_id` nulo; planejado segue `PARCIAL` com a
      mesma `fracao_execucao`; com o mesmo planejado em `PENDENTE` o match continua vinculando
- [ ] 1.14 Teste: sinal `ADERENCIA` com `PARCIAL` na janela (DoR (b), D8, A7b).
      verify: só `PARCIAL` em 14 dias → nenhum sinal; 1 `PERDIDO` + 2 `PARCIAL` → `MEDIA` e razão com
      os dois separados; 3 `PERDIDO` + `PARCIAL` → `ALTA`
- [ ] 1.15 Teste: `PARCIAL` com `fracao_execucao` nula vale 0,5 (DoR (c), D9, N10).
      verify: único planejado do dia → aderência diária 50%; `AdherenceCalculator` (quatro semanas,
      semanal, janela fechada) soma 0,5; a coluna continua nula depois da leitura
- [ ] 1.16 Teste: declarar parcial não cria `TreinoRealizado` (DoR (e), D11, A3).
      verify: contagem de `tb_treino_realizado` do atleta inalterada após a declaração; planejado com
      `PARCIAL`, fração e `treino_realizado` nulo; o `PARCIAL` sem vinculado não cai em `faltas` nem
      `pendentes` na janela fechada
- [ ] 1.17 Teste: soma da fração com percentual arredondado e inteiro (DoR (f), D12, A7c).
      verify: 4 planejados (1 cumprido, 1 `PARCIAL` 0,5, 2 `PERDIDO`) → `percentual` = 38 em
      `Aderencia4SemanasDto` e `AderenciasSemanalDto`; JSON serializado com `percentual` inteiro
- [ ] 1.18 Teste de contrato: contagens de feitos decimais (DoR 0.2c, D13, A7d).
      verify: no cenário da 1.17, JSON de `AtletaProgressController` (aderência semanal) com
      `"totalRealizado":1.5` e do perfil do coach com `"realizado":1.5`; semana sem parcial com 2
      cumpridos → `2.0`; fração 1/3 (0,333) somada a 1 cumprido → `1.3`, sem ruído de ponto flutuante;
      `DiaAdesaoDto.treinosRealizados` serializado como decimal; o mesmo conjunto de campos de antes
- [ ] 1.19 Teste: dia com `PARCIAL` 0,5 e avulso manual no mesmo dia vale 0,5 na aderência diária
      (DoR 0.2c, D15, A7e).
      verify: único planejado do dia em `PARCIAL` 0,5 + registro manual avulso na mesma data e tipo →
      `treinosRealizados` 0.5 e `percentual` 50.0 no dia; a fila lista o treino como parcial, fora do
      "não cumprido" (divergência aderência × fila = 0); dia sem `PARCIAL` com 1 planejado e 2
      realizados continua como hoje
- [ ] 1.20 Teste: `AderenciaJanela` com fração sem arredondamento (DoR 0.2c, D14).
      verify: janela fechada com 2 cumpridos, 1 `PARCIAL` 0,5 e 1 falta → `cumpridos` 2.5 e
      `aderencia` = 2,5 ÷ 3,5 (0,714…, sem arredondar); `ProgressaoHistoricoResumo.treinosCumpridos`
      2.5; asserções existentes de `ProgressaoTreinoServiceImplTest` ajustadas só no tipo (3 → 3.0)
- [ ] 1.10 Teste: falha no meio da conclusão não deixa estado nem realizado (N5); prova concluída
      mantém os campos de prova (N7).
- [ ] 1.11 Teste: pulo do dia recusado em `PARCIAL` (N8, R9); conclusão concorrente com o fechamento
      semanal não perde o estado.
- [ ] 1.12 Teste: readiness com vários realizados no mesmo dia lê o RPE da regra determinística
      definida (R7).

## 2. GREEN — backend

- [ ] 2.1 Escrita de conclusão no serviço de treino do atleta com vínculo.
- [ ] 2.2 Regra de visibilidade aplicada ao vínculo por conclusão e ao match manual.
- [ ] 2.9 Migration `V126__add_fracao_execucao_to_treino_planejado.sql`: `fracao_execucao NUMERIC(4,3)
      NULL` em `tb_treino_planejado`, sem default e sem backfill; campo no `TreinoPlanejado` (DoR (d),
      D10).
      verify: Flyway aplica no `clean verify`; coluna nula e `numeric(4,3)` no schema; nenhum
      `UPDATE` na migration; V126 ainda livre em `develop` no momento do PR
- [ ] 2.3 Escrita de `PARCIAL` + fração pela tela, declarada pelo atleta, só no planejado, sem criar
      `TreinoRealizado` (DoR (e)); usa a coluna da 2.9. A importação não grava `PARCIAL`.
      verify: 1.3 e 1.16 verdes
- [ ] 2.4 Aderência diária e `AdherenceCalculator` leem o status `PARCIAL` e a fração do planejado
      (0,5 se nula), antes do teste de vínculo; percentual com a soma fracionária e
      `(int) Math.round(x * 100.0 / total)` (`AdherenceCalculator.java:75`, `:109`), percentual
      inteiro; na aderência diária, dia com `PARCIAL` vale a fração e os realizados do dia contam até o
      número de planejados não `PARCIAL` (D15); `AderenciaJanela` soma a fração em `cumpridos`
      (`double`) e na razão sem arredondar (D14); a razão da fila separa `PARCIAL` de `PERDIDO`, tira o
      parcial do "não cumprido" e o sinal e a severidade contam só `PERDIDO` (A7, DoR (b), (c), (f),
      0.2c).
      verify: 1.6, 1.14, 1.15, 1.17, 1.19 e 1.20 verdes
- [ ] 2.10 Contagens de feitos decimais nos DTOs (DoR 0.2c, D13): `Aderencia4SemanasDto.realizado`,
      `AderenciasSemanalDto.totalRealizado` e `DiaAdesaoDto.treinosRealizados` passam a `BigDecimal`,
      soma sobre a fração cheia e `setScale(1, RoundingMode.HALF_UP)` na saída, como
      `SeasonPlanServiceImpl.java:393-397`; `@Schema` com exemplo `1.5`; visão da assessoria grava
      `BigDecimal.ZERO`; `SemanaAdesaoDto` não muda.
      verify: 1.18 verde; `CoachDashboardServiceImpl` e `CoachAthleteProfileServiceImpl` compilam sem
      mudança de regra; `clean verify` verde
- [ ] 2.5 Importação grava o vínculo ao planejado visível da data (A8b).
- [ ] 2.7 `FeedbackTreinoInputDto` e `AtletaTreinoFeedbackServiceImpl` aceitam dor, fadiga, sono e
      recuperação além do RPE (A9).
- [ ] 2.8 Re-match manual mantém `PARCIAL` fora de `statusesElegiveis` (`TreinoServiceImpl.java:632-633`),
      com a regra declarada em comentário curto (DoR (a), N9, R11).
      verify: 1.13 verde
- [ ] 2.6 Pulo do dia recusa `PARCIAL` (N8).

## 3. GREEN — front

- [ ] 3.1 "Concluí o treino" chama a conclusão em vez de navegar ao log manual (A1).
- [ ] 3.2 Estado parcial visível na tela do treino (A3).
- [ ] 3.3 Teste existente que assere a navegação para o registro manual é atualizado (A4 preservado
      para treino avulso).
- [ ] 3.4 Passo de relato na conclusão direta, na mesma tela, opcional (A9), com teste de componente
      que assere que o passo aparece depois do toque e que pular não bloqueia a conclusão.
- [ ] 3.6 Declaração de parcial na tela (etapas concluídas, ou duração feita sem etapas), sem custar
      mais passos que declarar completo (A3).
- [ ] 3.5 Teste de componente: treino já pulado não oferece "Concluí o treino" (N3).
- [ ] 3.7 Formatador de contagem PT-BR em `src/utils/` (DoR 0.2c, D13):
      `toLocaleString('pt-BR', { maximumFractionDigits: 1 })`.
      verify: teste unitário: 1.5 → "1,5"; 2 → "2"; 2.0 vindo do JSON → "2"; 0.5 → "0,5"; 1.3 → "1,3"
- [ ] 3.8 App do atleta: tipos e exibição das contagens decimais (D13, A7d). Comentário em
      `types/AthleteProgress.ts:34` e `types/Metricas.ts:73` dizendo que a contagem pode ser
      fracionária; `AdherenceBlock.tsx:17` ("x de y") e `:30` ("x/y") usam o formatador da 3.7;
      `buildProgressReadings.ts:131` soma sem arredondar.
      verify: teste de componente de `AdherenceBlock` com semanas 1,5 e 1 de 2 → "2,5 de 4" e "1,5/2";
      sem parcial → "2 de 4"; teste de `buildAdherenceReading` com `totalRealizado` 1.5;
      `npm run lint && npm run build && npm run test:run` verde
- [ ] 3.9 App do treinador: tipos e exibição das contagens decimais (D13; C1 decidido em 2026-12-22:
      só formatação, sem UI nova de fração). `types/AtletaPerfilCoach.ts:21` e `:31`, `types/CoachInbox.ts:49` e
      `:62` (comentário de contagem fracionária); `diagnosisChartsAdapters.ts:245` (tooltip "Adesão x%
      (a de b)") e `:285` (tile "a de b treinos planejados") usam o formatador da 3.7.
      verify: teste de `describeWeek` e `buildAdherenceTile` com `completed` 1.5 → "1,5 de 4"; com 2 →
      "2 de 4"; `buildWeeklyDiagnosis` mantém `houveTreino` verdadeiro com `totalRealizado` 0.5
- [ ] 3.10 Teste de regressão do contrato no front (D13).
      verify: fixtures de MSW/mocks de `aderenciaSemanal`, `aderencia4Semanas` e aderência diária com
      valores decimais (`1.5`) passam em `aderenciaAdapter.test.ts`, nos testes de
      `diagnosisChartsAdapters` e de `AthleteProgressPage`; nenhum `Math.round`/`toFixed` novo sobre as
      contagens fora do formatador

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
- [ ] 4.2 Nenhum backfill; contagem de realizados sem vínculo inalterada pelo PR.

## Validação pós-deploy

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
      - divergência: para cada planejado `PARCIAL`, comparar o valor da aderência diária do dia com a
        classificação da fila do atleta; listar os casos que divergem.
  - responsável: fundador · limiar de fechamento (Q6, decidido em 2026-12-21): vínculo ≥ 80% em 30
    dias após o deploy, só realizados em dia com treino planejado visível (baseline 8/12 = 67%);
    divergência aderência × fila em dia com parcial = 0; taxa semanal de `PARCIAL` > 0 · evidência:
    as três leituras por semana, com a data
