# Tasks: fix-weekly-close-jump-reason

`IMPLEMENTATION_AUTHORIZATION = GRANTED` pelo `/menthoros-workflow:implement init` de 2026-12-22 (fundador:
"pode seguir com o init do pulo"). DoR READY: spec-reviewer e Codex sobre `51121f63`; Minors com
destino na 0.15. Branches `fix/fix-weekly-close-jump-reason` no backend (base `621e6fd`) e no front
(base `85eb2ab`), worktrees `.worktrees/backend-fix-weekly-close-jump-reason` e
`.worktrees/front-fix-weekly-close-jump-reason`. Merge só depois de `fix-athlete-partial-execution`
(gate 4.3). O gap não fecha no merge.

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
      2.10, 3.4), R14 (3.3, 3.5), R15 (1.8, 2.4, 3.6, 3.7), R11 (2.8, conforme Q12; sem efeito com a Q12
      em (a), 2026-12-22). Produto: Q11 (R9),
      Q12 (R10), Q13 (R13). A disputa R7 continua sem resultado definido.
- [x] 0.6 Decisão do fundador — Q11: como o `DOR` declarado chega ao treinador quando a severidade
      fica abaixo do corte da fila (R9). Muda o A8 e o teste 1.7. Sem ela o DoR não passa.
      — 2026-12-22: **(a)**, pulo declarado com `DOR` gera sinal próprio ALTA (motivo novo em
      `MotivoAtencao`), sem mexer no limiar da aderência; a Q9 segue valendo para o sinal de
      aderência. Levada ao A8, spec, design D4, R9 e tasks 1.7, 1.13, 2.3, 2.11, 3.8, 3.9.
- [x] 0.7 Decisão do fundador — Q12: plano `CONCLUIDO` antes do fim do `semanaFim` aceita declaração
      (R10). Muda N1/N5 e os testes 1.2 e 1.6, e decide se a 2.8 trava o plano (R11). Sem ela o DoR não
      passa. — 2026-12-22: **(a)**, aceita até o fim do `semanaFim`; a data manda, o plano não muda de
      status. Sem lock no plano: 2.8 fica só com a R7, R11 sem efeito (proposal, R11).
- [x] 0.8 Decisão do fundador — Q13: plano reaberto (visível ao atleta) aceita declaração nos treinos
      não congelados (R13). Muda N4 e o teste 1.6. Sem ela o DoR não passa. — 2026-12-22: **(a)**,
      segue o predicado de visibilidade: aceita treino com `revisaoPendente = false`, recusa o
      congelado. Levada a N4, spec, design D1 e tasks 1.6, 2.1.
- [x] 0.9 Registrar as decisões de engenharia sem objeção do fundador e a ordem de merge com
      `fix-athlete-partial-execution`. — 2026-12-22: E1 (contagem de pulos só em
      `AderenciasSemanalDto` e no bloco de aderência do atleta) e E2 ("até o domingo" inclusivo no
      "hoje" do atleta) no `proposal.md`; colisão em `AderenciasSemanalDto` (lá a contagem vira
      decimal) registrada em Dependências, com `fix-athlete-partial-execution` mergeando primeiro.
- [x] 0.10 Resultado da disputa declaração × fechamento no mesmo treino `PENDENTE` (R7) definido na
      spec. Único item ainda aberto do DoR em 2026-12-22. — 2026-12-22: decisão de engenharia sem
      objeção do fundador, **a declaração prevalece dentro da janela**. O encerramento grava pela
      entidade (`saveAll`, UPDATE versionado), não em lote, então o `@Version` do treino arbitra de
      fato. Declaração perdendo: uma retentativa em transação nova, depois 409. Fechamento perdendo:
      falha do plano, reprocessado depois com a declaração preservada (N7). Levada a R7, design,
      spec (dois cenários R7) e tasks 1.11, 2.8.
- [x] 0.11 DoR 2026-12-22 rodada 1: spec-reviewer x2 NOT READY sobre ef18fe39 (M1 status); Codex não
      rodou (limite de uso), passada pendente; correções aplicadas. — M1: decisão do fundador
      (D-STATUS), `PENDENTE` declarado vira `PERDIDO` na hora, só o treino é gravado, sem recalcular
      o plano (Q12 mantida); `PERDIDO` só ganha `pulado_em`/motivo (Q10). Alinhados A1, A2, A3, A6,
      A7, A8, A10, N7, R7 e os dois cenários R7, design D1/D2, tasks 1.1, 1.9, 1.11, 2.1, 2.5, 2.8,
      3.1; definição única "declarado = `pulado_em` não nulo". Minors: guarda de `PARCIAL` no
      `pularHoje` (E3; 1.14, 2.12), `limparPulo` nos três vínculos (1.15), contrato do endpoint (E5,
      design D1; 1.16), E2E agenda → declaração → fila (3.10), gate de rebase (4.3), A10 documental.
      Pendente: passada do Codex.
