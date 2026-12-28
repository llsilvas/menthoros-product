---
seq: 3
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 2
reviewer: codex
verdict: NOT READY
spec_hash: d4769f910560abb70840e2cf17165e55e8d8c1869cbd5e014b147c1b744d79a2
spec_files: proposal.md=9e54985a6380
commit: 662813cd
date: 2026-12-28
---
Conferi o commit `e435036`, o hash do CSS, o tema, o Dockerfile, o Compose e os scripts. A inspeção foi estática: o acesso ao Docker foi negado; não reconfirmei os templates herdados na imagem. Nenhum arquivo foi editado nem `menthoros-product/reviews/` acessado.

- **Major — Reprodução depende de banco preexistente.** A task 1.1 não funciona com os padrões em volume novo: [docker-compose.yml:17](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-infra/docker-compose.yml:17) cria `menthoros`, mas o Keycloak conecta a `keycloak` na linha 90; a inicialização adicional está comentada. Documentar provisionamento ou precondição verificável.

- **Major — Medição pode produzir falsos negativos.** `proposal.md:58–59` define texto pela cor do glifo, sem separar pixels suavizados da cor efetiva. A [orientação WCAG](https://www.w3.org/WAI/WCAG20/Understanding/contrast-minimum.html) recomenda avaliar as cores subjacentes, evitando interferência de antialiasing. Definir cálculo com cor efetiva do texto, composição do fundo e captura como evidência visual.

- **Major — A correção específica para Safari não tem prova correspondente.** A proposta justifica `-webkit-text-fill-color` pelo campo desabilitado no Safari, mas 3.2 não especifica navegador; Safari aparece explicitamente apenas no autofill. Exigir A5 no Safari real, nos dois modos.

- **Minor — A5 pode passar sem distinguir desabilitado de editável.** A task 3.2 exige captura e contraste, mas não comparação das cores, embora A5 exija texto diferente. O CSS atual fixa a mesma cor para inputs (`menthoros.css:396`). Acrescentar essa comparação ao resultado esperado.

- **Minor — Recuperação/redefinição não têm preparação reproduzível.** `sync-realm.sh:139–140` exige credenciais SMTP; o realm configura SMTP autenticado. As tasks não definem caixa de teste, entrega de mensagem ou caminho alternativo para alcançar a redefinição. Explicitar a preparação.

- **Minor — O seed tem entrada obrigatória omitida.** `seed-organization.sh:50` aborta sem `SEED_PASSWORD`. A task 1.1 manda executá-lo sem registrar esse requisito; ele também já cria o usuário. Definir uma única preparação da conta.

- **Minor — Autofill simulado não prova aplicação da regra.** A task 3.1 injeta as próprias declarações de `menthoros.css:419–426`, contornando justamente a hipótese de rejeição dos seletores. Identificar essa prova como teste da paleta; reservar compatibilidade à execução real.

- **Minor — Matriz exige combinações inexistentes.** A2/3.1 cruzam todas as telas e estados, enquanto a própria proposta reconhece ausência de readonly em algumas telas. Enumerar combinações aplicáveis e justificar os casos não aplicáveis.

- **Minor — Correção tardia pode invalidar evidências anteriores.** A task 3.4 permite alterar CSS após 3.1–3.3, sem exigir repetição das verificações afetadas.

- **Minor — Referência de deploy é móvel.** V.1 compara com o SHA do `main`, que pode avançar. Vincular evidências ao commit e à imagem efetivamente implantados.

VEREDITO: NOT READY
