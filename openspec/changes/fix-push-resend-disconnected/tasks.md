# Tasks: fix-push-resend-disconnected

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED` (concedida pelo `/menthoros-workflow:implement init`).
DoR READY em 2026-12-22 (pacote do push e 0.7 decididos; a antiga 0.4 virou a 5.0, pré-condição da
leitura pós-deploy, e não bloqueia). O gap não fecha no merge.

Re-revisão do DoR 2026-12-22 (uma passada, spec-reviewer): READY sobre `95ea6611`; 3 Minors com
destino nas tasks 1.11 (revogação não derruba `removerOrfaos`), 1.13 (mock com `workoutProvider`) e
2.7 (só 404 e 403 seguem para a criação).

DoR 2026-12-22: spec-reviewer x2 READY sobre `42a953ec`; Codex dispensado pelo fundador (limite de
uso); gaps comuns corrigidos (troca de canal com id de outro canal: R13 + 1.13/2.7; banco real nos
testes 1.8, 1.11 e 1.12, com o mecanismo da revogação no meio do lote; 0.4 movida para a 5.0);
Minors com destino (PERDIDO/REALIZADO/`revisaoPendente` em `NAO_SINCRONIZADO` selecionando o plano:
limite declarado no R10; A9 como verificação manual na 3.1; fuso do "hoje": fuso do atleta via
`AtletaHojeResolver`, na 2.3; 5.1 com data absoluta D0 + 30 dias; rejeição do
`intervalsIcuPushExecutor` com fila cheia: 2.8).

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front sem mudança de
código esperada (o chip já cobre o estado).

---

## 0. DoR / premissas

- [x] 0.1 Conferir em `develop` `IntervalsIcuPushListener.java:70-82` e
      `IntervalsIcuRetrySchedulerImpl.java:26`. — 2026-12-20, backend `4596100`, front `afeb5d7`:
      `:70-82` mudou de sentido (anotação e corpo de `onPlanoAprovado`, `:72`); o descarte está em
      `reprocessarPlano` `:87-91`, log em `:90`. `RetrySchedulerImpl.java:26` é o início do javadoc
      (estados em `:27-28`, invariante em `:32-37`, reconexão em `:39-44`). Do handoff, todas batem:
      `TreinoPlanejadoRepository.java:224-228` (javadoc `:223-230`) e `:236` (estados `:236-238`),
      `GarminConnectionServiceImpl.java:104-108`, `StatusSincronizacao.java:11`,
      `SyncStatusChip.tsx:29-35`, `AtletaPerfilCoachOutputDto.java:235`. Achados novos:
      `NAO_SINCRONIZADO` é o default do treino (`TreinoPlanejado.java:162`, `:204`); não há evento de
      conexão (ativação em `GarminConnectionServiceImpl.java:61` e `IntervalsIcuOAuthServiceImpl.java:174`).
- [x] 0.2 Respostas do fundador às perguntas Q1, Q3 e Q5 do `proposal.md` (reusar `NAO_SINCRONIZADO`
      ou estado novo; atleta vê o estado; janela do reenvio) e decisão do DoR (engenharia) na Q2
      (disparador), com reescrita dos trechos "conforme Q<n>" da spec. Se a Q1 reusar, ajustar o
      escopo de migration (nenhuma) e tratar A1/A6 como regressão. A Q4 (Gate 3) está fora do DoR; a
      Q6 é sugestão de leitura conjunta, não bloqueia. Sem as respostas, o DoR não passa.
      — 2026-12-21: Q1 reusar `NAO_SINCRONIZADO` (sem migration; A1/A6 como regressão); Q2 evento de
      conexão; Q3 atleta não vê; Q5 só plano vigente/futuro; reescritos proposal, spec e design.
      Fica para o DoR o predicado de "vigente" (semana do plano ou dia do treino).
- [x] 0.2a Respostas do fundador registradas (HND-decisoes-onda-atleta-20261221), 2026-12-21.
      Q4 = D6 candidata a Gate 3 sem change; Q6 = ordem/prioridade decididas junto com a D6
      (decisão conjunta ainda não tomada; não bloqueia o DoR técnico).
- [x] 0.3 Pre-mortem (trilha Full) completo — o de 2026-12-21 parou na cota — incluindo P1 e as
      suposições S1 (reenvio pelo plano inteiro alcança treino já sincronizado) e S2 (Garmin não
      deduplica por `externalId`; identificar a chave em `GarminTrainingAdapter`).
      — 2026-12-21, Codex (read-only), 8 achados conferidos em backend `4596100` e incorporados em
      R6 a R12 do `proposal.md`; P1 corrigida (idempotência do adapter, não do provedor). S1 com
      evidência a favor; S2 com evidência contra na forma original (restrita à resposta perdida).
      S1 e S2 seguem suposição a fechar no DoR (decisão do fundador).
- 0.4 Movida para a `## Validação pós-deploy` como 5.0 (DoR 2026-12-22): a conferência do recorte
      17/40 não bloqueia a implementação; é pré-condição da leitura 5.1.