- [x] 0.12 DoR 2026-12-22: re-revisão spec-reviewer READY sobre 0d04c798; Codex NOT READY sobre
      0d04c798 (4 Major, 2 Minor) — correções aplicadas. Cada achado conferido no código (backend
      `621e6fd`, front `85eb2ab`), os 6 confirmados, C1 a C6 em Riscos do `proposal.md`. Engenharia:
      C1 (quarto escritor de `REALIZADO`, 1.15/2.13), C3 (E7, 3.11), C4 (E6, 1.17/2.14/3.12), C6 (R7
      restrito a `hoje >= semanaFim`, 1.11). Minors do spec-reviewer: cenário 422 de data futura,
      prova do R7 (2) na 1.11 (c) em PostgreSQL, endpoint novo sobre `PENDENTE` de hoje idêntico ao
      `pularHoje` (spec, design D1, 1.16). Produto: C2 → Q14 (0.13), C5 → Q15 (0.14).
- [x] 0.13 Decisão do fundador — Q14: como a semana corrente segue alcançável com a próxima já
      aprovada (C2). Opções no `proposal.md`; recomendação (a). Sem ela o DoR não passa.
      verify: Q14 registrada no `proposal.md`, cenário A6 "semana corrente" da spec sem "pendente" e
      tasks 1.18/3.13 reescritas conforme a opção
      2026-12-22: fundador decidiu (a). Backend prefere o plano visível que contém o "hoje" do servidor
      (E6) e cai no mais recente só sem ele; contrato e front sem mudança de código. Levada a
      `proposal.md` (Q14, A6, C2), spec (cenário A6), design D5 e tasks 1.18, 2.15 e 3.13.
- [x] 0.14 Decisão do fundador — Q15: ação primária do painel com plano `AGUARDANDO_REVISAO` e
      `PULO_DOR` (C5). Opções no `proposal.md`; recomendação (a). Sem ela o DoR não passa.
      verify: Q15 registrada no `proposal.md` e o caso na task 3.8 com a ação decidida
      2026-12-22: fundador decidiu (a). "Aprovar plano" segue primária com plano em revisão, como em
      `DOR_RECORRENTE`; `PULO_DOR` aparece no item. Levada a `proposal.md` (Q15, C5), spec (cenário
      A8), design D5 e task 3.8.
- [x] 0.15 DoR 2026-12-22 READY: spec-reviewer e Codex sobre 51121f63; Minors com destino (1: banner
      "semana encerrada" da Home com a Q14 → cenário A6 na spec e task 3.14; 2: `useShareWorkout.
      buscarPlanejado` sem planejado da semana seguinte → limite aceito em Fora de escopo do
      `proposal.md`, sem task; 3: `AtletaHojeResolver` no construtor do `PlanoServiceImpl` e mock nos
      testes → task 2.15; 4: promessa do R7 restrita ao reprocesso sem outro `PENDENTE` elegível e
      relógios distinguidos (encerramento em `America/Sao_Paulo`, janela no "hoje" do atleta) → spec
      cenário R7, `proposal.md` R7, design D1 e task 1.11 (b2, b3); encerramento inalterado). Linhas
      conferidas em backend `621e6fd` e front `85eb2ab`.

## 1. RED — backend

- [x] 1.1 Teste: declarar pulo para dia passado dentro da janela grava `pulado_em` e `motivo_pulo`,
      a partir de `PENDENTE` e de `PERDIDO` sem declaração em plano não fechado (A1, A5).
      verify: `PENDENTE` termina `PERDIDO` na hora; `PERDIDO` continua `PERDIDO`; nos dois casos
      `status` e `versao` do plano inalterados e nenhuma chamada a `marcarTreinosPerdidos`/
      `atualizarStatusDoPlano` (D-STATUS); dia corrente coberto pelo `pularHoje` no mesmo teste (A5)
      — 2026-12-24: `AtletaPuloRetroativoServiceImplTest` (PENDENTE→PERDIDO, PERDIDO recebe carimbo; o serviço não depende de `TreinoService`, então não chama `marcarTreinosPerdidos`/`atualizarStatusDoPlano`); dia corrente em `PuloRetroativoIT.hojeIgualAoPularHoje`.
- [x] 1.2 Teste: depois do `semanaFim` (hoje do atleta em `semanaFim` + 1) é recusado sem gravar,
      com o plano `CONCLUIDO` e com o plano ainda não encerrado; no próprio `semanaFim` é aceito (N1,
      N5, Q1). Plano `CONCLUIDO` antes do `semanaFim`, hoje do atleta ainda no `semanaFim`: aceito,
      grava a declaração e o plano continua `CONCLUIDO` (Q12 (a)).
      verify: os quatro casos de fronteira com `Clock` fixo; nenhuma linha alterada nos recusados;
      no caso Q12, `status` e `version` do plano inalterados
      — 2026-12-24: unitário com `Clock` fixo (semanaFim aceito com plano `CONCLUIDO`, semanaFim + 1 recusado com plano fechado e aberto, janela no fuso do atleta); 422 em `PuloRetroativoIT.foraDaJanela`.
- [x] 1.3 Teste: treino `REALIZADO` ou `PARCIAL` não aceita declaração; vínculo e realizado intactos
      (N2, A9). O caso `PARCIAL` exercita a guarda nova da declaração retroativa, não herdada de
      `pularHoje`, que aceita `PARCIAL` (R5).
      — 2026-12-24: `estadoRecusado` parametrizado (REALIZADO, CONCLUIDO, PARCIAL e LIVRE; LIVRE recusado por não ser PENDENTE nem PERDIDO).
