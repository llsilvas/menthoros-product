---
seq: 13
change: fix-login-readonly-field-contrast
gate: qa
kind: review
round: 1
reviewer: frontend-reviewer
verdict: NOT READY
commit: 409cb69
date: 2026-12-28
---
**Revisão de 409cb69** (`keycloak/themes/menthoros/login/resources/css/menthoros.css`, abreviado `menthoros.css`)

**Critical:** nenhum.

**Important**
- `menthoros.css:408-411`: `<select disabled>` fica abaixo de 4,5:1 no Chromium. O UA aplica `opacity: 0.7`, que nem o PatternFly nem o tema resetam. `#94A3B8` composto sobre `#0E1B30` dá cerca de **3,96:1**, contra o mínimo de A5.
  - Caso: atributo de perfil editável só pelo admin, com `inputType: select` ou `multiselect` (`user-profile-commons.ftl`, `selectTag`).
  - Medi `opacity=0.7` numa página estática com o PatternFly 26.7.0 e o tema. No WebKit é 1.
  - Correção: acrescentar `opacity: 1;` à regra e medir um select. O comentário da linha 23 (6,72:1) hoje não vale para ele.

**Minor**
- `menthoros.css:408-411` e `:288-290`: o desabilitado tem a mesma cor do placeholder e só difere do editável pela cor do texto. Fundo e borda são iguais, e o hover ainda realça a borda. O cursor já é `default`. Sugestão: borda tracejada ou `:has(> :disabled):hover` sem realce. A5 não exige.

**Conferido sem problema**
- **Somente leitura (`:265`):** vence o PatternFly nos modos claro e escuro (mesma especificidade, carregado depois). `.pf-m-readonly` consome a variável.
- **Outras telas:** o efeito alcança também os campos `clipboard` readonly de `field.ftl`, de forma coerente. `pf-m-plain`, que seria sobrescrito para transparente, não é afetado.
- **Especificidade de `> :disabled`:** (0,2,0) vence `> input` (0,1,1). Cobre input, select e textarea, e não atinge radio nem checkbox.
- **Forced colors (Chromium emulado):** o texto desabilitado continua legível.

Firefox não foi verificado: meu script travou nele e o encerrei. A3 (autofill real) também não foi verificado.

VEREDITO: NOT READY
