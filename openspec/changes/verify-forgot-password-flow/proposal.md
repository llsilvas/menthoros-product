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

1. Conferir o link "Esqueceu sua senha?" no login do Keycloak local (só o link; o local não tem destino de e-mail, e não se monta um: seria mudança de Docker fora do escopo).
2. Conferir o fluxo completo (e-mail, link, política) no Keycloak do ambiente `develop` do Railway, que já tem SMTP configurado (`menthoros-infra/keycloak/.env.sync.develop`).
3. Corrigir tema ou realm só se faltar. Realm: pelo `keycloak/sync-realm.sh`, nunca pelo console. Tema (`themes/menthoros/login`): o `sync-realm.sh` não o publica, exige rebuild e redeploy da imagem (`docker/Dockerfile.keycloak`).
4. Em produção, só conferir: o link aparece e UM e-mail de redefinição chega a uma conta de teste preexistente, sem concluir a troca de senha (concluir escreve credencial em produção).
5. Runbook curto para o treinador em `menthoros-infra/docs/runbook-senha-atleta.md`: atleta travado -> orientar a usar "Esqueceu sua senha?" na tela de login; aponta para `keycloak/README.md` (seção SMTP) em vez de duplicá-la.

## Fora de escopo

- Tela ou endpoint de reset dentro do app; reenvio do e-mail pelo painel do treinador (candidato pós-piloto).
- Proteção contra força bruta no realm.
- Habilitar eventos do realm (`eventsEnabled` está ausente em `menthoros-realm.json`; mudança de realm à parte, a critério do fundador).
- Serviço de e-mail (Mailpit) no compose local.

## Critérios de aceite

Conta de teste: usuário preexistente do ambiente, com caixa acessível ao fundador. Nenhuma conta é criada ou semeada para a conferência.

| # | Critério | Verificação |
|---|---|---|
| `F1` | **Given** a tela de login do Keycloak local, **When** é aberta em pt-BR, **Then** o link "Esqueceu sua senha?" está visível e leva ao formulário de e-mail | captura de tela anexada ao `tasks.md` |
| `F2` | **Given** o ambiente `develop` e a conta de teste, **When** o usuário pede a redefinição, **Then** o e-mail chega em até 5 minutos, com o remetente `Menthoros [dev]`, e o link abre o formulário de senha nova | captura do e-mail e do formulário |
| `F3` | **Given** o formulário de senha nova no `develop`, **When** informa 11 caracteres, **Then** é recusada; **When** informa 12 caracteres que não sejam o usuário nem o e-mail, **Then** é aceita e o login seguinte com ela funciona | captura de cada passo |
| `F4` | **Given** produção, **When** a conta de teste pede a redefinição, **Then** o link aparece e um e-mail chega; a troca de senha não é concluída | V.1 |

## Métrica de sucesso

Zero redefinições de senha feitas pelo fundador no console do Keycloak a pedido de atleta ou treinador nos 30 dias
após a conferência. Fonte: registro do fundador (o realm não grava eventos; ver fora de escopo).

## Open Questions & Assumptions

- Em aberto, depende de produção: o e-mail sai pela 2587 do Resend? Quem responde: V.1, conferindo a configuração efetiva do SMTP do realm (leitura) e o recebimento do e-mail.
- Premissa a confirmar no `develop`: o remetente e o SMTP do `develop` são os do Resend (`.env.sync.develop`). Se o `F2` falhar ali, o achado já é o resultado da conferência.
