# Tasks: block-invite-for-linked-athlete

TDD (teste primeiro). Um worktree por repositório; branch `fix/block-invite-for-linked-athlete` nos dois.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run` · E2E `npm run test:e2e`

---

## 1. Backend — guarda na emissão

- [x] 1.1 Testes em `AthleteInviteServiceImplInviteTest` (RED): atleta com `usuario` -> `DomainConflictCodeException` com
      code `ATLETA_JA_VINCULADO`; `inviteRepository.save`, `findOpenByAtletaId` e `emailSender.send` nunca chamados e o
      convite anterior continua aberto (`B1`); atleta vinculado sem e-mail -> o mesmo 409 (`B1b`); atleta sem `usuario`
      mantém o fluxo (`B2`, os testes existentes); atleta de outro tenant segue `DomainNotFoundException` (`B3`).
      verify: `./mvnw test -Dtest=AthleteInviteServiceImplInviteTest` com os casos novos falhando
- [x] 1.2 Guarda em `invite()` logo após carregar o atleta e **antes** da checagem de e-mail, com `log.warn("Convite recusado: atleta já vinculado: atletaId={}, tenantId={}", ...)` (sem e-mail) e a mensagem do proposal.
      verify: `./mvnw test -Dtest=AthleteInviteServiceImplInviteTest` verde
- [x] 1.3 Teste HTTP de `POST /api/v1/atletas/{id}/convite`, **arquivo novo** `AtletaControllerConviteTest` (não existe `AtletaControllerTest`),
      `@WebMvcTest` + MockMvc + `@MockBean` do service, `jwt()` explícito (modelo: `InjuryClearanceControllerAuthTest`, que já faz
      `doThrow(DomainConflictCodeException)` e confere o corpo): 409 com `code` e `message` para atleta vinculado; 404 para outro tenant (`B1`, `B3`).
      verify: `./mvnw test -Dtest=AtletaControllerConviteTest` verde
- [x] 1.4 Documentar o 409 em `AtletaController.convidarAtleta` (`@ApiResponses`) e no `@throws` de `AtletaServiceImpl.gerarConvite`.
      verify: `./mvnw clean test` verde

## 2. Front — mensagem pelo `code`

- [x] 2.1 Testes (RED) em `CoachAthletesPage.test.tsx` com `ApiError` real: 409 com `code` `ATLETA_JA_VINCULADO` mostra o texto
      exato (`B4`); 409 sem `code` mostra a mensagem genérica (`B5`).
      verify: `npm run test:run -- CoachAthletesPage.test` com os casos novos falhando
- [x] 2.2 `confirmarConvite` lê `(err as ApiError).body?.code` direto. **Não reusar `describeAthleteSaveError`**: sem `code` ele devolve o `message` do
      servidor e quebraria o `B5`. O 422 de e-mail ausente segue.
      verify: `npm run lint && npm run build && npm run test:run` verde
- [x] 2.3 E2E do roster (regra do `CLAUDE.md` do front: cruza o contrato da API): coach confirma convite de atleta vinculado e vê a
      mensagem. `tests/e2e/auth/convite-atleta.spec.ts` serve só de modelo de `page.route`; ele cobre o aceite público, não o roster.
      Fixture usada: `autenticarComPkce` (`tests/fixtures/pkceAuth`), no padrão de `tests/e2e/atletas/erro-ao-salvar.spec.ts`; arquivo `tests/e2e/coach/convite-atleta-vinculado.spec.ts`. Interceptar o roster e
      `**/api/v1/atletas/*/convite` respondendo 409 com `code` `ATLETA_JA_VINCULADO`.
      verify: `npm run test:e2e -- convite` verde (o filtro roda também o spec de aceite, inofensivo)

## Validação pós-deploy

- [ ] V.1 Produção: tentar convidar um atleta de teste já vinculado devolve 409 com `code` `ATLETA_JA_VINCULADO`, não cria linha nova em
      `tb_athlete_invite` para o atleta e nenhum e-mail chega à caixa de teste.
- [ ] V.2 Produção, 30 dias depois do deploy: contar no log os `Convite recusado: atleta já vinculado` (informativo, sem meta) e confirmar com o
      fundador que nenhum atleta reclamou de link de convite inútil. A garantia vale para o vínculo lido na emissão; a corrida com um aceite em curso é risco
      aceito (ver proposal). Sem query em `tb_athlete_invite`: não há timestamp do vínculo.
