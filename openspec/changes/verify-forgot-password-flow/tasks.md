# Tasks: verify-forgot-password-flow

Realm e tema só pelo `sync-realm.sh`. Branch `chore/verify-forgot-password-flow` em `menthoros-infra`, num worktree.

## 1. Conferência local

- [ ] 1.1 Subir o Keycloak local e conferir que "Esqueceu sua senha?" aparece e o fluxo termina em e-mail (Mailpit ou equivalente).
      verify: captura do fluxo anexada a este tasks
- [ ] 1.2 Se o link ou o texto faltar, corrigir em `themes/menthoros/login` e sincronizar com `sync-realm.sh`.
      verify: tela de login com o link, em pt-BR
- [ ] 1.3 Registrar o runbook de uma linha para o treinador em `menthoros-infra/docs`.
      verify: arquivo versionado

## Validação pós-deploy

- [ ] V.1 Produção: "Esqueceu sua senha?" aparece e o e-mail de redefinição chega a uma conta de teste (porta 2587 do Resend). Fazer antes de qualquer outra entrega de senha.
- [ ] V.2 Produção, 30 dias depois: nenhuma redefinição pelo console a pedido de atleta ou treinador.