- [x] 0.5 Fixar o predicado de "plano vigente/futuro" da Q5 (semana do plano ou dia do treino).
      — 2026-12-22, fundador (DoR, pacote do push), backend `621e6fd`: pela semana do plano,
      predicado por plano = tenant + atleta + `reviewStatus = APROVADO` (`PlanoSemanal.java:99`,
      `PlanoReviewStatus.java:10`) + `semanaFim >= hoje` + ao menos um treino `NAO_SINCRONIZADO`;
      forma inspirada em `PlanoSemanalRepository.java:267-275` + atleta. Ver R10. O `EXISTS` foi
      restrito a treino exportável na 0.7.
- [x] 0.6 DoR decide, com base no pre-mortem: fechamento de S1 e S2; forma da seleção sem quebrar a
      reconciliação de órfãos (R6); ponto de publicação do evento do Garmin (R7); tratamento de
      resposta perdida no A12 (R8, R9); limite de durabilidade aceito ou recuperação (R11); save da
      conexão durante o lote (R12).
      — 2026-12-22, fundador (DoR, pacote do push): S1 fechada (`reprocessarPlano`,
      `IntervalsIcuPushListener.java:87`, sem alteração, plano inteiro por plano selecionado; R6
      eliminado; A11/N8 reescritos); S2 confirmada (`GarminTrainingAdapter.java:121-130`,
      `IntervalsIcuAdapter.java:160-166`); R7 publicação dentro de `ativar` e de
      `exchangeCodeForToken`; R8/R9 e R11 limites declarados; R12 corrigido nesta change por update
      pontual condicionado a `ativo = true` (A13, N5 ampliado). Tamanho S → M.
- [x] 0.7 Fundador decide o achado do DoR de 2026-12-22 (R10): treino não exportável (DESCANSO)
      nunca sincronizado fica em `NAO_SINCRONIZADO` (`IntervalsIcuPushProcessor.java:231-242`) e
      torna o plano selecionável a cada conexão. Aceitar e reescrever o N7, ou restringir o `EXISTS`
      da seleção a treino exportável. Afeta 1.4, 1.12 e 2.3.
      — 2026-12-22, fundador: restringir o `EXISTS` a treino exportável; N7 fica como está.
      Critério do código: `IntervalsIcuWorkoutConverter.converter` (`IntervalsIcuWorkoutConverter.java:84-101`, chamado em `IntervalsIcuPushProcessor.java:230`) devolve vazio para `TipoTreino.DESCANSO` (`:88-90`) e
      quando não sobra step prescritivo (`:99-101`). A query aplica o primeiro
      (`tipoTreino <> DESCANSO`); o segundo depende de etapas/duração/distância e não cabe no JPQL:
      treino não DESCANSO sem conteúdo prescritivo segue tornando o plano selecionável, limite
      declarado (efeito idempotente, update pelo id). Atualizados 1.4, 1.12, 2.3, proposal
      (Q5, A11, N7, N8, R10), design D2 e spec.

## 1. RED — backend

- [x] 1.1 Teste: aprovação sem canal deixa o treino, em banco, no estado de não sincronizado e fora
      dos três estados de retry (A1, A5, A6).
      — 2026-12-23: `CanalConectadoReenvioIT.aprovacaoSemCanalFicaNaoSincronizado` (Postgres real; treino com status default, `reprocessarPlano` sem conexão).
