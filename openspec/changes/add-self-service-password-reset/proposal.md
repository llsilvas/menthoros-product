# Proposal: add-self-service-password-reset

**Tamanho:** M · **Trilha:** Full (backend + front; endpoint novo que define senha no Keycloak — risco de segurança e mudança de contrato de API)
**Iniciativa:** nenhuma — lacuna de autoatendimento descoberta no incidente de 2026-12-24, sem INI do g5
**Gaps:** nenhum
**Decisões:** troca de senha logado com tela e endpoint próprios (fundador, 2026-12-24) · reautenticação por `auth_time` recente, sem validar a senha atual (fundador, 2026-12-24) · "esqueci a senha" usa o fluxo nativo do Keycloak, sem fluxo novo no app (fundador, 2026-12-24) · dividida em duas changes pela revisão de produto (fundador, 2026-12-24): o "esqueci a senha" vive em `verify-forgot-password-flow` · D4: encerrar todas as sessões depois da troca (fundador, 2026-12-24)
**Evidências:** incidente de 2026-12-24 — a atleta Carla Oliveira ficou sem acesso e o reset de senha dependeu de o fundador entrar no console do Keycloak

## Status

- **ADIADA (fundador, 2026-12-24), pós-piloto.** O "esqueci a senha" já funciona em produção (ver `verify-forgot-password-flow`) e cobre o caso que destrava atleta e treinador; a troca logado resolve um caso raro. Não arquivar: a spec fica como ponto de partida.
- **Achados do DoR (2026-12-24, 2 passes do `spec-reviewer` + Codex: NOT READY) a tratar quando voltar:**
  - Alternativa a avaliar primeiro: trocar pelo Keycloak (`kc_action=UPDATE_PASSWORD` iniciado pelo app), só front, sem endpoint. Elimina D2, D4, D5, o 422 e os pontos de LGPD e tenant abaixo.
  - D2: token roubado dentro da janela basta para trocar a senha de outro; exige aceitar o risco explicitamente ou prova independente do bearer.
  - D4: o access token já emitido segue válido até expirar (a API valida JWT localmente); "encerrar sessões" não revoga na API. Falta `encerrarSessoes` no gateway e o tratamento de falha parcial.
  - D5: corpo malformado cai no handler genérico, que loga a mensagem do Jackson (pode conter parte da senha).
  - Faltam a exceção `REAUTH_REQUIRED`, o handler e o formato do corpo; S2 e S3 não são provados por teste de service; 400 de validação conflita com o 422.
  - `LgpdConsentInterceptor` barra o PUT do treinador sem consentimento; `JwtTenantFilter` exige tenant (o endpoint não é "qualquer autenticado").
  - Front: limpar `UserManager` e estado React depois do logout; o formulário digitado se perde no redirect de reautenticação; E2E exigido pelo `CLAUDE.md` do front.
  - Nota de teste: token de grant de senha não traz `auth_time` (ver 0.1).

- Proposta em 2026-12-24. Premissas conferidas em `develop`: backend `a58f08a`, front `21a39dc`, realm em `menthoros-infra` (arquivo `menthoros-realm.json`).
- **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** (fundador, 2026-12-24). Falta DoR (`/implement init`). Depende do `auth_time` confirmado em token real (task 0.1).
- **Revisão de produto (2026-12-24): Refine.** O valor para o treinador está no "esqueci a senha", que destrava o atleta
  sem chamado; a troca logado resolve um caso raro e é o maior custo (endpoint de segurança, `auth_time`, extensão do
  `login`). Pedido atendido: o "esqueci" saiu para `verify-forgot-password-flow` (Fast), e esta change ficou só com a troca logado. Pre-mortem do Codex não rodado.

## Problema

1. **Trocar a senha logado não existe.** Nem para o atleta (`AthleteProfilePage.tsx`) nem para o treinador
   (`CoachSettingsPage.tsx`). O gateway do Keycloak só cria usuário com senha (`KeycloakOrganizationGateway`);
   não há primitiva de redefinição.
