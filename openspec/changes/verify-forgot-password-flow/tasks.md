# Tasks: verify-forgot-password-flow

Realm só pelo `keycloak/sync-realm.sh`; tema só por rebuild da imagem. Branch `chore/verify-forgot-password-flow` em `menthoros-infra`, num worktree.

## 1. Conferência

- [ ] 1.1 Subir o Keycloak local e conferir o link "Esqueceu sua senha?" em pt-BR no login (F1).
      verify: captura de tela anexada a este tasks
- [ ] 1.2 No `develop` do Railway, com a conta de teste preexistente: pedir a redefinição, conferir o e-mail (remetente, prazo) e o formulário (F2); testar senha de 11 caracteres (recusa) e de 12 (aceita) e o login seguinte (F3).
      verify: capturas anexadas a este tasks
- [ ] 1.3 Se o link, o texto ou o e-mail faltarem: corrigir o realm pelo `sync-realm.sh`, ou o tema com rebuild e redeploy da imagem, e repetir 1.1 e 1.2.
      verify: 1.1 e 1.2 verdes depois da correção (tarefa sem efeito se nada faltou: registrar "nada faltou")
- [ ] 1.4 Criar `menthoros-infra/docs/runbook-senha-atleta.md` (atleta travado -> "Esqueceu sua senha?" no login; link para `keycloak/README.md`, seção SMTP).
      verify: arquivo versionado

## Validação pós-deploy

- [ ] V.1 Produção, antes de qualquer outra entrega de senha: conferir a configuração efetiva do SMTP do realm (porta 2587, por leitura), o link no login e UM e-mail de redefinição recebido pela conta de teste preexistente. Não concluir a troca, não semear conta, não rodar o sync (F4).
- [ ] V.2 Produção, 30 dias depois: registro do fundador de nenhuma redefinição pelo console a pedido de atleta ou treinador.
