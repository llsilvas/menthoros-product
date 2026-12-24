# Tasks: add-self-service-password-reset

TDD (teste primeiro). Um worktree por repositório; branch `feat/add-self-service-password-reset` em backend e front.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run`
- **Realm:** só pelo `sync-realm.sh` (nunca pelo console)

---

## 0. Pré-condições

- [x] 0.1 Confirmar no Keycloak de desenvolvimento que o access token traz `auth_time` (decodificar um token real).
      Evidência estática (2026-12-24): `menthoros-web` e `menthoros-api` têm o escopo `basic` em `defaultClientScopes`
      (`menthoros-realm.json`), que no Keycloak 26 carrega o mapper de `auth_time`. Falta só a confirmação em token real.
      verify: claim presente; se ausente, parar e reabrir D2
      Confirmado (2026-12-24): Keycloak 26.7.0 local com o `menthoros-realm.json`, login real no Chromium (code + PKCE, cliente `menthoros-web`). O access token e o id_token trazem `auth_time` (3 s antes do `iat`). Nota para os testes: o token do grant de senha (`menthoros-test`) NÃO traz `auth_time`; teste que use esse cliente precisa forjar o claim, ou usar o fluxo code.
- [x] 0.2 D4 decidido: encerrar todas as sessões (fundador, 2026-12-24).
      verify: decisão registrada no proposal

## 1. Backend — gateway e endpoint

- [ ] 1.1 Testes (RED) do service: `auth_time` recente -> chama o gateway e encerra sessões (`S1`); ausente ou antigo ->
      `REAUTH_REQUIRED` e gateway não chamado (`S2`); política violada -> 422 e nada muda (`S3`).
      verify: `./mvnw test -Dtest=UsuarioPasswordServiceImplTest` com os casos falhando
- [ ] 1.2 `redefinirSenha` em `KeycloakOrganizationGateway` e no adapter, com teste do mapeamento 400 -> `DomainRuleViolationException`.
      verify: `./mvnw test -Dtest=KeycloakOrganizationGatewayImplTest` verde
- [ ] 1.3 Service e `PUT /api/v1/users/me/password`; `sub` do JWT, janela em `app.password-change.max-auth-age-seconds`.
      verify: `./mvnw test -Dtest=UsuarioPasswordServiceImplTest` verde
- [ ] 1.4 Teste de controller: sem JWT 401 (`S4`); id no corpo é ignorado.
      verify: `./mvnw test -Dtest=UsuarioControllerTest` verde
- [ ] 1.5 `S5`: teste que captura o log da troca e afirma a ausência da senha; `toString` do DTO sem o campo.
      verify: `./mvnw test -Dtest=UsuarioPasswordServiceImplTest` verde
- [ ] 1.6 `@ApiResponses` do endpoint e `./mvnw clean verify`.
      verify: `./mvnw clean verify` verde

## 2. Front — tela e reautenticação

- [ ] 2.1 Testes (RED): formulário valida mínimo e confirmação; `REAUTH_REQUIRED` dispara `login` com `prompt=login`/`max_age=0` e
      destino da tela (`S6`); sucesso leva ao login com aviso (`S7`).
      verify: `npm run test:run -- PasswordChange` com os casos falhando
- [ ] 2.2 Componente `PasswordChangeForm`, serviço do endpoint e extensão do `login(destino)` para aceitar a reautenticação forçada.
      verify: `npm run test:run -- PasswordChange` verde
- [ ] 2.3 Entrada "Alterar senha" em `AthleteProfilePage` e `CoachSettingsPage`.
      verify: `npm run lint && npm run build && npm run test:run` verde

## Validação pós-deploy

- [ ] V.1 Testes (Railway `develop`): atleta de teste troca a senha, cai no login e entra com a nova; com `auth_time` antigo a reautenticação volta à tela uma vez só.
- [ ] V.2 Produção, 30 dias após `main`: nenhuma redefinição de senha pelo console do Keycloak a pedido de atleta ou treinador.
