# Tasks: block-invite-for-linked-athlete

TDD (teste primeiro). Um worktree por repositório; branch `fix/block-invite-for-linked-athlete` nos dois.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run` · E2E `npm run test:e2e`

---

## 1. Backend — guarda na emissão

- [ ] 1.1 Testes em `AthleteInviteServiceImplInviteTest` (RED): atleta com `usuario` -> `DomainConflictCodeException` com
      code `ATLETA_JA_VINCULADO`; `inviteRepository.save`, `findOpenByAtletaId` e `emailSender.send` nunca chamados e o
      convite anterior continua aberto (`B1`); atleta vinculado sem e-mail -> o mesmo 409 (`B1b`); atleta sem `usuario`
      mantém o fluxo (`B2`, os testes existentes); atleta de outro tenant segue `DomainNotFoundException` (`B3`).
      verify: `./mvnw test -Dtest=AthleteInviteServiceImplInviteTest` com os casos novos falhando
- [ ] 1.2 Guarda em `invite()` logo após carregar o atleta e **antes** da checagem de e-mail, com `log.warn` (`atletaId`, `tenantId`,
      sem e-mail) e a mensagem do proposal.
      verify: `./mvnw test -Dtest=AthleteInviteServiceImplInviteTest` verde
- [ ] 1.3 Teste HTTP de `POST /api/v1/atletas/{id}/convite` (padrão dos testes de controller do módulo): 409 com
      `code` e `message` no corpo para atleta vinculado; 404 para outro tenant (`B1`, `B3`).
      verify: `./mvnw test -Dtest=AtletaControllerConviteTest` verde
- [ ] 1.4 Documentar o 409 em `AtletaController.convidarAtleta` (`@ApiResponses`) e no `@throws` de `AtletaServiceImpl.gerarConvite`.
      verify: `./mvnw clean test` verde

## 2. Front — mensagem pelo `code`

- [ ] 2.1 Testes (RED) em `CoachAthletesPage.test.tsx` com `ApiError` real: 409 com `code` `ATLETA_JA_VINCULADO` mostra o texto
      exato (`B4`); 409 sem `code` mostra a mensagem genérica (`B5`).
      verify: `npm run test:run -- CoachAthletesPage.test` com os casos novos falhando
- [ ] 2.2 `confirmarConvite` decide pelo `code` do corpo (no padrão de `describeAthleteSaveError`); o 422 de e-mail ausente segue.
      verify: `npm run lint && npm run build && npm run test:run` verde
- [ ] 2.3 E2E do roster (regra do `CLAUDE.md` do front: cruza o contrato da API): coach confirma convite de atleta vinculado e vê a
      mensagem. Seguir o padrão de `tests/e2e/auth/convite-atleta.spec.ts`.
      verify: `npm run test:e2e -- convite` verde

## Validação pós-deploy

- [ ] V.1 Produção: tentar convidar um atleta de teste já vinculado devolve 409 com `code` `ATLETA_JA_VINCULADO`, não cria linha nova em
      `tb_athlete_invite` para o atleta e nenhum e-mail chega à caixa de teste.
- [ ] V.2 Produção, 7 dias depois do deploy: `select count(*) from tb_athlete_invite i join tb_atleta a on a.id=i.atleta_id join tb_usuario u on u.id=a.usuario_id
      where i.created_at > u.created_at and i.created_at > '<data do deploy>'` = 0.