2. **Validar a "senha atual" não é viável hoje.** O grant de senha está desligado em `menthoros-web` e
   `menthoros-api` (`directAccessGrantsEnabled: false`) e o realm não liga proteção contra força bruta. Por isso a
   confirmação de identidade é a reautenticação recente, não a senha atual.

## Escopo

1. **Backend:** `PUT /api/v1/users/me/password` (qualquer usuário autenticado). Aceita só se o `auth_time` do JWT
   for recente; define a senha no Keycloak e encerra as sessões do usuário.
2. **Gateway:** primitiva `redefinirSenha(usuarioId, senha)` em `KeycloakOrganizationGateway`.
3. **Front:** item "Alterar senha" no perfil do atleta e nas configurações do treinador, com formulário de senha
   nova + confirmação. Sem `auth_time` recente, o app reautentica no Keycloak e volta à tela.

## Fora de escopo

- Validar a senha atual (exigiria grant de senha em cliente dedicado e proteção contra força bruta no realm).
- Fluxo de "esqueci a senha" dentro do app (tela e endpoint públicos).
- Habilitar `bruteForceProtected` no realm: vale uma change própria, é decisão de segurança do realm inteiro.
- Troca de e-mail, MFA, listagem de sessões.
- Reset de senha do atleta pelo treinador, e reenvio do e-mail de redefinição pelo painel do treinador. Não expõe senha
  e mantém o treinador no circuito; fica como candidato pós-piloto. Enquanto isso, o runbook é de uma linha: atleta
  travado -> orientar a usar "Esqueceu sua senha?" na tela de login.

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `S1` | **Given** usuário autenticado com `auth_time` dentro da janela, **When** envia senha nova válida, **Then** 204, a senha muda no Keycloak e as sessões são encerradas | teste de service + IT |
| `S2` | **Given** `auth_time` ausente ou fora da janela, **When** envia senha nova, **Then** 401 com código `REAUTH_REQUIRED` e nada muda no Keycloak | teste de service |
| `S3` | **Given** senha que viola a política (menos de 12 caracteres, igual ao e-mail ou ao usuário), **Then** 422 com o motivo e a senha anterior segue valendo | teste de service |
| `S4` | **Given** requisição sem JWT, **Then** 401; o `sub` vem sempre do token, nunca do corpo | teste de controller |
| `S5` | **Given** uma troca, **Then** a senha não aparece em log, em resposta de erro nem em evento de auditoria | teste de log + revisão |
| `S6` | **Given** o formulário no perfil do atleta e nas configurações do treinador, **When** o backend responde `REAUTH_REQUIRED`, **Then** o app reautentica no Keycloak (`max_age=0`) e retorna à tela com o formulário preenchível | teste de componente |
| `S7` | **Given** a troca concluída, **Then** o app leva ao login com aviso de sucesso | teste de componente |

## Métrica de sucesso

Zero redefinições de senha feitas pelo fundador no console do Keycloak por pedido de atleta ou treinador nos 30
dias após o deploy em `main`. Indicador de apoio, porque a amostra é pequena: eventos `RESET_PASSWORD` e `UPDATE_PASSWORD` no Keycloak. 

## Open Questions & Assumptions

- **Assumido, a verificar no Keycloak de desenvolvimento (task 0.1):** o access token traz `auth_time`
  (escopo `basic` do Keycloak 26). Quem responde: engenharia, antes do DoR.
- **Assumido:** janela de 5 minutos (`app.password-change.max-auth-age-seconds`). Quem responde: fundador, se quiser outra.
- **Decidido (D4):** encerrar todas as sessões depois da troca; o usuário entra de novo.
- **Sobreposição:** `fix-log-secret-exposure` (INI-06) trata o que entra em log de produção; esta change segue o
  mesmo critério para a senha (`S5`).