- [x] 1.2 Teste: conectar o Garmin reenvia os treinos nesse estado uma única vez e eles passam a
      `SINCRONIZADO` (A2, A7).
      — 2026-12-23: `CanalConectadoReenvioIT.conectarGarminReenvia` (`ativar` real, listener AFTER_COMMIT).
- [x] 1.3 Teste: conectar o intervals.icu reenvia os treinos nesse estado uma única vez e eles passam a
      `SINCRONIZADO` (A2, A7).
      — 2026-12-23: `CanalConectadoReenvioIT.conectarIntervalsIcuReenvia`.
- [x] 1.4 Teste: vários treinos, um envio por treino com o mesmo `externalId`; segunda conexão não
      reenvia `SINCRONIZADO` de plano sem treino pendente (A4, N3, N7); plano cujo único treino
      `NAO_SINCRONIZADO` é DESCANSO não é selecionado na segunda conexão (0.7).
      — 2026-12-23: mesmo IT do Garmin (um push por treino; segunda conexão só com DESCANSO pendente não reenvia).
- [x] 1.5 Teste: retry dos três estados atuais inalterado e consulta do scheduler sem `PENDENTE`,
      `NAO_SINCRONIZADO` e `SINCRONIZANDO` (A3, A8).
      — 2026-12-23: regressão já coberta por `IntervalsIcuRetrySchedulerImplTest` (`:355`, texto real do `@Query`); scheduler sem diff.
- [x] 1.6 Teste: plano não aprovado não entra (N4); sem conexão posterior, nunca `SINCRONIZADO` (N1).
      — 2026-12-23: N1 no teste da 1.1; N4 na 1.12 (plano reaberto não é selecionado).
- [x] 1.7 Teste: falha temporária no reenvio leva ao retry existente (N2); conexão caindo no meio do
      lote não marca envio sem sucesso (N5). A revogação da conexão durante o lote é a 1.11.
      feito 2026-12-23: `CanalConectadoReenvioIT.falhaTemporariaVaiParaORetry` — push com
      `ERRO_TEMPORARIO` deixa o treino na consulta do scheduler e `ultima_sincronizacao` nula.
- [x] 1.8 Teste de concorrência: conexão chegando enquanto o listener processa o mesmo plano empurra
      cada treino uma vez e nenhum fica preso em `SINCRONIZANDO` (A8, N6, R2).
      verify: IT em PostgreSQL real — estende `AbstractIntegrationTest` (Testcontainers
      `pgvector/pgvector:pg17` via `@ServiceConnection`, profile `integration`, Flyway), padrão de
      `PostApprovalEditPushIT`; o claim depende do `@Version` e da transação real. `WorkoutChannel`
      `@Primary` substituído por `@MockitoBean` cujo `push` segura o primeiro envio num
      `CountDownLatch` enquanto a segunda entrada (`reprocessarPlano` pelo evento de conexão) roda;
      asserta uma chamada de `push` por treino e nenhum treino em `SINCRONIZANDO` no fim
      feito 2026-12-23: `CanalConectadoReenvioIT.conexaoDuranteAprovacao` e `aprovacaoDuranteReenvio`
      — as duas ordens; na segunda o claim perdido barra o envio. Um treino, um `push`, termina
      `SINCRONIZADO`.

- [x] 1.9 Teste (R6, reescrito no DoR de 2026-12-22): plano parcialmente sincronizado (um
      `SINCRONIZADO` com id gravado, um `NAO_SINCRONIZADO`) — ao conectar, o pendente é criado, o
      sincronizado é atualizado pelo id e nenhum `SINCRONIZADO` é removido pela reconciliação de
      órfãos; treino pendente de plano fora da janela da Q5 não é reenviado (A11, N8, N9, S1, R5, R6).
      verify: mock do `WorkoutChannel` — uma criação, um update, `removerOrfaos` chamado com os dois
      ids nos conjuntos de preservação; plano com `semanaFim < hoje` sem chamada ao canal
      feito 2026-12-23: `CanalConectadoReenvioIT.planoParcialmenteSincronizado` — um `push` com o id
      500 (update), um sem id (criação), os dois ids no conjunto de preservação de `removerOrfaos`;
      o plano passado não gera chamada.
