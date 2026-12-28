---
seq: 8
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 4
reviewer: kimi
verdict: NOT READY
spec_hash: a1cd0b180dbdf0c0e6ab6c8e7d8dafcffddf928bf59678a69bd9a725bddedfbc
spec_files: proposal.md=17d22f7899a9
commit: 662813cd
date: 2026-12-28
---
## Critical

Nenhuma confirmada.

## Major

- **A preparação local não garante credenciais administrativas válidas.** A spec pede: “`ENV_FILE` local com `KEYCLOAK_ADMIN_USER`, `KEYCLOAK_ADMIN_PASSWORD`” (`spec/fix-login-readonly-field-contrast/tasks.md:16-20`). Porém o contêiner é criado com `KC_ADMIN_USER`/`KC_ADMIN_PASSWORD`, default `admin`/`admin123` (`code-1/docker-compose.yml:80-81`), enquanto os scripts autenticam com `KEYCLOAK_ADMIN_*` (`code-1/keycloak/sync-realm.sh:52-59,94-100`; `code-1/keycloak/seed-organization.sh:13-18`). O `ENV_FILE` é carregado pelos scripts, não pelo Compose. Assim, valores válidos segundo a task podem falhar no sync e bloquear toda a reprodução. É necessário alinhar explicitamente os dois pares de variáveis ou fixar as credenciais default na task.

- **As verificações previstas não provam A2 para autofill em recuperação e redefinição.** A2 exige contraste ≥4,5:1 quando os campos dessas telas estão “preenchidos pelo navegador” (`spec/fix-login-readonly-field-contrast/proposal.md:65-66`). Entretanto, a task 3.1 admite: “Autofill simulado […] testa a paleta, não prova que o seletor casa” (`tasks.md:34-38`), enquanto os testes reais das tasks 3.4 e V.2 cobrem somente o login (`tasks.md:45-48,57-58`). A regra atual depende efetivamente dos pseudo-seletores `:-webkit-autofill`/`:autofill` (`code-1/keycloak/themes/menthoros/login/resources/css/menthoros.css:419-426`). Portanto, forçar fundo e declarações não comprova o estado real exigido por A2 nessas duas telas.

## Minor

- **A matriz mínima de navegadores fica ambígua.** A spec assume “verificação mínima em Chrome, Safari e Firefox” (`proposal.md:96-97`), mas a task 3.1 limita A2 a Chromium e WebKit; Firefox aparece apenas para o campo somente leitura/A1 (`tasks.md:34-38`). Convém declarar se A2 também deve ser medido no Firefox.

- **Falta registrar o rollback rápido já documentado.** A spec prevê apenas “rollback por revert + redeploy da imagem” (`proposal.md:81-86`). O repositório também documenta remover `loginTheme` e executar `sync-realm.sh`, restaurando o tema padrão sem redeploy (`code-1/README.md:71-85`). Isso não altera a implementação, mas melhora a resposta a uma regressão.

## Decisões conferidas

- `sustains`: Keycloak 26.7.0 fixado (`code-1/docker/Dockerfile.keycloak:7`), herança `keycloak.v2` e CSS do tema carregado depois (`code-1/keycloak/themes/menthoros/login/theme.properties:6-11`).
- `sustains`: paleta, remapeamentos, texto fixo dos inputs e regra atual de autofill (`menthoros.css:55-64,91-116,396-426`); não há regra local `disabled`/`readonly`.
- `does not sustain`: preparação das credenciais e cobertura completa de A2, conforme os achados Major.
- **Não verificado no código:** sha256, templates e regras internas do PatternFly/Keycloak, `darkMode`, especificidade do modo escuro, medições/cache de produção e publicação no Railway.

VEREDITO: NOT READY
