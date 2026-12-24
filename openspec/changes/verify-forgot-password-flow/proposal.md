# Proposal: verify-forgot-password-flow

**Tamanho:** XS · **Trilha:** Fast (verificação do fluxo nativo do Keycloak; correção só se algo faltar, no tema ou no realm)
**Iniciativa:** nenhuma — lacuna de autoatendimento descoberta no incidente de 2026-12-24, sem INI do g5
**Gaps:** nenhum
**Decisões:** "esqueci a senha" usa o fluxo nativo do Keycloak, sem tela nem endpoint novos (fundador, 2026-12-24) · conferir antes de qualquer outra entrega de senha (revisão de produto: é o que destrava o atleta sem chamado)
**Origem:** split de `add-self-service-password-reset`
**Evidências:** incidente de 2026-12-24 — a atleta Carla Oliveira ficou sem acesso e o reset dependeu do fundador no console do Keycloak

## Status

- Proposta em 2026-12-24. **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** (fundador, 2026-12-24).
- Premissas conferidas: `resetPasswordAllowed: true` e `smtpServer` no realm (`menthoros-realm.json:10,14`); tema `menthoros` herda `keycloak.v2`, cujo bundle pt-BR traz "Esqueceu sua senha?" (`themes/menthoros/login`).

## Problema

O link e o e-mail de "esqueci a senha" existem por configuração, mas ninguém conferiu que aparecem e que o e-mail
sai em produção. A memória do projeto registra que o Railway bloqueia as portas 465/587 e só a 2587 do Resend
funciona. Sem a conferência, a única saída para atleta ou treinador travado é o fundador no console.

## Escopo

1. Conferir no Keycloak local que o link aparece e o fluxo termina em e-mail.
2. Corrigir tema ou realm só se faltar, aplicando pelo `sync-realm.sh` (nunca pelo console).
3. Conferir em produção que o e-mail chega (porta 2587).
4. Runbook de uma linha para o treinador: atleta travado -> orientar a usar "Esqueceu sua senha?" na tela de login.

## Fora de escopo

- Tela ou endpoint de reset dentro do app; reenvio do e-mail pelo painel do treinador (candidato pós-piloto).
- Proteção contra força bruta no realm.

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `F1` | **Given** a tela de login, **Then** "Esqueceu sua senha?" aparece em pt-BR | conferência local e em produção |
| `F2` | **Given** um e-mail cadastrado, **When** o usuário pede a redefinição, **Then** o e-mail chega e o link permite definir senha nova dentro da política | conferência em produção |

## Métrica de sucesso

Zero redefinições de senha pelo console do Keycloak por pedido de atleta ou treinador nos 30 dias após a conferência.
Apoio: eventos `RESET_PASSWORD` no Keycloak.

## Open Questions & Assumptions

- Em aberto, depende de produção: o e-mail sai pela 2587 do Resend? Quem responde: a conferência da task V.1.