- [x] 1.4 Teste: declaração duplicada deixa uma única declaração e nenhum estado novo; dentro da
      janela o motivo é sobrescrito e o primeiro `pulado_em` mantido, inclusive no pulo de hoje
      repetido; depois do fechamento é recusada (N3, Q10).
      — 2026-12-24: retroativo em `duplicadaMantemCarimbo`; hoje em `AtletaTreinoHojeServiceImplTest.segundoPuloMantemCarimbo`. A recusa depois do fechamento é a janela da 1.2.
- [x] 1.5 Teste: fechamento semanal distingue pulo declarado de não executado (A2, A4).
      — 2026-12-24: `PuloRetroativoIT.Fechamento` — antes e depois do `encerrarSemana`, a fila lê o declarado como pulo ("Pulos declarados (14d)") e o outro como falta ("Treinos perdidos" 0 → 1); depois do fechamento o outro é `PERDIDO` sem `pulado_em`. A resposta e a Home são cobertas por 1.12/1.16; a tela, pela seção 3.
- [x] 1.6 Teste: plano rejeitado ou em revisão inicial (`AGUARDANDO_REVISAO` sem `motivoReabertura`)
      não recebe declaração; plano reaberto aceita no treino não congelado e recusa no congelado (N4,
      Q13); plano encerrado não é reaberto pela declaração (N5, A9).
      verify: plano reaberto com dois treinos passados na janela, um com `revisaoPendente = true` e
      outro com `false`: o segundo grava `pulado_em`, o primeiro é recusado sem alterar linha
      — 2026-12-24: `PuloRetroativoIT.Visibilidade` (rejeitado e revisão inicial 404; reaberto aceita o não congelado e recusa o congelado; outro atleta 404). O plano encerrado não é reaberto: a declaração não lê nem grava o plano (1.2/Q12).
- [x] 1.7 Teste: sinal de aderência com 1 pulo declarado (motivo `DOR`) e 1 falta dá razões
      separadas, motivo visível e severidade igual à de 2 não cumpridos (A8, Q9 — vale para o sinal
      de aderência).
      — 2026-12-24: `CoachAttentionSignalEvaluatorTest.puloDeclaradoNoLimiarComRazaoPropria` (1 DOR + 1 falta = severidade de 2 não cumpridos, razões separadas, motivo na razão e na evidência) e `soDeclaradosContamNoLimiar`.
- [x] 1.13 Teste: pulo declarado com `DOR` gera sinal próprio ALTA e chega à fila (A8, Q11, R9).
      verify: atleta com 1 pulo `DOR` e 1 falta na janela de 14 dias e nenhum outro sinal aparece em
      `getAttentionQueue` com `severity` ALTA e `primaryReason` = motivo novo, `ADERENCIA` em
      `motivos`, e a evidência da data do pulo com `DOR` uma única vez; com motivo `CANSADO` (ou sem
      motivo) no lugar de `DOR`, nenhum sinal próprio e o atleta fora da fila; o
      `SugestaoCoachGeneratorJob` ignora o item sem logar "sem mapeamento"
      — 2026-12-24: `CoachAttentionSignalEvaluatorTest.AvaliarPuloComDor`, `CoachAttentionQueueServiceImplTest.puloComDorChegaAFila`/`puloSemDorFicaForaDaFila` (CANSADO e sem motivo) e `SugestaoCoachGeneratorJobTest.ignoraMotivoSemWarn` com `PULO_DOR`.
- [x] 1.8 Teste: aderência de semana com 1 pulo declarado e 1 falta tem o mesmo número que sem
      declaração e expõe contagem de pulos declarados = 1 em `AderenciasSemanalDto` (A3, Q3, Q6, R15).
      verify: `GET /api/v1/atletas/me/aderencia` devolve o campo novo com 1; `totalPlanejado` e
      `totalRealizado` iguais aos da mesma semana sem declaração
      — 2026-12-24: `AdherenceCalculatorTest.puloDeclaradoNaoMudaONumero` (mesmo `totalPlanejado`/`totalRealizado`/`percentual` com e sem a declaração; `declaredSkips` 0 → 1) e contrato em `AtletaProgressControllerTest.meAderenciaContagemDecimal`. Nome do campo: `declaredSkips` (a spec não nomeia; identificador novo em inglês pela ADR-0007).
- [x] 1.9 Teste: fechamento sobre treino declarado (já `PERDIDO` pela declaração) não o seleciona;
      status, `pulado_em` e `motivo_pulo` saem iguais e ele segue lido como declarado (N7 reescrito,
      D-STATUS).
      verify: plano com um `PERDIDO` declarado e um `PENDENTE` passado; depois de `encerrarSemana`,
      o declarado tem a mesma `versao` e o pendente virou `PERDIDO` sem `pulado_em`
      — 2026-12-24: `PuloRetroativoIT.Fechamento.fechamentoPreservaDeclarado` — o declarado sai com a mesma `versao`, carimbo e motivo; o pendente vira `PERDIDO` sem `pulado_em`.
- [x] 1.10 Teste: declaração sem motivo grava `pulado_em` com `motivo_pulo` nulo e é lida como pulo
      declarado na resposta e na fila (marcador `pulado_em`, R6).
      — 2026-12-24: escrita e resposta em `AtletaPuloRetroativoServiceImplTest` e
      `AtletaTreinoControllerTest.PostPularTreino` (200 sem corpo); fila em
      `CoachAttentionQueueServiceImplTest.declaradoSemMotivoLidoPeloCarimbo` ("sem motivo", pelo carimbo); Home em
      `AtletaProgressServiceImplTest.puladoEmSoNoDeclarado`.
