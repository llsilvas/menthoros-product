# Tasks: block-invite-for-linked-athlete

TDD (teste primeiro). Um worktree por repositório; branch `fix/block-invite-for-linked-athlete` nos dois.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run`

---

## 1. Backend — guarda na emissão

- [ ] 1.1 Testes em `AthleteInviteServiceImplInviteTest` (RED): atleta com `usuario` -> `DomainConflictException`;
      `inviteRepository.save`, `findOpenByAtletaId` (sem invalidar) e `emailSender.send` nunca chamados (`B1`);
      atleta sem `usuario` mantém o fluxo (`B2`); atleta de outro tenant segue 404 (`B3`).
      verify: `./mvnw test -Dtest=AthleteInviteServiceImplInviteTest` com os casos novos falhando
- [ ] 1.2 Guarda em `invite()` logo após carregar o atleta e checar o e-mail, antes de buscar a assessoria
      e de invalidar o convite aberto.
      verify: `./mvnw test -Dtest=AthleteInviteServiceImplInviteTest` verde
- [ ] 1.3 Documentar o 409 em `AtletaController.convidarAtleta` (`@ApiResponses`) e no `@throws` de
      `AtletaServiceImpl.gerarConvite`.
      verify: `./mvnw clean test` verde

## 2. Front — mensagem do 409

- [ ] 2.1 Teste em `CoachAthletesPage.test.tsx` (RED): convite com 409 mostra a mensagem do motivo (`B4`).
      verify: `npm run test:run -- CoachAthletesPage.test` com o caso novo falhando
- [ ] 2.2 `confirmarConvite` mapeia `status === 409` para "<nome> já tem conta de acesso. Peça para entrar
      pelo login ou usar 'Esqueci a senha'." (ajustar o texto à change de redefinição de senha).
      verify: `npm run lint && npm run build && npm run test:run` verde

## Validação pós-deploy

- [ ] V.1 Produção, backend: enviar convite a atleta já vinculada devolve 409 e não envia e-mail
      (conferir pelo log `Emitindo convite de atleta` sem `Convite de atleta enviado` na sequência).
- [ ] V.2 Produção, banco: após 7 dias, `select count(*) from tb_athlete_invite i join tb_atleta a on a.id=i.atleta_id
      where a.usuario_id is not null and i.created_at > '<data do deploy>'` = 0.
