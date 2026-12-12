# Tasks: fix-athlete-visibility-predicate

**`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** Estas tasks só entram em execução com autorização
separada do fundador (handoff `HND-INI-04-20261210` §5.3). Merge, deploy, validação pós-deploy e
fechamento de gap exigem autorização própria.

TDD (teste primeiro). Em `apps/menthoros-backend`, no worktree da change:

- **Inner loop:** `./mvnw clean test` (não executa nenhum `*IT`)
- **IT de uma etapa, vermelho e verde:**
  `./mvnw clean verify -Dit.test=<NomeIT> -Dtest=NENHUM -Dsurefire.failIfNoSpecifiedTests=false`.
  Conferir no log que o IT rodou.
- **Gate de entrega:** `./mvnw clean verify`

Branch: `fix/fix-athlete-visibility-predicate`, criada pelo `/menthoros-workflow:implement init`.
Fixtures sintéticas. Nada roda contra produção nem lê log de produção.

---

## 0. Verificar as premissas antes de escrever a correção

- [x] 0.1 Confirmar o HEAD de `develop` e que `M1`–`M5` seguem como no `proposal.md` (verificado em
      `d4ae47d`). Se algum já estiver corrigido, registrar `NOT_APPLICABLE` com o commit e parar.
- [x] 0.2 Conferir no schema (migrations Flyway) que `tb_treino_planejado.plano_semanal_id` é
      `NOT NULL` (premissa 1) num banco local migrado, olhando `V1:149` e `V45:406`. Se não for, **parar
      e apresentar** — o `join` esconderia linha órfã. Ambiente remoto: ver V2.
- [x] 0.3 Medir os dois caminhos indiretos (questão aberta 1): `GET /me/aderencia` conta planejado de
      plano não visível? O "planejado" de `AtletaWorkoutAnalysisServiceImpl` pode vir de plano não
      visível via conciliação? Registrar o resultado no `proposal.md`. **Não corrigir aqui**:
      confirmado, o achado vai ao Hermes para qualificação.
- [x] 0.4 `grep` de `findByAtletaIdAndDataBetween` em `src/main`: confirmar que os chamadores são os
      de seis classes: duas do atleta (`AtletaTreinoHojeServiceImpl`, `AtletaProgressServiceImpl`) e as
      quatro do treinador ou do sistema listadas no proposal.
- [x] 0.5 (`PM-1`) Inventário de toda entrada em que o atleta alcança um `TreinoPlanejado` por ID
      (começar por `TreinoRealizadoController`: `marcar-realizado`, `marcar-perdido`). Para cada uma,
      registrar se checa aprovação. Os dois de `TreinoRealizadoController` estão no escopo (`A3b`); qualquer
      outra entrada encontrada: **parar e apresentar**, sem ampliar.
- **Validação:** premissas 1 e 2 e a questão aberta 1 respondidas por escrito; `./mvnw clean test`

## 1. Predicado único

- [x] 1.1 Teste de repositório `TreinoPlanejadoVisibilidadeAtletaTest` (vermelho): `N1`, `N2`
      parametrizado nos 15 dias, `N4`, `N5` (`REJEITADO`), `N6`, `N8`, `N9`. Em `N9`, consultar o atleta
      **dono** do treino com outro tenant, para o teste falhar se o filtro de tenant sair.
- [x] 1.2 Constante `PlanoSemanalRepository.VISIVEL_AO_ATLETA` (design `D1`);
      `findVisiveisParaAtletaOrderBySemanaInicioDesc` passa a usá-la.
- [x] 1.3 `TreinoPlanejadoRepository.findVisiveisParaAtletaNoPeriodo` (design `D2`), com javadoc de
      contrato (idempotência, side effects, tenant).
- [x] 1.4 Javadoc de aviso em `findByAtletaIdAndDataBetween`.
- **Validação:** 1.1 verde; `PlanoSemanalVisibilidadeAtletaTest` verde sem alteração;
  `./mvnw clean test`

## 2. Superfícies do atleta

- [x] 2.1 IT `AtletaTreinoNaoAprovadoIT` (vermelho): `A1` (`GET /me/treinos/hoje`), `A2`
      (`GET /me/home`), os dois também com plano `REJEITADO` (`N5`), `A3` (`POST /me/treinos/hoje/pular`: exceção de domínio, linha relida com
      `status_treino`, `motivo_pulo` e `pulado_em` inalterados, contador sem incremento), e `A4` com
      plano `APROVADO`.
- [x] 2.2 `AtletaTreinoHojeServiceImpl.planejadoDeHoje` usa a consulta nova (cobre leitura e pulo,
      design `D3`).
- [x] 2.3 `AtletaProgressServiceImpl.getHome` usa a consulta nova.
- [x] 2.4 Migrar os stubs de `AtletaTreinoHojeServiceImplTest` e `AtletaProgressServiceImplTest` para
      o método novo; onde havia `never()` sobre o antigo, manter sobre os dois. Em
      `AtletaProgressServiceImplTest`, afirmar a janela pedida (`hoje` a `hoje+14`, `N10`).
- **Validação:** 2.1 verde (comando de IT); `./mvnw clean test`

## 3. Outras escritas do atleta: por ID (`A3b`) e registro manual (`A3c`)

- [x] 3.1 IT `TreinoPorIdNaoVisivelIT` (vermelho): atleta dono + plano não visível → `404` em
      `marcar-realizado` e `marcar-perdido`, linha inalterada, nenhum realizado criado (`N3b`);
      treinador nas mesmas condições → funciona (`N3c`); atleta + plano `APROVADO` → funciona;
      `VISUALIZADOR` + plano não visível → `404` (`N3f`); `externalId` já existente + plano não
      visível → `404` (`N3g`); ID de treino oculto de outro atleta, nos dois endpoints → status e corpo
      iguais aos de ID inexistente (`N3h`); `externalId` de atleta de outro tenant → `404` (`N3i`).
- [x] 3.2 `TreinoPlanejadoRepository.existsVisivelParaAtleta` com a constante de `D1`.
- [x] 3.3 `AuthenticatedAtletaResolver.atuaComoTreinador()`, gate em `TreinoServiceImpl` e nova ordem em
      `addTreino` (design `D6`), com teste unitário do método novo.
- [x] 3.4 Testes de `A3c` (vermelhos): casos de `findFirstForManualMatch` em
      `TreinoPlanejadoVisibilidadeAtletaTest` e IT `RegistroManualNaoVisivelIT` (`N3d`, `N3e`).
      O IT também afirma que o realizado manual fica fora de
      `findByAtletaIdAndDataTreinoAndStatusSincronizacao(PENDENTE)`, a busca do job diário.
- [x] 3.5 `findFirstForManualMatch` filtra pela constante de `D1` (design `D7`); javadoc atualizado.
- [x] 3.6 Ajustar os testes existentes que fixam o comportamento antigo, sem afrouxar o que protegem:
      - `TreinoPosseAtletaAccessIT`: as duas fixtures de plano passam a `APROVADO`.
      - `TreinoServiceImplTest.retornaDuplicado`: **mantém** a proteção (devolve o existente, sem
        ingestão nem pós-processamento), agora com atleta do tenant; sai só o `never()` sobre a busca do
        atleta. Acrescentar o caso do treinador repetindo com planejado existente.
      - `TreinoServiceTenantTest.addTreino_buscaDuplicidade_usaAtletaIdParaIsolamento`: com atleta no
        tenant, a busca usa `externalId` + `atletaId`. Teste novo, separado: sem atleta no tenant, a
        duplicidade não é consultada.
      - Stub de `atuaComoTreinador()` = `true` em `TreinoServiceImplTest` (`rejeitaRealizado`,
        `idempotenteQuandoJaPerdido`, `marcaSemPlanoSemanal`, `marcaComPlanoSemanal`,
        `chamaProvaResultadoSyncerAoVincular`) e em
        `TreinoServiceTenantTest.addTreino_treinoPlanejadoDoTenantCorreto_buscaComTenantId`.
      - Teste unitário novo do `404` nos dois métodos: não treinador e treino não visível.
- **Validação:** 3.1, 3.4 e `TreinoPosseAtletaAccessIT` verdes (comando de IT);
  `TreinoPlanejadoManualMatchProvaTest` e `AtletaTreinoServiceImplTest` verdes sem alteração; `./mvnw clean test`

## 4. Ponto único e documentação

- [x] 4.1 Teste estrutural `VisibilidadeAtletaPredicadoUnicoTest` (`A6`).
- [x] 4.2 Corrigir o javadoc de `findVisiveisParaAtletaOrderBySemanaInicioDesc` e de
      `PlanoService.buscarPlanoPorAtleta` (design `D5`). Não tocar `PlanoReviewStatus` nem o
      `@Operation` do controller.
- [x] 4.3 Inspeção de `A7`: `getTreinoHoje` e `getHome` seguem `@Transactional(readOnly = true)` e sem
      escrita nova.
- **Validação:** `./mvnw clean verify` (inclui `A8`/`SEC-06` e `A9`)

## Validação pós-deploy

**Estado:** VALIDATED

Depende de autorização específica do fundador. Nenhum gap se encerra com o merge.

- [x] V1 — Critério `A1`/`A2`/`A3` · Ambiente: testes do Railway (`develop`) · Componente:
      `menthoros-backend`. Com atleta e plano **sintéticos** em `AGUARDANDO_REVISAO` (sem
      `motivo_reabertura`) e treino na data de hoje: `GET /me/treinos/hoje` responde "dia sem treino",
      `GET /me/home` não traz o treino em `proximoTreino`, `POST /me/treinos/hoje/pular` falha e a
      linha permanece `PENDENTE`; `PATCH .../marcar-perdido` com o ID
      e token do atleta responde `404` (`A3b`); `POST /me/treinos` com a mesma data
      e tipo grava o realizado e deixa o planejado `PENDENTE` (`A3c`). Aprovar o plano e repetir a leitura: o treino
      aparece (`A4`).
  - critério: A1, A2, A3, A3b, A3c, A4 · ambiente: testes do Railway (`develop`) · componente: `menthoros-backend`
  - SHA ou versão: `c7dce3d` (merge do PR #286, o mesmo da V2) · data: 2026-12-12
  - resultado: aprovado · evidência: atleta Leandro (`ab0480aa…`, develop), plano `0d22b4fe…` em
    `AGUARDANDO_REVISAO` sem reabertura, planejado `2c6cb118…` REGENERATIVO em 2026-12-12.
    A1 `GET /me/treinos/hoje` → 204; A2 `GET /me/home` → 200 sem `proximoTreino`;
    A3 `POST /me/treinos/hoje/pular` (`SEM_TEMPO`) → 422 "Não há treino planejado para hoje";
    A3b `PATCH /treinos/2c6cb118…/marcar-perdido` (token do atleta) → 404;
    A3c `POST /me/treinos` REGENERATIVO 2026-12-12 → 201 (realizado `a1f60c1d…`); leitura do coach
    (`GET /coach/planos/revisao?status=AGUARDANDO_REVISAO`) mostrou o planejado ainda `PENDENTE`
    depois de A3 e A3c. A4: `POST /coach/planos/0d22b4fe…/aprovar` → 200 `APROVADO`; em seguida
    `/me/treinos/hoje` → 200 com o `2c6cb118…` e `/me/home` com `proximoTreino` de 2026-12-12.
  - responsável: Leandro (fundador, logins) + agente (chamadas pelo browser) · limitações: atleta e
    plano são do ambiente de testes, não recém-criados (plano montado em 12-12 com dias de treino
    alterados e restaurados); 1ª chamada do A3 deu 400 por motivo fora da lista, repetida com
    `SEM_TEMPO`; o realizado sintético `a1f60c1d…` ficou no histórico do atleta em `develop`;
    `GET /coach/planos/pendentes` respondeu 500 na sessão do coach (fora do escopo, não investigado).
- [x] V2 — Premissa 1 · Ambiente: testes do Railway (`develop`), antes da promoção a `main` · Componente:
      banco do `menthoros-backend`. Com autorização do fundador, consulta somente leitura: nenhuma linha
      de `tb_treino_planejado` com `plano_semanal_id` nulo.
      **Registro (2026-12-12 10:18 UTC, autorizado pelo fundador):** banco do ambiente de testes, sessão
      `read_only = on`, backend em `c7dce3d` (merge do PR #286). `0` de `17` linhas com `plano_semanal_id`
      nulo; a coluna é `NOT NULL` no schema (`is_nullable = NO`). Premissa 1 confirmada.