- [x] 1.11 Teste de concorrência com duas transações: declaração retroativa e fechamento semanal no
      mesmo treino terminam no resultado definido no DoR, sem declaração perdida em silêncio (R7).
      verify: teste de integração (Testcontainers/PostgreSQL) com duas threads e um latch, cada uma
      na própria transação, sobre o mesmo treino `PENDENTE` na janela; as duas o levam a `PERDIDO`
      (D-STATUS). (a) fechamento commita primeiro: a declaração retorna sucesso, a segunda tentativa
      lê `PERDIDO` sem `pulado_em` e grava só `pulado_em` e motivo, o treino termina `PERDIDO` com a
      declaração, e o spy no serviço mostra 2 tentativas; (b) declaração commita primeiro: o
      `encerrarSemana` lança `ObjectOptimisticLockingFailureException` (409), o treino segue `PERDIDO`
      com `pulado_em` e o plano sem mudança; um segundo `encerrarSemana` com `hoje = semanaFim` não
      seleciona o treino (mesma `versao`) e fecha o plano, e com `hoje < semanaFim` não seleciona o
      treino e deixa o status do plano igual (C6), ambos sem outro `PENDENTE` elegível; (b2) com outro
      `PENDENTE` passado no plano e `hoje < semanaFim`, o reprocesso finaliza esse outro, mantém o
      declarado (mesma `versao`) e o plano pode terminar `CONCLUIDO` pelo recálculo
      (`TreinoServiceImpl.java:504` → `:258`); (b3) relógios distintos: `Clock` em que o "hoje" de
      `America/Sao_Paulo` já é `semanaFim` e o do atleta ainda não (ou o inverso), e o reprocesso segue
      o de São Paulo (`EncerramentoSemanaServiceImpl.java:47`, `:269`), sem mudança no encerramento;
      (c) conflito forçado nas duas tentativas da declaração (spy
      no save): 409 e, no banco, o treino como o fechamento o deixou (`PERDIDO`, `pulado_em` nulo)
      — 2026-12-24: `PuloRetroativoIT.Disputa` (a), (b), (b) com `hoje < semanaFim` (C6), (b2), (b3) e (c), em PostgreSQL com relógio de teste. A contagem de tentativas é pelo spy do repositório (`save` 2 vezes), não do serviço. **Divergência registrada:** a parcial, mergeada depois do DoR, pôs lock pessimista com refresh no `pularHoje` (D18). A declaração retroativa segue a spec (versão otimista + retentativa); os dois mecanismos convivem.
- [x] 1.12 Teste: `GET` da home do atleta expõe `puladoEm` em `proximoTreino` para `PERDIDO` declarado
      sem motivo e omite para `PERDIDO` sem declaração (R12, R6).
      verify: os dois casos no mesmo dia; campo aditivo, os demais campos de `ProximoTreino` inalterados
      — 2026-12-24: `AtletaProgressServiceImplTest.puladoEmSoNoDeclarado` (declarado sem motivo expõe; sem declaração omite; demais campos iguais).
- [x] 1.14 Teste: `pularHoje` recusa treino de hoje em `PARCIAL` com 422, sem alterar status,
      `pulado_em` nem motivo (E3, R5). Se `fix-athlete-partial-execution` já tiver mergeado, o teste
      de lá (1.11/N8) cobre e este só confere que a guarda é a mesma da retroativa.
      verify: mesmo resultado no `pularHoje` e no endpoint retroativo para `PARCIAL`
      — 2026-12-24: a guarda de `PARCIAL` do `pularHoje` veio da parcial (`AtletaTreinoHojeServiceImplTest.travaAntesDeAvaliar`); a retroativa recusa o mesmo estado com a mesma mensagem ("Execução parcial já declarada").
- [x] 1.15 Teste: depois de uma declaração retroativa, o vínculo de um realizado limpa
      `pulado_em` e `motivo_pulo` nos quatro pontos — `ManualReconciliationServiceImpl.java:91`,
      `ReconciliationDecisionExecutor.java:128`, `TreinoServiceImpl.java:665` e
      `TreinoServiceImpl.finalizarTreinoPlanejadoSeAplicavel` (`:177-181`, via `addTreino`,
      `marcar-realizado`; hoje sem `limparPulo`, C1) (A9, definição única).
      verify: um caso por ponto; o treino termina `REALIZADO` com os dois campos nulos e sai da
      contagem de declarados; o caso `marcar-realizado` (declaração → `POST
      .../{treinoPlanejadoId}/marcar-realizado`) falha antes da 2.13
      — 2026-12-24: três pontos já tinham teste de `pulado_em` nulo depois do vínculo (`ManualReconciliationServiceImplTest`, `ReconciliationDecisionExecutorTest`, `AtletaTreinoServiceImplTest` para o `vincularPlanejado`); o quarto é `PuloRetroativoIT.LimpezaDoPulo` (declaração → `marcar-realizado`), visto vermelho antes da 2.13 (`puladoEm` = 2026-12-20T12:00) e verde depois.