- [x] 1.10 Teste por canal: segundo envio de um treino **com id gravado** não cria segundo item no
      provedor — intervals.icu atualiza pelo `eventId`, Garmin pelo workout id armazenado (A12, A4,
      S2, R4). Resposta perdida fora do teste (limite R8/R9).
      verify: mock do adapter/client de cada canal — uma criação no primeiro envio, zero no segundo
      (só update pelo id)
      feito 2026-12-23: `GarminTrainingAdapterTest.segundoEnvioNaoCriaOutroWorkout` e
      `IntervalsIcuAdapterTest.segundoEnvioNaoCriaOutroEvento`.
- [x] 1.11 Teste (R12): conexão revogada durante o lote de `reprocessarPlano` continua revogada
      depois dele — `ativo = false` e credenciais zeradas; `ultima_sincronizacao` não é gravada nela.
      Cobrir o caminho do reenvio e o da aprovação (A13, N5). Também: a revogação no meio do lote não
      derruba o listener na reconciliação de órfãos com a instância velha (`removerOrfaos`,
      `IntervalsIcuPushListener.java:144`; no intervals.icu `listarEventos` não está sob `try`) —
      a exceção é absorvida e logada (minor da re-revisão do DoR de 2026-12-22).
      verify: IT em PostgreSQL real (`AbstractIntegrationTest`, sem `@Transactional` no teste, para a
      revogação commitar). Injeção da revogação no meio do lote: `@MockitoBean` sobre o
      `WorkoutChannel` `@Primary` com `doAnswer` que, no primeiro `push`, chama
      `GarminConnectionService.desconectar(atletaId, tenantId)` (TX própria, commitada; zera as
      credenciais por `IntegracaoExterna.revogarCredenciais`) e devolve `PushResult.okCriado`. Roda
      pelas duas entradas (evento de conexão e `onPlanoAprovado`, este com espera por polling como em
      `PostApprovalEditPushIT`); relê a linha de `tb_integracao_externa` e asserta `ativo = false`,
      `access_token` nulo e `ultima_sincronizacao` inalterada
      feito 2026-12-23: `CanalConectadoReenvioIT.revogacaoDuranteReenvio` e `revogacaoDuranteAprovacao`;
      `removerOrfaos` lançando é absorvido (try/catch no listener) e o nudge ainda sai. Unitário:
      `IntervalsIcuPushListenerTest.removerOrfaosLancandoEAbsorvido`.
- [x] 1.12 Teste da query de seleção (R10, Q5): só planos do atleta e do tenant, `reviewStatus =
      APROVADO`, `semanaFim >= hoje` e com treino `NAO_SINCRONIZADO` exportável
      (`tipoTreino <> DESCANSO`, 0.7); plano reaberto (`AGUARDANDO_REVISAO`), de outro atleta, de
      outro tenant, passado, sem pendente ou só com DESCANSO pendente não entra; plano com
      `semanaFim` igual a hoje entra.
      verify: IT de repositório em PostgreSQL real (`AbstractIntegrationTest`, `@Transactional`), no
      padrão de `TreinoPlanejadoRepositoryTest` e `PlanoSemanalRepositoryVigenteRealizadoIT`, com um
      plano por caso de exclusão e um que entra
      — 2026-12-23: `PlanoSemanalRepositoryReenvioCanalIT`.
