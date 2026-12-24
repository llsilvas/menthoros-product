# Design: add-self-service-password-reset

## D1 — Endpoint

`PUT /api/v1/users/me/password`, corpo `{ "novaSenha": "..." }`, `@PreAuthorize("isAuthenticated()")`.
Sem `@RequireTenant`, no padrão do `GET /api/v1/users/me` (`UsuarioController.java:34`): o recurso é o próprio
usuário, resolvido pelo `sub` do JWT. O corpo não carrega id de usuário.

Respostas: 204 sucesso · 401 `REAUTH_REQUIRED` (sem `auth_time` recente) · 422 política violada · 502 falha no Keycloak.

## D2 — Reautenticação por `auth_time`

O backend lê o claim `auth_time` do JWT e compara com `Clock`. Fora da janela (`app.password-change.max-auth-age-seconds`,
padrão 300) ou ausente: `REAUTH_REQUIRED`. Não há senha atual: o grant de senha está desligado nos clientes públicos
(`menthoros-realm.json`, `directAccessGrantsEnabled: false`) e ligá-lo, ou criar cliente confidencial para validar,
exige também `bruteForceProtected`, hoje ausente. A reautenticação prova posse da sessão sem criar oráculo de tentativas.

No front, `oidc-client-ts` já faz `signinRedirect` (`AuthProvider.tsx:276`). A reautenticação reaproveita o
`login(destino)` com `prompt=login` e `max_age=0` e volta ao destino pelo `state` existente (`CHAVE_DESTINO`).

## D3 — Gateway

Primitiva nova `redefinirSenha(String usuarioId, String senha)` em `KeycloakOrganizationGateway`: uma chamada
(`resetPassword`, `temporary=false`), sem orquestração, no estilo das outras. Violação de política do Keycloak
(400) vira `DomainRuleViolationException` com o motivo; o resto vira 502. A autoridade da política é o Keycloak
(`length(12) and notUsername and notEmail`); o DTO só valida o mínimo para falhar cedo, sem duplicar as regras.

## D4 — Depois da troca

Encerrar as sessões do usuário no Keycloak (`logout` do usuário) e levar ao login. Recomendado por simplicidade e
por segurança (quem tinha o token antigo cai junto). Alternativa: preservar a sessão atual, que exige listar e
filtrar sessões. Decisão aberta no proposal.

## D5 — Senha nunca em log

`novaSenha` não entra em log, mensagem de exceção, resposta de erro nem auditoria. O DTO usa `@ToString.Exclude` (ou
record com `toString` sem o campo); o handler de validação não repete o valor rejeitado. Conferido: o backend não loga
corpo de requisição (nenhum `CommonsRequestLoggingFilter` nem `includePayload` em `src/main`).

## D6 — Esqueci a senha

Fluxo nativo do Keycloak, sem código novo no app. Trabalho de verificação: link presente no tema, `resetPasswordAllowed`
no realm sincronizado em produção pelo `sync-realm.sh` (nunca pelo console), e SMTP de produção na porta 2587.

## Riscos e mitigações

| # | Risco | Mitigação |
|---|---|---|
| R1 | Token roubado troca a senha | `auth_time` recente (D2): quem só tem o token expira em 5 minutos |
| R2 | `auth_time` ausente no token e todo pedido vira `REAUTH_REQUIRED` | Task 0.1 verifica no Keycloak de desenvolvimento antes de implementar |
| R3 | Reautenticação em loop (`max_age=0` não atualiza `auth_time`) | Teste de componente S6 e smoke em testes (V.1) |
| R4 | Senha vaza em log | D5, `S5`, alinhado a `fix-log-secret-exposure` |
| R5 | Credencial `admin-cli` do backend ganha mais um uso | Já é usada para criar usuário (`criarUsuario`); a superfície nova é um endpoint autenticado e restrito ao próprio `sub` |
| R6 | E-mail de "esqueci a senha" não sai em produção | V.2; correção por `sync-realm.sh` |
| R7 | Sem proteção contra força bruta no login | Fora de escopo, declarado; não é piorado por esta change |
