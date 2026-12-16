# Tasks — add-injury-clearance-flow

Fatia A (M). As telas e leituras do atleta são a fatia B, `refine-injury-clearance-ux`.
`add-injury-clearance-coach` está arquivada (03/12) e a regra de liberação está em `develop`.
`add-pain-attention-signal` tem código em `develop` e só validação operacional pendente: é rebase,
não bloqueio; a busca de realizados com `sensacoes` (`findWithSensacoesForPainWindow`) já existe.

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

- [ ] 1.1 Migration `V125__create_injury_event.sql` (D1; V124 é `add_derived_review_fields` em
      `develop`; revalidar no PR). `created_at` com default `clock_timestamp()`, não `NOW()` (17/12).
      verify: `./mvnw clean verify`
      sobe o Flyway nos `*IT`.
- [ ] 1.2 Entidade `InjuryEvent` + enums (`InjuryEventKind`, `InjuryAuthorRole`,
      `ClearanceSignal`, `ClearanceRequestStatus`) + repositório com queries tenant-scoped, mais
      `findByIdAndTenantIdForUpdate` em `AtletaRepository` (D7, `SELECT ... FOR UPDATE`).
      `created_at` fica `insertable = false, updatable = false` (vem do banco) e a ordem das queries
      é por ele (D1, 17/12).
      verify: `@DataJpaTest` do índice `uk_injury_event_pending`, da trava de linha e de dois inserts
      na mesma transação com `created_at` distintos.
- [ ] 1.3 Extrair `InjuryClearanceRule.apply(Atleta, LocalDate hoje)` de `updateAtleta` (D3) sem
      mudar comportamento, e **parar de copiar o texto livre** para `historicoLesoes`: a linha
      passa a ser só `<data> — <tipo>` (D3, 16/12). Os testes de `AtletaServiceImplTest` que
      afirmam `data — descrição` (`liberaLesao`, `preservaHistorico`, `quebraDeLinhaViraEspaco`,
      `CA3`, `CA4b`) são reescritos com o valor novo esperado (`<data> — liberada` /
      `<data> — descrição sem lesão ativa`); a asserção não é removida nem afrouxada. O golden de
      prompt não muda (lê `descricaoLesao`).
      verify: testes da `add-injury-clearance-coach` verdes, com as asserções novas + teste de
      que o histórico não contém a descrição.

## 2. Serviço e endpoints

- [ ] 2.1 `InjuryClearanceService`: `report`, `requestClearance`, `confirm`, `decline`,
      `acknowledge`, com JavaDoc de idempotência/efeitos/tenant e evict de cache (D5); todas as
      escritas leem o `Atleta` com `SELECT ... FOR UPDATE` (D7, 17/12). Uma única
      ciência cobre todos os `REPORTED` pendentes do episódio. Testes CA1, CA4–CA10.
      verify: `./mvnw test -Dtest=InjuryClearanceServiceImplTest`.
- [ ] 2.2 `updateAtleta` grava `CLEARED` e resolve o pendente na transição (D3, CA16); transição e
      `confirm` com `LESAO_REPORTADA` em aberto → `409 LESAO_REPORTADA_NAO_VISTA` (D7, CA15);
      leitura com `SELECT ... FOR UPDATE` nos dois caminhos (D7, ADR-0016).
      verify: teste unitário (bloqueia sem ciência; libera depois da ciência).
- [ ] 2.2b `concluirOnboarding` com perfil `COMPLETO` não copia os campos de lesão (D8, CA14).
      verify: teste unitário de autoliberação recusada.
- [ ] 2.2c `deleteAtleta` anonimiza os textos: `tb_injury_event.text = null` (padrão do ledger),
      `descricaoLesao = null` e `historicoLesoes = null` em `tb_atleta` (CA31, 17/12). verify:
      teste unitário dos três campos.
