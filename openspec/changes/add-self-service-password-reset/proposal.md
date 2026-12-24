# Proposal: add-self-service-password-reset

**Tamanho:** M · **Trilha:** Full (backend + front + realm; endpoint novo que define senha no Keycloak — risco de segurança e mudança de contrato de API)
**Iniciativa:** nenhuma — lacuna de autoatendimento descoberta no incidente de 2026-12-24, sem INI do g5
**Gaps:** nenhum
**Decisões:** troca de senha logado com tela e endpoint próprios (fundador, 2026-12-24) · reautenticação por `auth_time` recente, sem validar a senha atual (fundador, 2026-12-24) · "esqueci a senha" usa o fluxo nativo do Keycloak, sem fluxo novo no app (fundador, 2026-12-24) · uma change só: as duas metades são autoatendimento de senha e a do "esqueci" é pequena
**Evidências:** incidente de 2026-12-24 — a atleta Carla Oliveira ficou sem acesso e o reset de senha dependeu de o fundador entrar no console do Keycloak

## Status

- Proposta em 2026-12-24. Premissas conferidas em `develop`: backend `a58f08a`, front `21a39dc`, realm em `menthoros-infra` (arquivo `menthoros-realm.json`).
- **Implementação NÃO autorizada.** Falta DoR (`/implement init`).
- **Revisão de produto (2026-12-24): Refine.** O valor para o treinador está no "esqueci a senha", que destrava o atleta
  sem chamado; a troca logado resolve um caso raro e é o maior custo (endpoint de segurança, `auth_time`, extensão do
  `login`). Pedido: entregar a verificação do "esqueci" primeiro (seção 3 antes das outras no `tasks.md`) e considerar
  dividir a troca logado em change própria. O fundador manteve as duas juntas na escolha de escopo; a divisão segue
  como decisão aberta abaixo. Pre-mortem do Codex não rodado.

## Problema

1. **Esqueci a senha.** O realm já tem `resetPasswordAllowed: true` e SMTP (`menthoros-realm.json:10,14`), e o
   tema `menthoros` herda `keycloak.v2`, cujo bundle pt-BR traz "Esqueceu sua senha?"
   (`themes/menthoros/login/theme.properties`, `messages_pt_BR.properties`). Ninguém conferiu que o link aparece e
   que o e-mail sai em produção. A memória do projeto registra que o Railway bloqueia 465/587 e só a 2587 do
   Resend funciona. Sem essa conferência, a única saída é o fundador redefinir no console.
2. **Trocar a senha logado não existe.** Nem para o atleta (`AthleteProfilePage.tsx`) nem para o treinador
   (`CoachSettingsPage.tsx`). O gateway do Keycloak só cria usuário com senha (`KeycloakOrganizationGateway`);
   não há primitiva de redefinição.
3. **Validar a "senha atual" não é viável hoje.** O grant de senha está desligado em `menthoros-web` e
   `menthoros-api` (`directAccessGrantsEnabled: false`) e o realm não liga proteção contra força bruta. Por isso a
   confirmação de identidade é a reautenticação recente, não a senha atual.

## Escopo

1. **Backend:** `PUT /api/v1/users/me/password` (qualquer usuário autenticado). Aceita só se o `auth_time` do JWT
   for recente; define a senha no Keycloak e encerra as sessões do usuário.
2. **Gateway:** primitiva `redefinirSenha(usuarioId, senha)` em `KeycloakOrganizationGateway`.
3. **Front:** item "Alterar senha" no perfil do atleta e nas configurações do treinador, com formulário de senha
   nova + confirmação. Sem `auth_time` recente, o app reautentica no Keycloak e volta à tela.
4. **Esqueci a senha:** conferir e, se faltar, corrigir o fluxo nativo (link no tema, e-mail em produção, texto
   pt-BR). Sem tela nem endpoint novos.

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
| `S8` | **Given** a tela de login em produção, **Then** "Esqueceu sua senha?" aparece e o e-mail de redefinição chega ao destinatário | validação pós-deploy |

## Métrica de sucesso

Zero redefinições de senha feitas pelo fundador no console do Keycloak por pedido de atleta ou treinador nos 30
dias após o deploy em `main`. Indicador de apoio, porque a amostra é pequena: eventos `RESET_PASSWORD` e `UPDATE_PASSWORD` no Keycloak. Para o treinador: um atleta sem acesso deixa de virar chamado.

## Open Questions & Assumptions

- **Assumido, a verificar no Keycloak de desenvolvimento (task 0.1):** o access token traz `auth_time`
  (escopo `basic` do Keycloak 26). Quem responde: engenharia, antes do DoR.
- **Assumido:** janela de 5 minutos (`app.password-change.max-auth-age-seconds`). Quem responde: fundador, se quiser outra.
- **Em aberto, decisão do fundador:** dividir em duas changes (a verificação do "esqueci a senha", Fast, sai já; a troca
  logado vira change própria) ou manter uma só com a seção 3 entregue primeiro. Recomendação do review: dividir.
- **Em aberto, decisão do fundador (D4):** encerrar todas as sessões depois da troca (inclusive a atual, o usuário
  entra de novo) ou preservar a atual. Recomendação do design: encerrar todas.
- **Em aberto, depende de produção:** o e-mail de "esqueci a senha" sai pela porta 2587 do Resend? Quem responde:
  conferência pós-deploy (V.2).
- **Sobreposição:** `fix-log-secret-exposure` (INI-06) trata o que entra em log de produção; esta change segue o
  mesmo critério para a senha (`S5`).