- [x] 1.13 Teste (R13, troca de canal): treino `SINCRONIZADO` com id gravado pelo **outro** canal,
      reenviado pelo canal novo, não fica em erro nem sobrescreve item alheio. Garmin (id do
      intervals.icu): `GET workout/{id}` com 404 ou 403 leva a uma criação; workout devolvido com
      `workoutProvider` diferente de Menthoros não recebe `PUT` e leva a uma criação. intervals.icu
      (id do Garmin): `PUT events/{id}` com 404 ou 403 leva a uma criação. Nos dois, se a criação
      também falhar com 403, o desfecho é `ERRO_AUTENTICACAO`, como hoje. O `GarminClient` mockado
      devolve `workoutProvider` no `GET` para o cenário de item alheio.
      verify: `GarminTrainingAdapterTest` e `IntervalsIcuAdapterTest` com o client mockado — uma
      criação e zero `PUT` em cada caso de id alheio; caso de 403 na criação mapeado como hoje
      feito 2026-12-23: Garmin — `get403DeOutroCanalCria`, `put403Cria`,
      `workoutDeOutraOrigemNaoRecebePut`, `get403ECriacao403ViraErroAutenticacao`; a linha 403 saiu
      de `erroNoGetNaoFazPut` (o 403 agora cria). intervals.icu — `put403DeOutroCanalCria`;
      `mapeiaErrosSemLancar` com 403 faz a criação recusar também e segue `ERRO_AUTENTICACAO`.

## 2. GREEN — backend

- [x] 2.1 Descarte por ausência de canal mantém `NAO_SINCRONIZADO` (Q1, reuso: garantir que não muda;
      sem migration).
      — 2026-12-23: sem código; coberto pela 1.1.
- [x] 2.2 Publicar o evento de canal conectado (atleta + tenant) nos dois pontos de ativação, dentro
      da transação: `GarminConnectionServiceImpl.ativar` (`:42-44`, depois do `setAtivo(true)` `:61`)
      e `IntervalsIcuOAuthServiceImpl.exchangeCodeForToken` (`:118-120`, depois de `:174`) (Q2, R7).
      verify: teste de cada service asserta a publicação; rollback da ativação não dispara o listener
      — 2026-12-23: `CanalConectadoEvent`; testes dos dois services assertam a publicação; IT de rollback não dispara o reenvio. No intervals.icu publicado depois do `garminConnectionService.desconectar`, ainda na TX.
- [x] 2.3 Query de seleção em `PlanoSemanalRepository` (0.5, R10, Q5): tenant + atleta +
      `reviewStatus = APROVADO` + `semanaFim >= :hoje` + `EXISTS` treino `NAO_SINCRONIZADO` com
      `tipoTreino <> DESCANSO` (exportável, 0.7), no formato de `:267-275` (R3, N9). `:hoje` é o dia
      no fuso do atleta, `AtletaHojeResolver.hojeDe(atleta)` (`AtletaHojeResolver.java:34-36`; padrão
      `America/Sao_Paulo`, sobre o `Clock` injetado), não `LocalDate.now(clock)`: o `Clock` é
      `systemDefaultZone` (`ClockConfig.java:12-14`) e a JVM roda em UTC no Railway, o que tiraria o
      plano da semana vigente no domingo depois das 21h.
      verify: 1.12 verde; teste do listener com `Clock` fixo em domingo 22h de São Paulo (segunda em
      UTC) seleciona o plano que termina no domingo
      — 2026-12-23: `findIdsAprovadosVigentesComTreinoNaoSincronizado`; `IntervalsIcuCanalConectadoListenerTest` com Clock em domingo 22h SP.
- [x] 2.4 Listener do evento de canal conectado (`@Async("intervalsIcuPushExecutor")` +
      `@TransactionalEventListener(AFTER_COMMIT)`): para cada plano da 2.3, chama `reprocessarPlano`
      (`IntervalsIcuPushListener.java:87`) sem alteração, com o plano inteiro (A2, A7, A11, S1, R6).
      Sem varredura no scheduler.
      verify: 1.2, 1.3, 1.8 e 1.9 verdes; `reprocessarPlano` sem diff
      — 2026-12-23: classe própria `IntervalsIcuCanalConectadoListener` (não muda o construtor do `IntervalsIcuPushListener`); `reprocessarPlano` sem diff.
- [x] 2.5 Idempotência no Garmin: sem código novo — S2 confirmada, o adapter já atualiza pelo id
      armazenado (`GarminTrainingAdapter.java:121-130`) (A12, R4).
      verify: 1.10 verde para o Garmin
      feito 2026-12-23: sem código; coberto pela 1.10 do Garmin.