- [ ] 2.3 Endpoints `/me/lesao`, `/me/lesao/sinal-liberacao` (`ATLETA`) e `/{id}/lesao/liberacao`,
      `/{id}/lesao/sinal-liberacao/recusa`, `/{id}/lesao/ciencia` (`TECNICO`/`ADMIN`, **sem
      `@RequireTenant`**: o `404` vem de `findByIdAndTenantId`, D6), DTOs record,
      `@Operation`/`@ApiResponses`, `409` com `code` (D6: exceção e handler novos, `code` no corpo:
      `SEM_LESAO_ATIVA`, `PEDIDO_JA_PENDENTE`, `SEM_PEDIDO_PENDENTE`, `LESAO_REPORTADA_NAO_VISTA`;
      sem `LESAO_JA_ATIVA`; ciência idempotente `204` sem reporte aberto). Contrato de resposta
      (D6, 17/12): `POST /me/lesao` → `200` com `{temLesao, descricaoLesao}`; os outros quatro →
      `204` sem corpo. Os cinco num controller
      novo `InjuryClearanceController` em `/api/v1/atletas`, com `@PreAuthorize` por método; o `/me`
      resolve o atleta pelo `AuthenticatedAtletaResolver` (sem tocar `AtletaController` nem
      `AtletaProgressController`).
      verify: `@WebMvcTest` + `*IT` com `jwt()` para CA11 e CA12.
- [ ] 2.5 Teste de concorrência reporte x liberação (D7, ADR-0016): duas transações, a segunda
      espera a trava. Reporte que entra antes → liberação `409 LESAO_REPORTADA_NAO_VISTA`;
      liberação que entra antes → reporte cria episódio novo. Mesmo teste para sinal x liberação:
      pedido que entra antes → liberação resolve o `PENDING` como `CONFIRMED`; liberação que
      entra antes → pedido responde `409 SEM_LESAO_ATIVA` e não sobra `PENDING` órfão. Sem
      `@Version` em `tb_atleta`.
      verify: `@SpringBootTest` com duas threads/transações.
- [ ] 2.6 `AtletaHomeDto` + `AtletaProgressServiceImpl.getHome`: `temLesao` e `descricaoLesao`
      (D11, CA27), omitindo `descricaoLesao` quando não há lesão ativa; sem endpoint novo, sem
      observação do treinador. verify: teste do `AtletaProgressServiceImpl.getHome` + contrato do
      `@WebMvcTest` de `/me/home`.

## 3. Fila de atenção

- [ ] 3.1 `MotivoAtencao` +`LESAO_REPORTADA`(60) +`LIBERACAO_SOLICITADA`(15); avaliadores puros (D2).
      `LIBERACAO_SOLICITADA` com severidade `ALTA` (o corte da fila é `>= ALTA`, D2, 17/12).
      verify: testes do `CoachAttentionSignalEvaluator`; item do pedido passa pelo corte de
      `CoachAttentionQueueServiceImpl`.
- [ ] 3.2 `montarItem` com os dois sinais e evidências (CA2, CA3, CA6, CA8, CA17), só com eventos do
      episódio aberto (D2); com os dois no mesmo atleta, `primaryReason = LESAO_REPORTADA` e as
      evidências dos dois no mesmo item (D2, 17/12). Decidido (16/12): `LESAO_REPORTADA` e
      `LIBERACAO_SOLICITADA` entram em `MOTIVOS_IGNORADOS` do `SugestaoCoachGeneratorJob` (não
      geram sugestão de IA). verify: `./mvnw clean verify`.
- [ ] 3.3 CA13: teste de que a observação do coach não aparece no prompt. verify: teste do
      `AlertasPromptFormatter`/builder.
- [ ] 3.4 Evidência de dor (design.md, D2): função pura sobre check-ins e realizados dos últimos 28
      dias, entregue como evidência do item `LIBERACAO_SOLICITADA`. Realizados por
      `findWithSensacoesForPainWindow` com início em hoje − 27, só os com sensações informadas;
      fora do flag do `DOR_RECORRENTE`. CA6. verify: testes da função + `./mvnw clean verify`.

## 4. Frontend

- [ ] 4.1 `src/api` (à mão) + tipos: endpoints novos, motivos novos em `types/Coach.ts`.
      verify: `npm run build`.