- [x] 1.16 Teste de controller do endpoint novo (E5, design D1):
      `POST /api/v1/atletas/me/treinos/{treinoPlanejadoId}/pular`.
      verify: 200 com e sem corpo; 400 motivo fora da lista; 403 sem papel `ATLETA`/`ADMIN`; 404 para
      treino de outro atleta, de plano não visível e congelado; 422 fora da janela, data futura e
      `REALIZADO`/`CONCLUIDO`/`PARCIAL`; 409 na segunda perda do conflito; OpenAPI com os mesmos
      códigos; treino `PENDENTE` de hoje pelo endpoint novo termina igual ao `pularHoje` (`PERDIDO`,
      `pulado_em`, motivo, plano intacto)
      — 2026-12-24: `AtletaTreinoControllerTest.PostPularTreino` (200 com e sem corpo, 400, 404, 422, 409) e `PuloRetroativoIT.Contrato` (403, 404, 422, endpoint novo = `pularHoje` no treino de hoje). OpenAPI com os mesmos códigos.
- [x] 1.17 Teste: `GET /api/v1/planos/{atletaId}` como atleta devolve `hoje` = `hojeResolver.hojeDe(atleta)`
      (E6, C4).
      verify: `Clock` fixo em segunda 01:00 UTC com atleta em `America/Sao_Paulo`: `hoje` é o
      domingo; campo aditivo, demais campos do plano inalterados; leitura do treinador sem regressão
      — 2026-12-24: `PlanoServiceImplTest.hojeNoFusoDoAtleta` (segunda 01:00 UTC → domingo) e `treinadorSemHoje`; unitário, sem IT do endpoint.
- [x] 1.18 Teste: `buscarPlanoPorAtleta` com `apenasAprovados` prefere o plano visível que contém
      `hojeResolver.hojeDe(atleta)` e cai no mais recente só sem ele (Q14 (a), C2, A6).
      verify: `Clock` fixo no sábado, semana corrente e seguinte aprovadas: `GET /api/v1/planos/{atletaId}`
      como atleta devolve a semana corrente, com o treino de quinta; `Clock` na segunda: devolve a
      semana nova; sem plano visível que contenha o "hoje": devolve o mais recente (como hoje); como
      treinador (`apenasAprovados = false`): resultado inalterado
      — 2026-12-24: `PlanoServiceImplTest.sabadoFicaNaSemanaCorrente`, `segundaVaiParaASemanaNova`, `semSemanaDoHojeCaiNoMaisRecente`; leitura do treinador pelos testes existentes da classe.

## 2. GREEN — backend

- [x] 2.1 Escrita da declaração retroativa com validação de janela (Q1, E2: `hoje(atleta) <=
      semanaFim`, sem ler o status do plano, Q12), estado e visibilidade (plano visível e treino não
      congelado, Q13); duplicada sobrescreve o motivo e mantém `pulado_em` (Q10). `PENDENTE` vira
      `PERDIDO` na hora; `PERDIDO` só recebe `pulado_em`/motivo; grava só o treino, sem
      `marcarTreinosPerdidos`/`atualizarStatusDoPlano` (D-STATUS). Endpoint e busca conforme o
      contrato do design D1 (E5).
      verify: 1.1, 1.2, 1.6 e 1.16 verdes
      — 2026-12-24: backend `a5176d3`, `AtletaPuloRetroativoServiceImpl` + `findVisivelParaAtleta` + endpoint.
- [x] 2.2 Leitura: pulo declarado derivado de `PERDIDO` + `pulado_em`, sem valor novo no enum (Q2).
      — 2026-12-24: nenhum valor novo em `TreinoExecucaoStatus`; os leitores derivam de `PERDIDO` + `puladoEm`.
- [x] 2.3 Fila de atenção separa pulo declarado de não executado, mostra o motivo, marca `DOR` e mantém
      o declarado no limiar do sinal de aderência (A8, Q9). Mesmas linhas de `fix-athlete-partial-execution`
      (`CoachAttentionQueueServiceImpl.java:286-291`, `CoachAttentionSignalEvaluator.java:137-148`).
      — 2026-12-24: `CoachAttentionQueueServiceImpl.naoCumpridosNaJanela` + `avaliarAderencia(naoDeclarados, declarados, parciais)`; razão e evidência "Pulos declarados (14d)" com o motivo; limiar ≥3 ALTA sobre o total.
- [x] 2.4 Aderência: número inalterado; contagem de pulos declarados exposta ao lado do número (A3,
      Q6), em `AderenciasSemanalDto` (campo aditivo; R15).
      verify: 1.8 verde; contrato OpenAPI só ganha o campo
      — 2026-12-24: `AderenciasSemanalDto.declaredSkips` preenchido em `AdherenceCalculator.getAderenciaSemanal`; número inalterado.
- [x] 2.5 Fechamento não toca treino declarado (N7, D-STATUS): nenhuma mudança de código no
      encerramento — `finalizarPendentes` já só lê `PENDENTE` (`EncerramentoSemanaServiceImpl.java:193`).
      verify: 1.9 verde sem diff em `EncerramentoSemanaServiceImpl`
      — 2026-12-24: sem diff em `EncerramentoSemanaServiceImpl`.
