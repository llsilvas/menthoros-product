# Tasks: verify-forgot-password-flow

Realm só pelo `keycloak/sync-realm.sh`; tema só por rebuild da imagem. Branch `chore/verify-forgot-password-flow` em `menthoros-infra`, num worktree.

## 1. Conferência

- [x] 1.1 Subir o Keycloak local e conferir o link "Esqueceu sua senha?" em pt-BR no login (F1).
      verify: captura de tela anexada a este tasks
      Evidência (2026-12-24): imagem construída do `Dockerfile.keycloak` (tema `menthoros` incluído), realm `menthoros-realm.json` importado com valores locais fictícios. A página de login (cliente `menthoros-web`, com PKCE) sai com `lang="pt-BR"`, o texto "Esqueceu sua senha?" e o link `login-actions/reset-credentials`; o link abre o formulário com "Digite seu nome de usuário ou endereço de email e nós lhe enviaremos instruções…", campo `username` e botões "Enviar" e "Voltar ao Login". Conferido por HTML, sem captura de imagem. Container descartado.
- [ ] 1.2 No `develop` do Railway, com a conta de teste preexistente: pedir a redefinição, conferir o e-mail (remetente, prazo) e o formulário (F2); testar senha de 11 caracteres (recusa) e de 12 (aceita) e o login seguinte (F3).
      Evidência parcial (2026-12-24, fundador no `develop`): o link "Esqueceu sua senha?" apareceu na etapa da senha e a redefinição foi concluída (e-mail recebido, senha trocada). Falta registrar horários, a conta usada e o teste de 11 vs 12 caracteres (F3).
      verify: capturas anexadas a este tasks, com horário do pedido e do recebimento, a conta de teste usada (a senha dela muda em F3) e se o e-mail dela está verificado (o realm tem `verifyEmail: true`)
- [x] 1.3 Se o link, o texto ou o e-mail faltarem: corrigir o realm pelo `sync-realm.sh`, ou o tema com rebuild e redeploy da imagem, e repetir 1.1 e 1.2.
      verify: 1.1 e 1.2 verdes depois da correção (tarefa sem efeito se nada faltou: registrar "nada faltou")
      Achado (2026-12-24): `develop` e produção tinham `resetPasswordAllowed` desligado (o fluxo `reset-credentials` respondia 400 "Redefinição de credencial não permitida" e o link não era desenhado), apesar de `menthoros-realm.json:10` ser `true`: os realms remotos divergiam do arquivo. Correção no `develop`: `ENV_FILE=.env.sync.develop ./sync-realm.sh` (saída 0, preflight do tema ok); depois disso o fluxo abre em 200. Produção (2026-12-24, autorizado pelo fundador): `ENV_FILE=.env.sync.railway ./sync-realm.sh` contra `auth.menthoros.com` (saída 0, preflight do tema ok; a primeira tentativa abortou no preflight por credencial admin desatualizada, sem escrever nada). Depois: o fluxo `reset-credentials` abre em 200 e o login segue 200 em pt-BR. Falta o V.1: pedir UM e-mail de redefinição na conta de teste, sem concluir a troca.
      Observação: o login remoto tem duas etapas (usuário, depois senha); o link fica na etapa da senha. O fluxo de duas etapas não está no realm versionado.
- [x] 1.4 Criar `menthoros-infra/docs/runbook-senha-atleta.md` (primeiro runbook da pasta; o nome fica a critério da implementação) (atleta travado -> "Esqueceu sua senha?" no login; link para `keycloak/README.md`, seção SMTP).
      verify: arquivo versionado (`menthoros-infra`, branch `chore/verify-forgot-password-flow`, commit `e167d9a`)

## Validação pós-deploy

- [x] V.1 Produção, antes de qualquer outra entrega de senha: conferir a configuração efetiva do SMTP do realm (porta 2587, por leitura na admin API do Keycloak de produção, sem rodar o sync), o link no login e UM e-mail de redefinição recebido pela conta de teste preexistente. Não concluir a troca, não semear conta, não rodar o sync (F4).
- [ ] V.2 Produção, 30 dias depois: registro do fundador de nenhuma redefinição pelo console a pedido de atleta ou treinador. Dono: fundador. Prazo: 30 dias depois do registro de V.1.
