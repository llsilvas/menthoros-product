# Tasks — add-injury-clearance-flow

Fatia A (M). As telas e leituras do atleta são a fatia B, `refine-injury-clearance-ux`.
`add-injury-clearance-coach` está arquivada (03/12) e a regra de liberação está em `develop`.
`add-pain-attention-signal` tem código em `develop` e só validação operacional pendente: é rebase,
não bloqueio; a busca de realizados com `sensacoes` (`findWithSensacoesForPainWindow`) já existe.
Dependências de front registradas em 18/12: só a 4.3c (texto do `409`) espera o merge de
`fix-atleta-edit-save-error` (spec v6, implementação ainda não autorizada); o resto do bloco 4 não
depende dela. A 4.2c (CA23) inclui o `observacoes` do check-in inline, sem change à parte.

## 0. Bloqueante

- [x] 0.1 LGPD: confirmar que o consentimento de dados sensíveis do onboarding cobre texto livre de
      lesão enviado ao provedor de LLM (decisão do founder). verify: decisão escrita no proposal;
      sem ela, não iniciar o bloco 2. **Decidido em 03/12:** cobre, desde que a Política informe o
      uso. Isso vira a change `update-privacy-policy-injury-report`.
- [x] 0.2 Gate de deploy, não de implementação: `update-privacy-policy-injury-report` publicada em
      `production` antes do deploy que habilita o relato do atleta (blocos 2 e 4). Implementar e
      mergear em `develop` pode seguir antes. — 05/12: Política `2026-12-04` em `production`
      (front#244, backend#279)
- [x] 0.3 Promover `specs/` do staging (`athlete-injury-clearance`, `coach-injury-attention`) para
      `openspec/changes/add-injury-clearance-flow/specs/`, com as decisões de 16/12. verify: `verify.py`
      do staging 100% PASS.

## 1. Persistência e regra compartilhada (backend)

- [x] 1.1 Migration `V125__create_injury_event.sql` (D1; V124 é `add_derived_review_fields` em
      `develop`; revalidar no PR). `created_at` com default `clock_timestamp()`, não `NOW()` (16/12).
      verify: `./mvnw clean verify`
      sobe o Flyway nos `*IT`. **Feito (16/12, `871af54`):** `InjuryEventMigrationTest`, 4 testes.
- [x] 1.2 Entidade `InjuryEvent` + enums (`InjuryEventKind`, `InjuryAuthorRole`,
      `ClearanceSignal`, `ClearanceRequestStatus`) + repositório com queries tenant-scoped, mais
      `findByIdAndTenantIdForUpdate` em `AtletaRepository` (D7, `SELECT ... FOR UPDATE`).
      O vínculo de usuário não ganha query travada: usa `AtletaRepository.lockRow` e `entityManager.refresh`, nessa ordem (D7, rodada 6; corrigido na 2.5, ver 2.2b).
      O repositório nasce com as três leituras do episódio aberto, usadas pela 2.2, pela 3.1 e pela
      3.2: (a) "há `REPORTED` do atleta sem `ACKNOWLEDGED`/`CLEARED`/`CLEARANCE_DECLINED` posterior
      no episódio aberto" (o predicado `LESAO_REPORTADA` em aberto), (b) o último pedido do episódio
      com o `request_status` (para o `409 SEM_PEDIDO_PENDENTE` da liberação depois de recusa), e
      (c) os eventos do episódio depois do último `CLEARED` (sem limite de idade, `tenant_id` no
      `WHERE`). A 2.2 usa (a) e (b) direto do repositório — não depende da 3.1.
      `created_at` fica `insertable = false, updatable = false` (vem do banco) e a ordem das queries
      é por ele (D1, 16/12).
      verify: `@DataJpaTest` do índice `uk_injury_event_pending`, da trava de linha, dos três
      predicados e de dois inserts na mesma transação com `created_at` distintos.
- [x] 1.3 Extrair `InjuryClearanceRule.apply(Atleta, LocalDate hoje)` de `updateAtleta` (D3) sem
      mudar comportamento, e **parar de copiar o texto livre** para `historicoLesoes`: a linha
      passa a ser só `<data> — <tipo>` (D3, 16/12). Os testes de `AtletaServiceImplTest` que
      afirmam `data — descrição` (`liberaLesao`, `preservaHistorico`, `quebraDeLinhaViraEspaco`,
      `CA3`, `CA4b`) são reescritos com o valor novo esperado (`<data> — liberada` /
      `<data> — descrição sem lesão ativa`); a asserção não é removida nem afrouxada. O golden de
      prompt não muda (lê `descricaoLesao`).
      verify: testes da `add-injury-clearance-coach` verdes, com as asserções novas + teste de
      que o histórico não contém a descrição.

## 2. Serviço e endpoints

- [x] 2.1 `InjuryClearanceService`: `report`, `requestClearance`, `confirm`, `decline`,
      `acknowledge`, com JavaDoc de idempotência/efeitos/tenant. Todas as cinco escritas leem o
      `Atleta` com `SELECT ... FOR UPDATE` (D7, 16/12) e fazem `@CacheEvict` de `atletas`,
      `atletas-list` e `metadados-atleta` (D5) — não só reporte e confirmação. Uma única
      ciência cobre todos os `REPORTED` pendentes do episódio. `confirm` grava `author_user_id` =
      `sub` do JWT (`author_role = COACH`); `report`/`requestClearance` gravam o usuário do atleta
      (`ATHLETE`) (D1). Testes CA1, CA4–CA10 e o teste de cache das cinco escritas.
      verify: `./mvnw test -Dtest=InjuryClearanceServiceImplTest`.
- [x] 2.2 `updateAtleta` grava `CLEARED` e resolve o pendente na transição (D3, CA16); transição e
      `confirm` com `LESAO_REPORTADA` em aberto → `409 LESAO_REPORTADA_NAO_VISTA` (D7, CA15); o
      `updateAtleta` lê com `SELECT ... FOR UPDATE` em toda edição, não só na transição (o payload
      traz `temLesao` inteiro) e o `confirm` também (D7, ADR-0016). O predicado de "reporte em
      aberto" e o "último pedido do episódio" vêm das queries da 1.2, não de avaliador da fila;
      `confirm` sem `PENDING` com último pedido `DECLINED` → `409 SEM_PEDIDO_PENDENTE` (D6).
      verify: teste unitário (bloqueia sem ciência; libera depois da ciência; liberação após recusa
      dá `SEM_PEDIDO_PENDENTE`, CA34; episódio sem pedido libera).
- [x] 2.2b `concluirOnboarding` com perfil `COMPLETO` não copia os campos de lesão (D8, CA14); na
      primeira conclusão copia a lesão do rascunho só se o atleta não tem lesão ativa (nunca vira
      `true → false`); lê o atleta com `SELECT ... FOR UPDATE` nas duas situações e ganha o
      `@CacheEvict` de `atletas`, `atletas-list` e `metadados-atleta` (D5, D8). **Para o chamador
      atleta, `validarPosseOuCoach` (`:266`) já carregou o `Atleta` no contexto** (o resolver junta a
      transação): a trava é `atletaRepository.lockRow` seguido de `entityManager.refresh(atleta)` (`refresh(atleta, PESSIMISTIC_WRITE)` não serve: no `Atleta` o Hibernate lê (com JOIN) antes de travar, em outro SELECT (follow-on locking, HHH000444), e devolve o estado anterior ao commit concorrente (reproduzido na 2.5, `InjuryClearanceConcurrencyIT`)) logo depois de
      `findByIdAndTenantId` (`:267`) e antes dos setters (`:287`); para o coach, a leitura com
      `FOR UPDATE` basta (D7, rodada 7).
      verify: teste unitário de autoliberação recusada + teste de concorrência com `POST /me/lesao`
      em duas transações (2.5), **rodado com o chamador atleta** (o caminho do resolver) e com o
      coach, em uma única transação que lê, recebe o reporte commitado por outra e conclui.
- [x] 2.2c `deleteAtleta` ganha `@Transactional`, que cobre as três escritas, e anonimiza os textos:
      `tb_injury_event.text = null` (padrão do ledger), `descricaoLesao = null` e
      `historicoLesoes = null` em `tb_atleta`, e os mesmos dois campos em
      `tb_perfil_onboarding_atleta` (rascunho de onboarding, que o `OnboardingMapper` devolve)
      (CA31 e CA33, 16/12 rodada 2). Ordem (rodada 5): (a) as três escritas; (b) o encerramento do
      contrato ativo (`findActiveContract`/`end`; `AthleteContractService.end` é `@Transactional`
      `REQUIRED` e junta a transação do delete); (c) a chamada a
      `llmCallLedger.anonimizarRespostasDoAtleta` por último e **fora** da garantia: o writer roda em
      `REQUIRES_NEW` e `LlmCallLedger.anonimizarRespostasDoAtleta` captura toda exceção, loga `warn` e
      nunca lança — falha no ledger não reverte nada e fica no log (log-only; retry é outra change).
      Idempotente dos dois lados (`responseJson is not null`, e `deleteAtleta` pode rodar de novo)
      (D3, rodada 5). verify: teste unitário dos campos nas três tabelas; o rascunho continua
      existindo com os dois campos nulos; teste de falha no ledger: as três escritas e o fim do
      contrato permanecem, o atleta fica `INATIVO`, sobra aviso no log e uma nova chamada fecha o que
      faltou.
- [x] 2.2d Os outros escritores de `tb_atleta` preservam a lesão reportada (D7 rodadas 4 e 5, CA36):
      no aceite de convite (`AthleteInviteServiceImpl`), a trava entra só na releitura
      (`findByIdAndTenantIdForUpdate`), dentro do `transactionTemplate` que já tem — depois do claim
      (`:211`) e das chamadas ao Keycloak; no vínculo de usuário do primeiro acesso
      (`UsuarioSyncServiceImpl.vincularAtletaSeNecessario`), a leitura continua **sem trava** (roda
      em toda requisição de `ATLETA`; ver comentário `:124-127` sobre o incidente de pool) e o serviço
      só faz `lockRow` e `entityManager.refresh(atleta)` quando `atleta.getUsuario() == null`,
      confere que `usuario` ainda é `null` e grava (trava e refresh, não consulta com lock: a entidade já está no contexto e a consulta devolveria o estado velho; e o `refresh` com lock leria antes de travar; D7, rodadas 6 e 9). Atleta já vinculado
      não toma lock. As duas atualizações em
      massa de `ativo` ficam fora (escrevem só `ativo`).
      verify: teste unitário de que o aceite e o vínculo preservam `temLesao` e `descricaoLesao` do
      atleta; teste do caminho sem trava (atleta já vinculado não chama `lockRow` nem `refresh`); teste de
      **uma única transação** que lê o atleta, recebe um reporte commitado por outra transação e só
      então vincula: o estado relido vem do banco e `temLesao`/`descricaoLesao` permanecem (um teste
      com duas transações separadas passaria sem pegar o bug) + teste de concorrência com
      `POST /me/lesao` (2.5).
- [x] 2.3 Endpoints `/me/lesao`, `/me/lesao/sinal-liberacao` (`ATLETA`) e `/{id}/lesao/liberacao`,
      `/{id}/lesao/sinal-liberacao/recusa`, `/{id}/lesao/ciencia` (`TECNICO`/`ADMIN`, **sem
      `@RequireTenant`**: o `404` vem de `findByIdAndTenantId`, D6), DTOs record,
      `@Operation`/`@ApiResponses`, `409` com `code` (D6: exceção e handler novos, `code` no corpo:
      `SEM_LESAO_ATIVA`, `PEDIDO_JA_PENDENTE`, `SEM_PEDIDO_PENDENTE`, `LESAO_REPORTADA_NAO_VISTA`;
      sem `LESAO_JA_ATIVA`; ciência idempotente `204` sem reporte aberto). Contrato de resposta
      (D6, 16/12): `POST /me/lesao` → `200` com `{temLesao, descricaoLesao}`; os outros quatro →
      `204` sem corpo. Os cinco num controller
      novo `InjuryClearanceController` em `/api/v1/atletas`, com `@PreAuthorize` por método; o `/me`
      resolve o atleta pelo `AuthenticatedAtletaResolver` **no controller, fora da transação do
      serviço**, e passa só o `atletaId` (dentro de uma transação aberta o resolver carrega o
      `Atleta` e a trava devolveria a instância velha; D7, rodada 7) (sem tocar `AtletaController` nem
      `AtletaProgressController`). `author_user_id` sai do `sub` do JWT nos cinco (nunca o
      `atleta_id`, D1): `AuthenticatedPrincipalResolver.getCurrentSubject()` devolve `String`, e o
      serviço converte com `UUID.fromString`, como `UsuarioSyncServiceImpl` já faz para o
      `Usuario.id` (o `AuthenticatedAtletaResolver` só devolve o `atletaId`). Um `sub` que não é UUID
      é token quebrado: lança `SubjectInvalidoException` (nova), com handler novo no
      `GlobalExceptionHandler` → `400` e mensagem fixa, sem ecoar o `sub` (não usar
      `IllegalArgumentException`: o handler atual devolve `ex.getMessage()` cru com o valor do `sub`),
      e nada é gravado. Os cinco chamam o serviço que faz o `@CacheEvict` (D5).
      verify: `@WebMvcTest` + `*IT` com `jwt()` para CA11 e CA12 (afirmando o `author_user_id` do
      token no evento).
- [x] 2.5 Teste de concorrência (D7, ADR-0016): duas transações, a segunda espera a trava.
      Reporte x liberação: reporte que entra antes → liberação `409 LESAO_REPORTADA_NAO_VISTA`;
      liberação que entra antes → reporte cria episódio novo. Sinal x liberação: pedido que entra
      antes → liberação resolve o `PENDING` como `CONFIRMED`; liberação que entra antes → pedido
      responde `409 SEM_LESAO_ATIVA` e não sobra `PENDING` órfão. Recusa x liberação (CA35): a que
      commita primeiro decide e a segunda responde `409 SEM_PEDIDO_PENDENTE`; liberação depois de
      recusa já commitada (CA34) responde `409 SEM_PEDIDO_PENDENTE` sem gravar `CLEARED`.
      `concluirOnboarding` x reporte, com o chamador atleta e com o coach: a conclusão não apaga a
      lesão reportada. Aceite de convite x
      reporte (CA36): o aceite e o vínculo de usuário no primeiro acesso (`usuario == null`) não
      sobrescrevem a lesão reportada; atleta já vinculado não toma lock.
      Sem `@Version` em `tb_atleta`.
      verify: `@SpringBootTest` com duas threads/transações para os cinco pares, em Postgres real
      (Testcontainers, já no `pom.xml`): o lock e o `READ_COMMITTED` não são reais em H2. O mesmo vale
      para os testes de trava da 2.2b e da 2.2d.
- [x] 2.6 `AtletaHomeDto` + `AtletaProgressServiceImpl.getHome`: `temLesao` e `descricaoLesao`
      (D11, CA27), omitindo `descricaoLesao` quando não há lesão ativa; sem endpoint novo, sem
      observação do treinador. verify: teste do `AtletaProgressServiceImpl.getHome` + contrato do
      `@WebMvcTest` de `/me/home`.

## 3. Fila de atenção

Feita em 12-18, backend `17de955` e `0fd02e8`; `./mvnw clean verify` verde (15824 unitários + 427 IT).
Desvios: `evaluateClearanceRequest` recebe a evidência de dor como `Supplier` (só roda com pedido
pendente); `CoachAttentionItemOutputDto` manteve o construtor de 9 argumentos (`motivos =
[primaryReason]`) para não quebrar os callers; a 3.3 virou regra ArchUnit
(`CoachInjuryNoteNeverInPromptArchTest`), no padrão do `AthleteCommentNeverInPromptArchTest`.

- [x] 3.1 `MotivoAtencao` +`LESAO_REPORTADA`(60) +`LIBERACAO_SOLICITADA`(15); avaliadores puros (D2)
      consumindo as queries do episódio aberto da 1.2 (não reescrever a query aqui).
      `LIBERACAO_SOLICITADA` com severidade `ALTA` (o corte da fila é `>= ALTA`, D2, 16/12).
      verify: testes do `CoachAttentionSignalEvaluator`; item do pedido passa pelo corte de
      `CoachAttentionQueueServiceImpl`.
- [x] 3.2 `montarItem` com os dois sinais e evidências (CA2, CA3, CA6, CA8, CA17), só com eventos do
      episódio aberto (D2); com os dois no mesmo atleta, `primaryReason = LESAO_REPORTADA` e as
      evidências dos dois no mesmo item (D2, 16/12). `CoachAttentionItemOutputDto` ganha `motivos`
      (`List<MotivoAtencao>` com todos os motivos do item, principal primeiro); com `INATIVIDADE`
      (ALTA, peso 20) principal e o pedido presente, o item traz `motivos` com
      `LIBERACAO_SOLICITADA` (D2, CA32). Decidido (16/12): `LESAO_REPORTADA` e
      `LIBERACAO_SOLICITADA` entram em `MOTIVOS_IGNORADOS` do `SugestaoCoachGeneratorJob` (não
      geram sugestão de IA). verify: `./mvnw clean verify` + teste do DTO com `INATIVIDADE`
      principal.
- [x] 3.3 CA13: teste de que a observação do coach não aparece no prompt. verify: teste do
      `AlertasPromptFormatter`/builder.
- [x] 3.4 Evidência de dor (design.md, D2): função pura sobre check-ins e realizados dos últimos 28
      dias, entregue como evidência do item `LIBERACAO_SOLICITADA`. Realizados por
      `findWithSensacoesForPainWindow` com início em hoje − 27, só os com sensações informadas;
      fora do flag do `DOR_RECORRENTE`. CA6. verify: testes da função + `./mvnw clean verify`.

## 3b. Correções das seções 2 e 3 (revisão de 18/12)

Só começam com a spec em READY. Cada task é teste vermelho primeiro, depois o código; `verify` é
`./mvnw clean verify` ao fim de cada uma.

- [x] 3b.1 CA37: `report` e `requestClearance` respondem `404` para atleta `INATIVO`, checando o
      `Atleta` lido com a trava (depois do `lockRow` e do `refresh`), sem evento e sem mexer em
      `temLesao`/`descricaoLesao`. O resolver não muda. verify: teste unitário em
      `InjuryClearanceServiceImplTest` + `@WebMvcTest`/`*IT` dos dois endpoints com atleta `INATIVO`.
- [x] 3b.2 CA38: `CoachAttentionQueueServiceImpl` deixa os itens com `LESAO_REPORTADA` ou
      `LIBERACAO_SOLICITADA` em `motivos` fora do `MAX_ITENS` (hoje `:68`/`.limit` `:129`); o teto conta
      só os demais, ordem por severidade e peso. verify: `CoachAttentionQueueServiceImplTest` com 25
      itens `INATIVIDADE` e um pedido; outro com reporte; e um teste de que o caminho do perfil
      (`getSinaisParaAtleta`, `.limit(limite)` em `:154`) segue com o limite próprio e não passa pelo teto.
- [x] 3b.3 CA43: `evaluateReportedInjury` recebe a `descricaoLesao` e mostra o `text` do último
      `REPORTED`; sem texto, "Descrição anterior" com a `descricaoLesao`; sem nenhuma, só a data.
      verify: `CoachAttentionSignalEvaluatorTest` (texto novo, sem texto, sem nada) + teste da fila.
- [x] 3b.4 CA40: tipo de lesão reconhecido numa fonte única (por exemplo um enum com as palavras que
      casam), consumida por `InjuryClearanceRule.apply` e pelo `AlertasPromptFormatter`;
      `<data> — liberada (<tipo>)` quando casa, `<data> — liberada` quando não; descrição que casa mais de um tipo grava todos,
      na ordem canônica, separados por vírgula (`liberada (canelite, fascite)`). Os testes de
      `AtletaServiceImplTest` e da regra que afirmam a linha são atualizados, sem afrouxar. verify:
      teste da regra (fascite, canelite por "shin splint", tendinite, dois tipos na mesma descrição, sem casamento, sem texto livre
      na linha) + teste do prompt: depois da liberação a precaução continua.
- [x] 3b.5 CA39: `AlertasPromptFormatter` (alerta de lesão ativa e bloco de restrições, `:154` e
      `:295`) usa `PosProvaSemanaAnterior.literalDePrompt` com limite parametrizado (500) e o rótulo de
      dado do atleta. `literalDePrompt` ganha uma sobrecarga `(String, int max)`; a de 1 argumento
      continua e delega com `NOME_MAX = 80` (o record `PosProvaSemanaAnterior` usa a de 1 argumento
      no construtor, e o teste de `nomeProva` segue verde). verify: teste do formatter com texto adversarial (quebras, aspas, instrução, mais
      de 500 caracteres) e texto comum; golden do prompt atualizado só no trecho do rótulo; a regra
      ArchUnit da 3.3 segue verde.

## 4. Frontend

- [x] 4.1 `src/api` (à mão) + tipos: endpoints novos, motivos novos em `types/Coach.ts`, e `motivos`
      no tipo do item da fila (`CoachAttentionItem`). verify: `npm run build`.
- [x] 4.2 Atleta, check-in (design "Atleta · check-in com sinal", "Atleta · lesão nova"): bloco de
      lesão com descrição, aviso de que o plano não muda até o treinador decidir (o ajuste de carga
      é dele), os dois sinais e o botão vermelho "Senti dor ou lesão nova"; sem lesão, só o botão
      e o controle 0–10 de hoje. O bloco lê `temLesao`/`descricaoLesao` do payload da Home (D11);
      a tela de descrição é rota nova do `AthleteLayout` (`/athlete/lesao/nova`), com a aba
      Perfil/Home ativa. Sem escala nova nesta fatia (D10 é da B). Entram na mesma frente: a
      linha fixa "Senti dor ou lesão nova" na Home (visível com o check-in pendente e com o feito,
      um toque para `/athlete/lesao/nova`), a ponte do card com Dores em "fortes" e a ponte do
      feedback pós-treino, que só aparece depois de salvar com a sensação `DOR` (a ponte do card envia o
      check-in pendente antes de navegar, por um `flush()` novo em `useInlineCheckin` que devolve uma Promise
      e resolve na hora sem envio pendente ou com o check-in incompleto (menos de 5 itens: a ponte
      navega direto); CAs 28–30, 41 e 42, design em
      `design/prompt-checkin-sinal-dor.md`).
      verify: um teste Vitest por CA + `npm run lint && npm run build && npm run test:run`:
      CA28 (linha fixa com check-in pendente e com o feito, um toque abre `/athlete/lesao/nova`);
      CA29 (ponte do card só com Dores em "fortes"); CA30 e CA42 (ponte do feedback só depois de
      salvar com `DOR`, e não aparece antes); CA41 (ponte antes dos 600 ms envia o check-in antes de
      navegar; com o envio falhando navega mesmo assim; com o check-in incompleto navega direto, sem
      envio); bloco de lesão no check-in lendo `temLesao`/`descricaoLesao` do payload (D11).
- [x] 4.2c Check-in inline da Home não apaga dor (item 11, CA23): campo que o atleta não editou vai
      com o valor já salvo em `checkinHoje`, não remapeado para 3 níveis
      (`useInlineCheckin.ts`, `inlineCheckinMapping.ts`). Mecanismo: o hook guarda o valor bruto de cada
      campo vindo de `checkinHoje`, e `selecaoParaInput` recebe o conjunto dos campos que o atleta tocou
      na sessão; campo fora do conjunto vai com o valor bruto, campo dentro vai remapeado dos 3 níveis;
      sem `checkinHoje` nada muda. O `observacoes` de `checkinHoje` segue o mesmo caminho: vai de volta no
      envio, porque hoje o inline manda só os 5 campos e o backend grava `observacoes = null`
      (`CheckinProntidaoServiceImpl.java:75`); `CheckinProntidaoInput` já tem o campo opcional, então
      não há mudança de contrato nem de backend (18/12).
      verify: teste Vitest (editar o sono com
      `doresMusculares = 5` salvo mantém 5; editar a própria dor envia o nível escolhido; editar o sono mantém o `observacoes` salvo) + gate do front.
- [x] 4.2d Correções do QA (19/12). Front: `useInlineCheckin` guarda só as edições ainda não salvas sobre o
      último check-in salvo (edição que falhou ou dor salva pelo modal não é mais sobrescrita, CA23) e envia
      um POST por vez (CA41); a ponte de dor ignora o segundo toque; `conflictCode` só aceita os códigos
      conhecidos e vai para `src/utils`. Backend: `historicoLesoes` neutralizado no prompt (D13); `CHECK` na
      V125 (`request_status` só em `CLEARANCE_REQUESTED`); `registrarLiberacaoPeloCadastro` exige a
      transação do chamador (`MANDATORY`). verify: um teste por correção + gate dos dois repositórios.
- [x] 4.2e Correções do segundo QA (19/12). Backend: a regra obrigatória de intervalado não leva mais a
      `descricaoLesao` (CA39; golden `com-lesao-ativa` regenerado só nessa linha), o histórico no prompt fica
      nos últimos 2000 caracteres, e "Reportada em", "Pedido em" e "Lesão desde" saem no dia de Brasília.
      Front: o toque pendente é enviado ao sair da Home e antes de "Mais detalhes"; a falha no primeiro
      check-in do dia mantém as respostas, com "Tentar novamente"; o modal não perde o que foi digitado quando
      a Home renderiza de novo. verify: um teste por correção + gate dos dois repositórios.
- [x] 4.3d Detalhes do design que faltavam (19/12). Coach: o card diz o efeito de "Ciente" e de "Liberar"
      (sem prometer 30 dias: depende de `PLANNER_ENGINE_ENABLED`), exemplo e legenda na observação, selo
      "Modo seguro" no cabeçalho quando há reporte ou pedido em aberto, e a evidência do pedido traz "Lesão
      registrada" e "Lesão desde". Atleta: exemplo no campo do reporte; no check-in com lesão ativa, o estado
      vem antes dos cinco sinais e o pedido de volta depois, com "Estou sem dor" em destaque. verify: testes
      do avaliador, do card e da Home + E2E `liberacao-lesao`.
- [x] 4.3 Coach, Inbox: `REASON_LABEL`/`MOTIVO_TEXTO`, "Ciente" quando `motivos` contém
      `LESAO_REPORTADA` (design "Coach · dor reportada com Ciente"), decisão ("Manter restrição" /
      "Liberar" com observação opcional) quando `motivos` contém `LIBERACAO_SOLICITADA`, em
      qualquer posição do `primaryReason` (CA32, CA44; teste com `INATIVIDADE` principal) e a ajuda no
      `AtletaDialog`. Sem dependência de outra change. verify: testes do Inbox para "Ciente",
      "Manter restrição" (com e sem observação) e "Liberar", com `INATIVIDADE` principal + gate do
      front.
- [x] 4.3c (PR #252 mergeado em 2026-12-19) Coach, texto do `409 LESAO_REPORTADA_NAO_VISTA` no `AtletaDialog` (CA45). **Pré-condição:**
      merge de `fix-atleta-edit-save-error`, que entrega `describeAthleteSaveError`
      (`{ message, code }`) e o `ApiError` intacto até o `catch` do diálogo; esta task não reimplementa
      o tratamento do erro, só mapeia o `code` para o texto. O caminho é o do treinador:
      `/coach/athletes`, `CoachAthletesPage.salvarAtleta` + `AtletaDialog` (`/atletas`, `AtletasList` +
      `useCrud`, é o do `ADMIN`; o `AtletaDialog` é o mesmo, então o texto vale lá também, sem teste
      próprio). Segurança não depende dela: o backend já barra a liberação com `409` (CA15). Se a
      `fix-atleta-edit-save-error` não estiver mergeada quando as demais tasks fecharem, a 4.3c fica
      adiada nesta lista com esse motivo e a change segue para o merge (a lacuna é só de mensagem).
      Dono: sessão de engenharia da change, com a autorização da `fix-atleta-edit-save-error` decidida
      pelo fundador; prazo: reavaliar na 5.4 (revisão semanal do piloto) e, se
      a `fix-atleta-edit-save-error` seguir sem autorização, abrir a 4.3c como follow-up próprio antes
      do arquivamento (a regra de arquivamento não aceita task de código pendente sem registro).
      verify: `AtletaDialog.test.tsx` com `409`/`code = LESAO_REPORTADA_NAO_VISTA` (mostra o texto, não
      fecha, mantém os valores) + teste da `CoachAthletesPage` com o mesmo `409` (não dá o
      salvamento como feito) + gate do front.
- [x] 4.4 E2E: atleta pede liberação → item `LIBERACAO_SOLICITADA` na fila → coach decide no card
      → lesão liberada e o item sai da fila. Mecanismo: spec novo em `tests/e2e/coach/`, no padrão dos
      vizinhos (`autenticarComPkce`, `page.route` sobre `/api/v1/...`, roteamento real por hash). Duas
      sessões = dois `browserContext` no mesmo teste (atleta e coach), cada um autenticado pelo
      fixture; os mocks de rede dos dois leem e escrevem um objeto de estado em memória criado dentro
      do teste (reporte, pedido, decisão), o que isola execuções paralelas: não há dado compartilhado
      entre testes. Limite aceito: sem backend real, o E2E prova o fluxo do front (rotas, estado,
      chamadas), não o contrato; o contrato é das `*IT` do backend e da 5.1. Se faltar o fixture de
      papel `ATLETA`, registrar a 4.4 como adiada com o motivo (regra do `CLAUDE.md` do front).
      verify: `E2E (Playwright)` verde.

## 5. Validação local

- [x] 5.1 Homelab (leitura): eventos e fase do plano depois de um ciclo reporte → pedido →
      liberação. Esperado: `tb_injury_event` com `REPORTED` (autor `ATHLETE`), `CLEARANCE_REQUESTED`
      resolvido como `CONFIRMED` e `CLEARED` (autor `COACH`); `tb_atleta.tem_lesao = false` e
      `data_ultima_lesao` no dia da liberação; `historico_lesoes` com uma linha só `<data> —
      liberada` (ou `liberada (<tipo>)` quando a descrição casa fascite, canelite ou tendinite; CA40); a fila sem `LESAO_REPORTADA` nem `LIBERACAO_SOLICITADA`; a fase do plano em
      `RETURN_TO_TRAINING`.
      Registro 2026-12-19: **aprovado**, com o backend `ab4839f` local em banco descartável (pg17, migrations até a V125),
      tokens de teste e LLM simulado (não houve leitura no homelab). Ciclo por HTTP: reporte, pedido, ciência, liberação. `REPORTED`
      e `CLEARANCE_REQUESTED` (`CONFIRMED`) de `ATHLETE`, `ACKNOWLEDGED` e `CLEARED` de `COACH`; `tem_lesao = false`,
      `data_ultima_lesao = 2026-12-19`, `historico_lesoes = "2026-12-19 — liberada (fascite)"`; fila sem os dois motivos;
      `planner_phase = RETURN_TO_TRAINING`. Recusas conferidas: `409 SEM_LESAO_ATIVA`, `409 LESAO_REPORTADA_NAO_VISTA`,
      `403` do atleta na liberação. A fase só é gravada com `PLANNER_ENGINE_SHADOW=true` (padrão: desligado).

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

Engenharia concluída em 2026-12-20: backend #293 (`45961000`) e front #253 (`e1033e24`) mergeados em
`develop` (ambiente de testes). Promovida a `main` em 2026-12-20: backend #294 (merge 19:01 UTC) e
front #256 (18:59 UTC); `45961000` e `e1033e24` são ancestrais de `origin/main`. **Deploy em
`production` observado — D0 = 2026-12-20:** deployment Railway (GitHub Deployments, ambiente
`robust-expression / production`) do backend `0220c6f7` com status `success` às 19:02 UTC e do front
`844a3041` com `success` às 22:37 UTC; os dois SHAs contêm os da change. O estado segue
`VALIDATION_PENDING` porque a validação abaixo não começou. Prazo da 5.2: 2026-12-27.
**Planner em produção, lido em 2026-12-20** (`railway variables`, serviço `menthoros-backend`, ambiente
`production`): `PLANNER_ENGINE_ENABLED=true`, `PLANNER_ENGINE_SHADOW=true`, `PLANNER_ENGINE_FAIL_OPEN=true`.
Com o planner ligado, o "retomam de forma gradual" do `AtletaDialog` é cumprido pela fase
`RETURN_TO_TRAINING`, e o `SHADOW` ligado grava `planner_phase`, que a 5.2 pode usar como evidência.
Nada a mudar no texto. Nenhuma validação abaixo começou.

- [ ] 5.2 Deploy em `develop` e depois em `main` (sem flag: entra ligada). Esperado em produção
      (leitura no banco): um reporte real do piloto cria `REPORTED` em `tb_injury_event`, o dado
      aparece em `GET /api/v1/atletas/me/home` (`temLesao` e `descricaoLesao`) e o atleta aparece na
      fila com `primaryReason = LESAO_REPORTADA`, severidade `CRITICA`.
  - responsável: fundador · prazo: D0 + 7 dias, com D0 = data do deploy em `main`, registrada aqui quando ocorrer; sem deploy
    em `main` até 2027-01-08, o fundador reavalia o prazo e registra · evidência: IDs dos eventos e o item
    da fila lidos de produção
- [ ] 5.3 Pedido de liberação real do piloto: o item chega no Inbox com severidade `ALTA` e a
      decisão sai no card ("Liberar" ou "Manter restrição"). Esperado: `CLEARANCE_REQUESTED`
      resolvido (`CONFIRMED`/`DECLINED`) e `CLEARED` ou `CLEARANCE_DECLINED` com `author_user_id` do
      treinador; `historico_lesoes` sem texto livre.
  - responsável: fundador + treinador do piloto · prazo: 48 h depois do primeiro pedido · evidência:
    linha do evento e do histórico
- [ ] 5.4 Revisão semanal do piloto: casos reportados um a um (N pequeno), tempo até a decisão e
      pedidos decididos em < 48 h; registrar no `proposal.md`.
  - responsável: fundador · prazo: toda segunda-feira a partir de D0 + 7 dias, até o gate da fatia B (que só entra com uso
    comprovado)
- [ ] 5.5 Atualizar a spec com o que divergiu.
  - responsável: sessão de engenharia, depois da 5.4
- [ ] 5.6 Métricas de tempo (proposal, "Métrica de sucesso"): medidas só pelos eventos de
      `tb_injury_event`. `PlanoSemanal` não mapeia `updated_at`, e editar o plano não gera evento,
      então a edição do plano não conta como ação.
      Tempo até a primeira ação do treinador (< 24 h): para cada `REPORTED` de `ATHLETE`, o
      `min(created_at)` de um evento com `author_role = 'COACH'` posterior no mesmo episódio
      (`ACKNOWLEDGED`, `CLEARED` ou `CLEARANCE_DECLINED`); sem evento posterior, o caso fica aberto
      e não entra como atendido. Tempo até a decisão do pedido (< 48 h): do `created_at` do
      `CLEARANCE_REQUESTED` ao `created_at` do `CLEARED` ou `CLEARANCE_DECLINED` que fecha aquele
      pedido. Consultas de leitura: o tempo de 24 h sai de
      `min(c.created_at)` com `c.athlete_id = r.athlete_id`, `c.tenant_id = r.tenant_id`,
      `c.author_role = 'COACH'` e `c.created_at > r.created_at`; o de 48 h, do par
      `CLEARANCE_REQUESTED` → `CLEARED`/`CLEARANCE_DECLINED` pelo `resolved_at`/`created_at` do
      mesmo episódio. Casos um a um, não só a mediana.
  - responsável: fundador (query de leitura) · prazo: toda segunda-feira, junto da 5.4; primeira leitura em 7 dias após a 5.3 (data absoluta
    registrada aqui quando a 5.3 ocorrer) · evidência: lista dos casos
    com os dois tempos
- [ ] 5.7 Métrica de valor em 30 dias: atletas liberados sem novo `REPORTED` em 30 dias. A
      reincidência é delimitada à janela: para cada `CLEARED`, conta `REPORTED` do mesmo atleta com
      `created_at` entre o `CLEARED` e `CLEARED.created_at + 30 dias` (não conta o que vier depois
      da janela). Só entra na conta quem teve a janela completa (`CLEARED.created_at + 30 dias <=
      hoje`); quem foi liberado há menos de 30 dias é listado à parte como "em janela" e não entra
      no numerador nem no denominador.
  - responsável: fundador · prazo: D+30 depois da primeira liberação do piloto (data-alvo: 30 dias
    após a 5.3; data absoluta registrada aqui quando a 5.3 ocorrer) · evidência: contagem de liberados (janela completa), de reincidentes e a lista em
    janela

## Cobertura de CA por task

| CA | Task que testa |
|----|----------------|
| CA1, CA4, CA5, CA7, CA10 | 2.1 |
| CA2, CA3, CA17 | 3.2 |
| CA6 | 3.4 (e 3.2) |
| CA8, CA9 | 2.1 (transição) e 3.2 (fila) |
| CA11, CA12 | 2.3 |
| CA13 | 3.3 |
| CA14 | 2.2b e 2.5 |
| CA15, CA16 | 2.2 |
| CA23 | 4.2c |
| CA27 | 2.6 |
| CA28, CA29, CA30 | 4.2 |
| CA31 | 2.2c |
| CA32 | 3.2 (DTO) e 4.3 (Inbox) |
| CA33 | 2.2c |
| CA34 | 2.2 (verify) e 2.5 |
| CA35 | 2.5 |
| CA36, CA46, CA47 | 2.2d e 2.5 |
| CA37 | 3b.1 |
| CA38 | 3b.2 |
| CA39 | 3b.5 |
| CA40 | 3b.4 |
| CA41, CA42 | 4.2 |
| CA43 | 3b.3 |
| CA44 | 4.3 |
| CA45 | 4.3c |