- [x] 2.6 Update pontual da conexão no fim do lote (R12): trocar o
      `integracaoExternaRepository.save(conexao)` (`IntervalsIcuPushListener.java:123-134`) por query
      `@Modifying` nova que grava `ultima_sincronizacao`/`last_sync_error` com `ativo = true` na
      condição, no padrão de `IntegracaoExternaRepository.atualizarStatusSync`; a
      `atualizarUltimaSincronizacao` existente fica como está (fila de pings do Garmin) (A13, N5).
      verify: 1.11 verde; testes atuais do listener na aprovação continuam verdes
      feito 2026-12-23: `IntegracaoExternaRepository.atualizarFimDeLoteSeAtiva` (coalesce mantém o
      campo não informado); testes do listener ajustados para a query nova.
- [x] 2.7 Id de outro canal (R13): no `GarminTrainingAdapter.enviar` (`:121-133`), 403 no
      `GET`/`PUT` do id armazenado, ou workout com `workoutProvider` diferente de Menthoros (lido em
      `corpoDeAtualizacao`, `:143-152`), segue para `criar`, como o 404 já faz; no
      `IntervalsIcuAdapter.atualizarOuRecriar` (`:148-158`), 403 no `PUT` segue para `criarEvento`,
      como o 404. Só 404 e 403 seguem para a criação; 401 continua na renovação de token e 412
      continua `ERRO_AUTENTICACAO`. O erro da criação é o desfecho final (credencial de fato inválida continua
      `ERRO_AUTENTICACAO`). Sem coluna nova e sem mudar o processor.
      verify: 1.13 verde; testes atuais dos dois adapters continuam verdes
      feito 2026-12-23: `GarminTrainingAdapter.enviar` (criação fora do `try`, para o 403 dela não
      voltar a criar; workout sem `workoutProvider` segue o caminho antigo) e
      `IntervalsIcuAdapter.atualizarOuRecriar`. `GarminTrainingPushIT` e `PostApprovalEditPushIT`
      verdes.
- [x] 2.8 Rejeição do `intervalsIcuPushExecutor` (R11): o executor não define
      `RejectedExecutionHandler` (`IntervalsIcuPushAsyncConfig.java:18-27`), então vale o
      `AbortPolicy` do `ThreadPoolTaskExecutor` — com 4 threads ocupadas e 100 tarefas na fila, a
      submissão do listener `@Async` lança `TaskRejectedException` no `afterCommit` da ativação.
      Conferir na implementação se a exceção chega ao callback OAuth (Garmin e intervals.icu) depois
      do commit; se chegar, o callback não pode falhar por isso (conexão já ativa; o reenvio perdido
      é o limite R11, com log).
      verify: teste com executor de capacidade 0 (ou `TaskExecutor` que rejeita) — a ativação
      retorna sucesso, a conexão fica ativa e o log registra o reenvio não agendado
      — 2026-12-23: a exceção chegava ao callback (afterCommit propaga; IT com 4 ativos + 100 na fila falhou sem handler). Handler no `intervalsIcuPushExecutor` loga ERROR e descarta. Vale também para aprovação, edição pós-aprovação e plano deletado (mesmo executor): com fila cheia deixam de devolver erro depois do commit. IT `executorSaturadoNaoQuebraAAtivacao` (só Garmin; intervals.icu usa o mesmo evento e executor).

## 3. Leitura do estado (A9)

- [x] 3.1 Verificação manual (inspeção, sem teste novo; A9): conferir que nenhum DTO do atleta passa
      a expor `statusSincronizacao` e que `SyncStatusChip.test.tsx` segue cobrindo
      `NAO_SINCRONIZADO` ("Envio pendente") e atleta sem canal ("Não conectado"). Q1 reusa o estado:
      chip sem mudança.
      verify: inspeção manual registrada aqui — `grep statusSincronizacao` nos DTOs do atleta sem
      ocorrência nova no diff, e os casos `:16` e `:77-90` do `SyncStatusChip.test.tsx` presentes
      — 2026-12-24: única ocorrência nova de `statusSincronizacao` no diff de `src/main` é o filtro
      `NAO_SINCRONIZADO` de `PlanoSemanalRepository.findIdsAprovadosVigentesComTreinoNaoSincronizado`;
      nenhum DTO no diff. `SyncStatusChip.test.tsx` mantém `NAO_SINCRONIZADO` → "Envio pendente" e
      `atletaConectado=false` → "Não conectado". Chip sem mudança; front fora do PR.
