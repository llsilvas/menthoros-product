---
seq: 12
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 5
reviewer: kimi
verdict: READY
spec_hash: a1cd0b180dbdf0c0e6ab6c8e7d8dafcffddf928bf59678a69bd9a725bddedfbc
spec_files: proposal.md=17d22f7899a9
commit: 662813cd
date: 2026-12-28
---
**Critical:** nenhum confirmado.  
**Major:** nenhum confirmado.

**Minor**

- **Rollback operacional incompleto.** A especificação diz: “rollback por revert + redeploy da imagem” (`spec/fix-login-readonly-field-contrast/proposal.md:81-86`). O runbook documenta como primeiro recurso remover `loginTheme` e executar `sync-realm.sh`, sem redeploy (`code-1/README.md:71-85`). O rollback proposto funciona, mas pode prolongar o defeito por até quatro horas de cache; convém incluir a alternativa imediata.

- **A verificação pode terminar sem comprovar autofill real em todas as telas.** A task admite “registrando quando o navegador não oferecer” (`spec/fix-login-readonly-field-contrast/tasks.md:46-50`), enquanto A2 exige contraste no estado “preenchido pelo navegador” (`proposal.md:65-68`). O teste simulado comprova apenas a paleta, não o casamento do seletor (`tasks.md:37-39`). Se algum gerenciador não oferecer preenchimento, a task precisa deixar A2 explicitamente pendente ou registrar exceção ao aceite.

**Decisões conferidas**

- **sustains** — alteração restrita ao CSS: o tema contém somente propriedades, recursos e `theme.properties`; não há `.ftl` próprio.
- **sustains** — Keycloak fixado em `26.7.0` e tema copiado para a imagem (`code-1/docker/Dockerfile.keycloak:7-11`).
- **sustains** — `menthoros.css` é carregado depois do CSS pai (`code-1/keycloak/themes/menthoros/login/theme.properties:8-11`).
- **sustains** — o CSS atual não contém `disabled` nem `readonly`; texto normal usa `--mth-texto` e o bloco de autofill está nas linhas indicadas (`code-1/keycloak/themes/menthoros/login/resources/css/menthoros.css:396-426`).
- **sustains** — preparação local: banco `keycloak` separado, credenciais padrão e portas conferem com o compose (`code-1/docker-compose.yml:17-23,75-92`); recuperação está habilitada e a senha exige 12 caracteres (`code-1/keycloak/menthoros-realm.json:9-11`).
- **does not sustain** — revert + redeploy como rollback preferencial, conforme o runbook citado.

**Não consegui conferir no código fornecido:** commit e SHA informados; templates e valores internos do PatternFly extraídos da imagem; `darkMode` do tema pai; comportamento real dos gerenciadores de senha; cache e publicação em produção.

VEREDITO: READY