- [x] 2.6 Leitores (resposta, fila, contagem) usam `pulado_em` como marcador da declaração, não
      `motivo_pulo` (R6).
      — 2026-12-24: fila, aderência e Home filtram por `puladoEm != null` (com `PERDIDO`), nunca pelo motivo.
- [x] 2.7 Guarda de `PARCIAL` explícita no caminho da declaração retroativa (R5).
      — 2026-12-24: `case PARCIAL` em `AtletaPuloRetroativoServiceImpl.aplicar`.
- [x] 2.8 Resultado da disputa declaração × fechamento implementado como definido no DoR (R7, 0.10):
      a declaração retroativa captura
      `OptimisticLockingFailureException` fora da transação, relê e reaplica a declaração uma vez em
      transação nova (`TransactionTemplate`), revalidando janela, estado e visibilidade — na releitura
      o treino `PERDIDO` sem `pulado_em` recebe só `pulado_em`/motivo (D-STATUS); na segunda
      perda propaga para o 409 do `GlobalExceptionHandler`. O encerramento não muda.
      Sem lock no plano: a Q12 foi decidida em (a) em 2026-12-22 e a janela não lê o status do plano
      (R11 sem efeito).
      verify: 1.11 verde
      — 2026-12-24: retentativa única por `TransactionTemplate` fora de transação; segunda perda propaga para o 409.
- [x] 2.9 `pularHoje` mantém o primeiro `pulado_em` numa segunda declaração do mesmo treino (hoje
      regrava, `AtletaTreinoHojeServiceImpl.java:74`) (Q10).
      — 2026-12-24: `pularHoje` só carimba quando `puladoEm` é nulo.
- [x] 2.10 `puladoEm` em `AtletaHomeDto.ProximoTreino` (`AtletaHomeDto.java:98-104`), preenchido em
      `AtletaProgressServiceImpl.java:282-292` (R12).
      verify: 1.12 verde
      — 2026-12-24: `AtletaHomeDto.ProximoTreino.puladoEm`, só para `PERDIDO`.
- [x] 2.11 Sinal próprio do pulo com `DOR`: valor novo em `MotivoAtencao` (nome de trabalho
      `PULO_DOR`, com `suggestedAction` de conversa), método no `CoachAttentionSignalEvaluator` com
      severidade ALTA e a data do pulo como evidência, chamado em `montarItem` com os pulos já lidos no
      filtro de `contarNaoCumpridos` (sem query nova); evidência do dia com `DOR` emitida só por ele;
      motivo novo em `MOTIVOS_IGNORADOS` do `SugestaoCoachGeneratorJob` (A8, Q11).
      verify: 1.13 e 1.7 verdes; limiar de `avaliarAderencia` inalterado (≥3 ALTA, 1-2 MEDIA)
      — 2026-12-24: `MotivoAtencao.PULO_DOR` (peso 32, entre `SEM_PLANO` e `ADERENCIA`), `avaliarPuloComDor` com a data como evidência, chamado com a mesma leitura da janela; a data não entra na evidência da aderência; `PULO_DOR` em `MOTIVOS_IGNORADOS`.
- [x] 2.12 Guarda de `PARCIAL` também no `pularHoje`, no mesmo ponto da guarda retroativa (E3, R5);
      reaproveitar a de `fix-athlete-partial-execution` (2.6 de lá) se já estiver em `develop`.
      verify: 1.14 verde
      — 2026-12-24: sem código; a guarda já estava em `develop` pela parcial.
- [x] 2.13 `limparPulo` em `finalizarTreinoPlanejadoSeAplicavel` (`TreinoServiceImpl.java:177-181`),
      o quarto escritor de `REALIZADO` (C1, design D2).
      verify: 1.15 verde nos quatro pontos
      — 2026-12-24: `limparPulo()` em `finalizarTreinoPlanejadoSeAplicavel`.
- [x] 2.14 Campo `hoje` em `PlanoSemanalOutputDto`, preenchido com `hojeResolver.hojeDe(atleta)` em
      `buscarPlanoPorAtleta` quando `apenasAprovados` (E6, C4).
      verify: 1.17 verde; OpenAPI só ganha o campo
      — 2026-12-24: `PlanoSemanalOutputDto.hoje`, só com `apenasAprovados`.
- [x] 2.15 Em `buscarPlanoPorAtleta` (`PlanoServiceImpl.java:366-371`), com `apenasAprovados`, escolher
      entre os visíveis de `findVisiveisParaAtletaOrderBySemanaInicioDesc` o que contém o `hoje` da
      2.14, com fallback no primeiro da lista; sem query nova nem mudança de contrato (Q14 (a), C2).
      `PlanoServiceImpl` hoje não usa o `AtletaHojeResolver`: ele entra como `private final` (construtor
      do `@RequiredArgsConstructor`), e os testes que instanciam o serviço à mão
      (`PlanoServiceImplTest.java:168`, `PlanoServiceTenantTest.java:99`) ganham o mock.
      verify: 1.18 verde; 1.17 verde; testes existentes da leitura do treinador e os dois testes acima
      compilando e verdes
      — 2026-12-24: escolha entre os visíveis pelo plano que contém o `hoje`, fallback no primeiro; `AtletaHojeResolver` no construtor. Nos dois testes que instanciam o serviço à mão entrou um resolver real com relógio, não um mock: o 1.17/1.18 precisa do relógio.

