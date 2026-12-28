---
seq: 14
change: fix-login-readonly-field-contrast
gate: qa
kind: review
round: 1
reviewer: clean-code-reviewer
verdict: READY
commit: 409cb69
date: 2026-12-28
---
**Revisão de 409cb69** (arquivo `keycloak/themes/menthoros/login/resources/css/menthoros.css`, na worktree). Nenhum Critical ou Important; nada editado.

Conferi contra os JARs do Keycloak 26.7.0, sem validar no navegador:
- L264 é verdadeiro: o padrão do readonly é `disabled-color--300` (#f0f0f0), e o `template.ftl` usa `pf-m-readonly`.
- L406-407 confere quanto ao `disabled` sem classe no wrapper (`user-profile-commons.ftl`).
- L408 vence L400-404 por especificidade.

Seguem o padrão do arquivo (custom properties, comentários explicando o porquê, PT sem acento na tabela e com acento nos blocos, como no entorno).

**Minor**
- `menthoros.css:406-407`: o comentário fala só em "input", mas `> :disabled` também cobre `select` e `textarea`, que o Keycloak desabilita do mesmo modo. Sugestão: "no próprio controle (input, select ou textarea)".
- `menthoros.css:407`: "Safari ignora `color` em campo desabilitado" é uma generalização que não verifiquei; o caso conhecido é sobretudo o iOS. Suavizar para "o WebKit pode ignorar", salvo se foi reproduzido.
- `menthoros.css:22-23`: as linhas repetem os pares de L20-21. É aceitável, pois a tabela documenta estados e não cores; não mudaria.

Fora do diff: `menthoros.css:380-398` duplica literalmente L307-325. É preexistente e merece limpeza separada.

VEREDITO: READY
