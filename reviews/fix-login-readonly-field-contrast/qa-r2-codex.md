---
seq: 16
change: fix-login-readonly-field-contrast
gate: qa
kind: review
round: 2
reviewer: codex
verdict: READY
commit: 33d481f
date: 2026-12-28
---
O commit `33d481f` fecha o problema apontado, pela análise da cascata CSS.

Em [menthoros.css:410](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/infra-fix-login-readonly-field-contrast/keycloak/themes/menthoros/login/resources/css/menthoros.css:410), `opacity: 1` neutraliza a transparência nativa dos controles desabilitados, complementando `color` e `-webkit-text-fill-color`. Isso inclui o `select` do [Chromium](https://raw.githubusercontent.com/chromium/chromium/main/third_party/blink/renderer/core/html/resources/html.css). O seletor alcança `input`, `select` e `textarea` nos [templates do Keycloak 26.7.0](https://raw.githubusercontent.com/keycloak/keycloak/26.7.0/themes/src/main/resources/theme/keycloak.v2/login/user-profile-commons.ftl).

A variável de fundo `--m-readonly--BackgroundColor` também está correta: vence nos modos claro e escuro, preservando o fundo `#0E1B30`.

Não encontrei outro defeito concreto introduzido pelo diff, nem violações dos padrões do repositório.

Limitação: revisão estática, sem execução em navegadores nesta rodada. Os registros ainda deixam pendentes verificações em Firefox e autofill real/Safari; portanto, não afirmo validação completa entre navegadores. Nenhum arquivo foi editado.

VEREDITO: READY