- [ ] 4.2 Atleta, check-in (design "Atleta · check-in com sinal", "Atleta · lesão nova"): bloco de
      lesão com descrição, aviso de que o plano não muda até o treinador decidir (o ajuste de carga
      é dele), os dois sinais e o botão vermelho "Senti dor ou lesão nova"; sem lesão, só o botão
      e o controle 0–10 de hoje. O bloco lê `temLesao`/`descricaoLesao` do payload da Home (D11);
      a tela de descrição é rota nova do `AthleteLayout` (`/athlete/lesao/nova`), com a aba
      Perfil/Home ativa. Sem escala nova nesta fatia (D10 é da B). Entram na mesma frente: a
      linha fixa "Senti dor ou lesão nova" na Home (visível com o check-in pendente e com o feito,
      um toque para `/athlete/lesao/nova`), a ponte do card com Dores em "fortes" e a ponte do
      feedback pós-treino com a sensação `DOR` (CAs 28–30, design em
      `design/prompt-checkin-sinal-dor.md`).
      verify: teste Vitest + `npm run lint && npm run build && npm run test:run`.
- [ ] 4.2c Check-in inline da Home não apaga dor (item 13, CA23): campo que o atleta não editou vai
      com o valor já salvo em `checkinHoje`, não remapeado para 3 níveis
      (`useInlineCheckin.ts`, `inlineCheckinMapping.ts`). verify: teste Vitest (editar o sono com
      `doresMusculares = 5` salvo mantém 5) + gate do front.
- [ ] 4.3 Coach, Inbox: `REASON_LABEL`/`MOTIVO_TEXTO`, "Ciente" no item `LESAO_REPORTADA`
      (design "Coach · dor reportada com Ciente"), decisão no card do `LIBERACAO_SOLICITADA`
      ("Manter restrição" / "Liberar" com observação opcional), ajuda no `AtletaDialog`, que mostra
      a mensagem do `409 LESAO_REPORTADA_NAO_VISTA`. verify: testes + gate do front.
- [ ] 4.4 E2E: atleta pede liberação → item `LIBERACAO_SOLICITADA` na fila → coach decide no card
      → lesão liberada e o item sai da fila.
      verify: `E2E (Playwright)` verde.

## 5. Validação local

- [ ] 5.1 Homelab (leitura): eventos e fase do plano depois de um ciclo reporte → pedido →
      liberação. Esperado: `tb_injury_event` com `REPORTED` (autor `ATHLETE`), `CLEARANCE_REQUESTED`
      resolvido como `CONFIRMED` e `CLEARED` (autor `COACH`); `tb_atleta.tem_lesao = false` e
      `data_ultima_lesao` no dia da liberação; `historico_lesoes` com uma linha só `<data> —
      liberada`; a fila sem `LESAO_REPORTADA` nem `LIBERACAO_SOLICITADA`; a fase do plano em
      `RETURN_TO_TRAINING`.

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

- [ ] 5.2 Deploy em `develop` e depois em `main` (sem flag: entra ligada). Esperado em produção
      (leitura no banco): um reporte real do piloto cria `REPORTED` em `tb_injury_event`, o dado
      aparece em `GET /api/v1/atletas/me/home` (`temLesao` e `descricaoLesao`) e o atleta aparece na
      fila com `primaryReason = LESAO_REPORTADA`, severidade `CRITICA`.
  - responsável: fundador · prazo: primeira semana do piloto · evidência: IDs dos eventos e o item
    da fila lidos de produção
- [ ] 5.3 Pedido de liberação real do piloto: o item chega no Inbox com severidade `ALTA` e a
      decisão sai no card ("Liberar" ou "Manter restrição"). Esperado: `CLEARANCE_REQUESTED`
      resolvido (`CONFIRMED`/`DECLINED`) e `CLEARED` ou `CLEARANCE_DECLINED` com `author_user_id` do
      treinador; `historico_lesoes` sem texto livre.
  - responsável: fundador + treinador do piloto · prazo: 48 h depois do primeiro pedido · evidência:
    linha do evento e do histórico
- [ ] 5.4 Revisão semanal do piloto: casos reportados um a um (N pequeno), tempo até a decisão e
      pedidos decididos em < 48 h; registrar no `proposal.md`.
  - responsável: fundador · prazo: semanal, até o gate da fatia B (que só entra com uso
    comprovado)
- [ ] 5.5 Atualizar a spec com o que divergiu.
  - responsável: sessão de engenharia, depois da 5.4