- [x] 3.2 Achado do QA (code-reviewer, 2026-12-24), decisão do fundador em 2026-12-24: o reenvio
      reconfere `reviewStatus = APROVADO`, com tenant, antes de enviar cada plano selecionado. Plano
      reaberto entre a seleção e o envio é pulado. Não muda a seleção (1.12) nem o push da aprovação.
      verify: `IntervalsIcuCanalConectadoListenerTest.planoReabertoDepoisDaSelecaoEPulado`
      — 2026-12-24: backend a817f72; `clean verify` exit 0, 15.742 unitários (490 skipped) e 430
      ITs, 0 falhas. Uma rodada anterior falhou em `StravaActivityPullTest.violacaoDeConstraintContaTentativa`
      (fora do diff, depende do relógio); a classe passou 3 vezes isolada e a rodada seguinte completa passou.

## 4. Verificação

- [x] 4.1 `clean verify` verde no backend (e `npm run lint && npm run build && npm run test:run` no
      front, só se a 3.1 mudar o chip).
      — 2026-12-24: `./mvnw clean verify` em 9c59787, exit 0: 15.741 unitários (490 skipped) e 430
      ITs, 0 falhas. Front não roda (3.1 sem mudança no chip). Depois do QA, c7f972b (texto de log e
      timeout de latch no IT): `CanalConectadoReenvioIT` 11/11.
- [x] 4.2 Nenhum backfill; contagem de treinos entregues inalterada pelo PR.
      — 2026-12-24: diff sem migration, runner ou scheduler novo; o reenvio só dispara em
      `CanalConectadoEvent` de conexão feita depois do deploy.

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

Leitura do GAP-147 (A10, handoff HND-push-sem-canal-20261220 A5). O gap não fecha no merge.

- [ ] 5.0 Pré-condição da 5.1 (era a 0.4, movida no DoR de 2026-12-22): conferir o recorte da
      baseline 17/40 (90 dias até 2026-12-20) contra o medido em 2026-12-21 (47 planejados, 24
      `NAO_SINCRONIZADO`, 17 nos últimos 90 dias): registrar se 47/24 são a tabela inteira e se 40 e
      17 usam o mesmo recorte de 90 dias. Feita junto com a 5.1, antes de comparar.
  - responsável: fundador · evidência: as duas contagens com o critério de recorte de cada uma
- [ ] 5.1 Leitura em produção, por tenant, a partir do deploy em `main` (D0), 30 dias depois:
      **data de leitura = D0 + 30 dias**, gravada aqui como data absoluta (AAAA-MM-DD) no dia do
      deploy em `main`.
      treinos `NAO_SINCRONIZADO` de plano aprovado, **dentro da janela da Q5**, que viraram
      `SINCRONIZADO` depois de uma conexão de canal, e treinos aprovados sem canal no momento da
      aprovação; comparar com a baseline de 2026-12-20 (17 `NAO_SINCRONIZADO` de 40 planejados em 90
      dias; 12 dos 17 de atletas sem integração ativa). Q5 = só vigente/futuro: a baseline do reenvio
      dentro da janela é zero e conta só o aprovado depois do deploy. Medição de 2026-12-21 para
      contexto: 47 planejados, 24 `NAO_SINCRONIZADO`, 17 em 90 dias (recorte conferido na 5.0).
      Consultas de leitura:
      - em `tb_treino_planejado`, `data_treino` nos últimos 90 dias: contagem por
        `status_sincronizacao`;
      - dos que estavam `NAO_SINCRONIZADO` em D0 ou foram aprovados depois, os que passaram a
        `SINCRONIZADO` com `tb_integracao_externa` do atleta ativada depois da aprovação;
      - planejados `NAO_SINCRONIZADO` cujo atleta não tem `tb_integracao_externa` ativa (GARMIN ou
        INTERVALS_ICU), por atleta.
  - responsável: fundador · evidência: as três leituras com a data e o tenant
