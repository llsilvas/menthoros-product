---
seq: 15
change: fix-login-readonly-field-contrast
gate: qa
kind: review
round: 1
reviewer: codex
verdict: NOT READY
commit: 409cb69
date: 2026-12-28
---
- **P2 — Contraste ainda insuficiente no Safari iOS** — [keycloak/themes/menthoros/login/resources/css/menthoros.css:408](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/infra-fix-login-readonly-field-contrast/keycloak/themes/menthoros/login/resources/css/menthoros.css:408). O [WebKit aplica `opacity: 0.4` a inputs e textareas desabilitados](https://github.com/WebKit/WebKit/blob/main/Source/WebCore/css/html.css#L895). Nem o PatternFly nem o tema sobrescrevem essa propriedade. Definir `color` e `-webkit-text-fill-color` não resolve a transparência: `#94A3B8` sobre `#0E1B30` resulta em aproximadamente **2,15:1**, em vez dos **6,72:1** documentados. Acrescentar `opacity: 1` à regra permite que a cor escolhida produza o contraste pretendido.

Sem outros defeitos identificados nos seletores, na especificidade ou na alternância claro/escuro. O token de somente leitura vence corretamente a regra escura do PatternFly pela ordem de carregamento.

Revisão estática; Safari não executado. Nenhum arquivo alterado.

VEREDITO: NOT READY