## 3. Front (RED → GREEN)

- [x] 3.1 Teste: `statusDoDia` devolve status distintos para `PERDIDO` com e sem `puladoEm`
      (declarado sem motivo incluso); o sem declaração não é `'pulado'` (A7). O predicado é só
      `puladoEm` não nulo (definição única).
      verify: `PERDIDO` + `puladoEm` (com ou sem `motivoPulo`) → `'pulado'`; `PERDIDO` sem `puladoEm`
      → status "sem registro"; rótulo do declarado "pulado · <MOTIVO_PULO_LABELS>" ou só "pulado"
      sem motivo (E4)
      feito 2026-12-24: d8ca606: `dayStatus.test.ts` (status e rótulo).
- [x] 3.2 Teste: hero (`selectTodayState`) não mostra `PULADO` para `PERDIDO` sem declaração e mostra
      para `PERDIDO` com `puladoEm` sem motivo, lendo `proximoTreino.puladoEm` (A7, R12).
      feito 2026-12-24: d8ca606: `selectTodayState.test.ts`.
- [x] 3.3 Teste de componente: a agenda oferece "pulei" para dia passado na janela nos dois caminhos —
      linha expandida (treino sem etapas e sem realizado, que não abre o drawer) e `WorkoutDetailDrawer`
      —, envia o motivo e atualiza a linha; fora da janela não oferece (A6, N1, R14).
      verify: um caso por caminho, mais o caso fora da janela
      feito 2026-12-24: 7ac4dbf: `AthletePlanPage.test.tsx` (linha expandida, drawer, fora da janela).
- [x] 3.4 `motivoPulo` e `puladoEm` no tipo `TreinoPlanejado` e `puladoEm` no `proximoTreino` do tipo
      `AthleteHome`; `dayStatus.ts`, `selectTodayState.ts`, `WeekAgendaRow.tsx` e `WeekOverviewCard.tsx`
      com o rótulo novo "sem registro" (A7, Q8, R12).
      feito 2026-12-24: d8ca606: tipos, `dayStatus`, `selectTodayState`, `WeekAgendaRow`, `WeekOverviewCard` (+ `buildWeekOverview.rotulo`).
- [x] 3.5 Entrada de declaração na linha expandida da agenda e no detalhe do dia, reaproveitando
      `SkipWorkoutDialog` (A6, R14; hoje a linha expandida só tem ação no dia de hoje,
      `WeekAgendaRow.tsx:174`).
      verify: 3.3 verde
      feito 2026-12-24: 7ac4dbf: botão "Pulei este treino" na linha e no drawer, `SkipWorkoutDialog` com `title`, hook `useDeclareWorkoutSkip`.
- [x] 3.6 Teste: `buildAdherenceReading` soma a contagem de pulos declarados das 4 semanas e o
      `AdherenceBlock` a mostra ao lado do "N de M", sem mudar N, M nem o percentual (A3, Q6, R15).
      verify: leitura com 1 pulo declarado mostra a contagem 1; sem o campo (API antiga), nada aparece
      feito 2026-12-24: 9f93b1d: `buildProgressReadings.test.ts` e `AdherenceBlock.test.tsx`.
- [x] 3.7 Campo da contagem em `AthleteAderencia` (`types/AthleteProgress.ts`), em
      `buildProgressReadings.ts` e em `AdherenceBlock.tsx` (R15).
      verify: 3.6 verde
      feito 2026-12-24: 9f93b1d: `declaredSkips?` em `AthleteAderencia`, `pulosDeclarados` na leitura, legenda no bloco.
- [x] 3.8 Teste: a fila do treinador mostra o motivo novo com rótulo e texto próprios, sem
      `undefined`, no item, no painel e no rascunho de contato; sem plano em revisão a ação primária é
      "Contatar atleta" (A8, Q11); com plano `AGUARDANDO_REVISAO` (reaberto, Q13) + `PULO_DOR`, a ação
      primária é "Aprovar plano" e o `PULO_DOR` aparece no item (Q15 (a); `resolvePrimaryAction` em
      `coachInboxHelpers.ts:99-107` não muda).
      verify: `REASON_LABEL`, `MOTIVO_TEXTO` com o motivo novo; `resolvePrimaryAction` com `PULO_DOR`
      dá "Contatar atleta" sem plano em revisão e "Aprovar plano" com plano `AGUARDANDO_REVISAO` (dois
      casos); `tsc` acusa `Record` incompleto se faltar a chave
      feito 2026-12-24: b7809d6: `coachInboxHelpers.test.ts` (rótulo, rascunho, dois casos de ação), `AIInsightCard.test.tsx` (painel), `coachInboxAdapters.test.ts` (item).
- [x] 3.9 Motivo novo na union de `types/Coach.ts` (`:140-149`), em `REASON_LABEL` e `MOTIVO_TEXTO`
      (`coachInboxHelpers.ts:135`, `:148`) e em `MOTIVOS_DE_ENGAJAMENTO` (`:87`) (A8, Q11, R9). O PR do
      front vai a `main` junto ou antes do PR do backend.
      verify: 3.8 verde
      feito 2026-12-24: b7809d6: union, `REASON_LABEL` "Pulo por dor", `MOTIVO_TEXTO`, `MOTIVOS_DE_ENGAJAMENTO`.
