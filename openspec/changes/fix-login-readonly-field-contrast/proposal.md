# Proposal: fix-login-readonly-field-contrast

**Tamanho:** S · **Trilha:** Fast (um repo, `menthoros-infra`; só CSS do tema de login; sem contrato, schema, realm ou `.ftl`)
**Iniciativa:** nenhuma — defeito de tela de login, sem iniciativa auditada
**Gaps:** nenhum (o GAP-195 fica em Evidências: o verificador não aceita gap em change sem iniciativa)
**Evidências:** GAP-195 · HND-login-campo-usuario-ilegivel-20261228 (com o print do passo de senha) · EV-20261228-544 · EV-20261228-545

## Status

- Proposta em 2026-12-28. **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`** (handoff, seção 1): autoriza só a spec.

## Por que

Na tela da senha, o usuário não lê o nome que digitou: o campo somente leitura sai com texto `#F8FAFC` sobre fundo
`#F0F0F0` (contraste 1,09:1, medido em produção em 2026-12-28). Atinge treinador, atleta e ADMIN.

## Premissas conferidas

`menthoros-infra@e435036`; templates e PatternFly extraídos da imagem `quay.io/keycloak/keycloak:26.7.0`
(a do `docker/Dockerfile.keycloak:5`).

- `menthoros.css` tem sha256 `7dded822…c6c0` (604 linhas), e não contém `disabled` nem `readonly`.
- O tema remapeia os globals do PatternFly (`menthoros.css:91-116`), mas não a família `disabled-color`.
- A cor do texto do input é fixa em `var(--mth-texto)` (`menthoros.css:396-400`).
- PatternFly: `.pf-v5-c-form-control.pf-m-readonly` troca o fundo por `--m-readonly--BackgroundColor`, que vale
  `var(--pf-v5-global--disabled-color--300)` = `#f0f0f0`. A regra é mais específica que a `.pf-v5-c-form-control`
  do tema, então o `--mth-painel` declarado lá não vale para o campo somente leitura. O estado `pf-m-disabled` usa o
  mesmo `--300` no fundo e `--100` (`#6a6e73`) no texto.
- O campo somente leitura é o macro `username` de `keycloak.v2/login/template.ftl`
  (`input#kc-attempted-username`). Ele aparece em qualquer tela em que o usuário já foi identificado, não só na de
  senha.
- Campos desabilitados de perfil (`user-profile-commons.ftl:93`) põem `disabled` no `<input>`, não no wrapper.

## O que muda

Em `keycloak/themes/menthoros/login/resources/css/menthoros.css`:

- Remapear `--pf-v5-global--disabled-color--100/200/300` no `:root` para a paleta escura (texto
  `--mth-texto-suave`, borda `--mth-borda`, fundo `--mth-painel`). Corrige a origem para somente leitura e
  desabilitado, em todas as telas, sem seletor novo.
- Autofill: a regra atual (`menthoros.css:419-426`) só muda se a verificação com senha salva real falhar.

## Fora de escopo

- Versão do Keycloak, template `.ftl` próprio, layout, marca, foto.
- Fluxo de autenticação (PKCE, realm, clients, política de senha).
- Lista oficial de navegadores suportados.

## Critérios de aceite

- **A1** — GIVEN a tela de senha após informar o usuário, WHEN ela abre, THEN o campo somente leitura mostra o valor
  com contraste ≥ 4,5:1 contra o próprio fundo, e o fundo é da paleta escura (estilo computado e pixel do print).
- **A2** — GIVEN qualquer campo do formulário de login, recuperação ou redefinição de senha, WHEN está em estado
  normal, foco, erro, preenchido pelo navegador ou somente leitura, THEN o contraste é ≥ 4,5:1.
- **A3** — GIVEN uma credencial salva de verdade, WHEN o navegador ou o gerenciador de senhas preenche o campo em
  Chromium, WebKit ou Firefox, THEN o fundo segue escuro e o texto legível.
- **A4** — GIVEN as telas de login, WHEN o usuário entra por autofill ou erra a senha, THEN o preenchimento
  automático funciona e foco e mensagem de erro aparecem como hoje.
- **A5** — GIVEN um campo somente leitura ou desabilitado em qualquer tela do tema (troca de senha, recuperação,
  seletor de idioma), THEN ele segue a paleta escura.

## Métrica de sucesso

0 campo do formulário de login com contraste < 4,5:1 em qualquer estado, medido na tela de produção. Para o
treinador: entra sem dúvida sobre qual conta está usando; a rotina não muda.

## Riscos e mitigações

- `disabled-color` também alimenta botões e outros componentes desabilitados do PatternFly: conferir o botão de
  envio durante o submit (task 2.1).
- O tema é a porta de entrada: rollback por revert + rebuild da imagem, ou o rollback de `loginTheme` descrito no
  `README.md` do `menthoros-infra`.

## Open Questions & Assumptions

- **Hipótese (não medida):** o campo de senha branco relatado pelo fundador vem do autofill. Um caminho possível é o
  engine descartar a lista inteira `:-webkit-autofill, :autofill` por não conhecer um dos seletores.
  Quem responde: a verificação V.2.
- **Aberto (fundador):** em que navegador e aparelho o campo de senha saiu branco, e se chegou preenchido pelo
  gerenciador? Só prioriza o engine da verificação.
- **Assumido (fundador confirma):** o conserto vale para todas as telas do tema, não só a de login (A2, A5).
- **Assumido (fundador confirma):** verificação mínima em Chromium, WebKit/Safari e Firefox; não há lista oficial.
- **Assumido:** o campo somente leitura pode ter o mesmo fundo do editável; o botão de reiniciar ao lado já indica
  que o valor está fixo.
- **Aberto (fundador, no Railway):** o merge em `main` do `menthoros-infra` publica a imagem do Keycloak sozinho, ou
  o redeploy é manual? O repositório não registra.