- [x] 3.10 E2E Playwright do fluxo agenda → declaração → fila, no padrão de `tests/e2e` (APIs
      mockadas com `page.route`, como `tests/e2e/athlete/plan.spec.ts:28-55`): em
      `tests/e2e/athlete/`, o atleta abre a agenda, declara o pulo de ontem com motivo `DOR` pela linha
      expandida e a linha passa a "pulado · dor" (POST para `/me/treinos/{id}/pular` conferido); em
      `tests/e2e/coach/`, a fila com um item `PULO_DOR` mostra rótulo e texto próprios, sem
      `undefined` (A6, A7, A8).
      verify: os dois specs verdes no job `E2E (Playwright)` do CI
      feito 2026-12-24: 87c7459: `tests/e2e/athlete/plan.spec.ts` e `tests/e2e/coach/inbox.spec.ts`, verdes local; CI a conferir no PR.
- [x] 3.11 Teste e implementação: estado `SEM_REGISTRO` em `selectTodayState` (`PERDIDO` de hoje sem
      `puladoEm`) renderizado em `AthleteHomePage.tsx` (`:310-323`) e `AthleteWorkoutPage.tsx`
      (`:65-71`) com o `TodaySkippedCard` em variante "sem registro"; "Hoje você pulou" só com
      `puladoEm` (E7, C3, A7).
      verify: Home → treino de hoje `PERDIDO` sem `puladoEm` após o encerramento de domingo: hero
      mostra "sem registro" (não vazio) e a página do treino também; com `puladoEm`, as duas seguem
      "Hoje você pulou"
      feito 2026-12-24: d8ca606: variante "sem registro" do `TodaySkippedCard` na Home e na página do treino.
- [x] 3.12 Teste e implementação: a agenda usa `plano.hoje` em `buildWeekAgenda` (data do aparelho só
      sem o campo) para status do dia e para oferecer a entrada (`data < hoje <= semanaFim`); 422 na
      declaração mostra erro e recarrega o plano (E6, C4). Campo `hoje` no tipo `PlanoSemanal`.
      verify: aparelho na segunda e `plano.hoje` no domingo → entrada oferecida; aparelho no domingo e
      `plano.hoje` na segunda → não oferecida; sem `plano.hoje`, comportamento de hoje
      feito 2026-12-24: 7ac4dbf: `buildWeekAgenda` com `plano.hoje` e `podeDeclararPulo`; 422 mostra a mensagem e recarrega.
- [x] 3.13 Teste (sem código de produção; Q14 (a), C2): com a resposta da 2.15 — plano da semana
      corrente e `plano.hoje` no sábado — `AthletePlanPage` mostra a semana corrente e a linha de
      quinta oferece a entrada de declaração; `selectAthletePlan` devolve o plano único recebido.
      verify: teste de componente verde; `selectAthletePlan.ts` e `useAthletePlan.ts` sem diff
      feito 2026-12-24: 7ac4dbf (`AthletePlanPage.test.tsx`) e 96a60a6 (`selectAthletePlan.test.ts`); seletor e hook sem diff.
- [x] 3.14 Teste (sem código de produção; Q14 (a), cenário "banner da Home segue a semana corrente"):
      `selectWeekClosedInfo` (`selectWeekClosedInfo.ts:23`) lê o status do plano recebido, que com a 2.15
      passa a ser o da semana corrente. Em `AthleteHomePage.test.tsx`, com o plano corrente da resposta
      da 2.15: `CONCLUIDO` com 1 `PERDIDO` mostra o `WeekClosedBanner`; `EM_ANDAMENTO`, com a semana
      seguinte aprovada, não mostra.
      verify: os dois casos verdes; `selectWeekClosedInfo.ts` sem diff
      feito 2026-12-24: 17a0ff8: dois casos em `AthleteHomePage.test.tsx`; `selectWeekClosedInfo.ts` sem diff.
## 4. Verificação

- [x] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
      feito 2026-12-24: backend `clean verify` verde em 001eeaf (16003 unit, 479 IT); front lint, build e 3506 testes verdes em 87c7459.
- [x] 4.2 Nenhum backfill; contagem de `PERDIDO` históricos inalterada.
      feito 2026-12-24: nenhuma migration de dados; o pulo novo só grava daqui em diante.
- [x] 4.3 Gate de rebase depois do merge de `fix-athlete-partial-execution` (ordem recomendada em
      Dependências): rebasear sobre `develop` antes do PR; em `AderenciasSemanalDto` manter o
      `totalRealizado` decimal de lá e o campo novo daqui; atualizar o teste de contrato de lá (task
      **1.18**, "o mesmo conjunto de campos de antes") para incluir o campo novo; idem nos
      construtores de `AdherenceCalculator` e, no front, `AthleteAderencia`,
      `buildProgressReadings.ts` e `AdherenceBlock.tsx`. Se a ordem se inverter, o ajuste fica com a
      outra change.
      verify: teste de contrato de lá e 1.8 verdes no mesmo `clean verify`; 3.6 verde
      feito 2026-12-24: a base já tinha `fix-athlete-partial-execution` (backend #297, front #260): contrato com 5 campos em 899b173; front com `declaredSkips` opcional.
## Validação pós-deploy

**Estado:** VALIDATION_PENDING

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
