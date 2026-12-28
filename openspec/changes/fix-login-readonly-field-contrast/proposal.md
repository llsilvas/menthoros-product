# Proposal: fix-login-readonly-field-contrast

**Tamanho:** S · **Trilha:** Fast (um repo, `menthoros-infra`; só CSS do tema de login; sem contrato, schema, realm ou `.ftl`)
**Iniciativa:** nenhuma — defeito de tela de login, sem iniciativa auditada
**Gaps:** nenhum (o GAP-195 fica em Evidências: o verificador não aceita gap em change sem iniciativa)
**Evidências:** GAP-195 · HND-login-campo-usuario-ilegivel-20261228 (com o print do passo de senha) · EV-20261228-544 · EV-20261228-545

## Status

- Proposta em 2026-12-28. **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`** (handoff, seção 1): autoriza só a spec.

## Por que

Na tela da senha, com o sistema operacional em modo claro, o usuário não lê o nome que digitou: o campo somente
leitura sai com texto `#F8FAFC` sobre fundo `#F0F0F0` (1,09:1, medido em produção em 2026-12-28). Atinge treinador,
atleta e ADMIN.

## Premissas conferidas

`menthoros-infra@e435036`; templates e PatternFly extraídos da imagem `quay.io/keycloak/keycloak:26.7.0`
(a do `docker/Dockerfile.keycloak:7`).

- `menthoros.css` tem sha256 `7dded822…c6c0` (604 linhas), e não contém `disabled` nem `readonly`.
- O tema remapeia os globals do PatternFly (`menthoros.css:91-116`), mas não a família `disabled-color`.
- A cor do texto do input é fixa em `var(--mth-texto)` (`menthoros.css:396-400`).
- O `keycloak.v2` tem `darkMode=true` (`login/theme.properties:7`), o tema Menthoros não sobrescreve, e
  `login/template.ftl:68-85` põe `pf-v5-theme-dark` no `<html>` quando o sistema está em modo escuro.
- `.pf-v5-c-form-control.pf-m-readonly` usa como fundo `--pf-v5-c-form-control--m-readonly--BackgroundColor`. Essa
  variável vale `disabled-color--300` (`#f0f0f0`) no modo claro e `disabled-color--200` (`#444548`) no escuro. O
  defeito de 1,09:1 é do modo claro. A variável do tema `--BackgroundColor: var(--mth-painel)` perde para essa regra,
  que é mais específica.
- O campo somente leitura é o macro `username` de `login/template.ftl:4-24` (`input#kc-attempted-username`). Ele
  aparece em telas em que o usuário já foi identificado.
- Campos desabilitados de perfil (`user-profile-commons.ftl:93`) põem `disabled` no `<input>`, sem classe no wrapper.
  Nenhum `.ftl` de login usa `pf-m-disabled`, e o PatternFly não tem regra `:disabled` para o campo. Hoje o input
  desabilitado sai igual ao editável (`menthoros.css:396-400`).

## O que muda

Em `keycloak/themes/menthoros/login/resources/css/menthoros.css`, sem remapear variável global:

- No bloco `.pf-v5-c-form-control` que já existe: `--pf-v5-c-form-control--m-readonly--BackgroundColor:
  var(--mth-painel)`. O tema é carregado depois do PatternFly com a mesma especificidade das regras de modo escuro,
  então vale nos dois modos (a provar na task 2.1). Botões e outros componentes não mudam.
- Input desabilitado: `.pf-v5-c-form-control > :disabled` com texto `--mth-texto-suave` sobre `--mth-painel`
  (6,72:1), incluindo `-webkit-text-fill-color` (o Safari ignora `color` em campo desabilitado).
- Autofill: a regra atual (`menthoros.css:419-426`) só muda se a verificação com senha salva real falhar, e depois de
  registrar qual regra e qual propriedade venceram.

## Fora de escopo

- Versão do Keycloak, template `.ftl` próprio, layout, marca, foto.
- Fluxo de autenticação (PKCE, realm, clients, política de senha).
- Lista oficial de navegadores suportados.

## Critérios de aceite

Todos valem com `prefers-color-scheme` claro e escuro. Contraste pela fórmula WCAG entre duas cores: **texto** é a
cor efetiva declarada no estilo computado (`-webkit-text-fill-color`, senão `color`, composta com a opacidade), e não
o pixel do glifo, que o antialiasing mistura com o fundo; **fundo** é o pixel do print na área do campo, fora dos
glifos. O print fica como evidência visual.

- **A1** — GIVEN a tela de senha após informar o usuário, WHEN ela abre, THEN o campo somente leitura mostra o valor
  com contraste ≥ 4,5:1, sobre fundo `--mth-painel`.
- **A2** — GIVEN os campos das telas de usuário, senha, recuperação e redefinição de senha, WHEN estão em estado
  normal, foco, erro, preenchido pelo navegador ou somente leitura, THEN o contraste é ≥ 4,5:1.
- **A3** — GIVEN uma credencial salva de verdade, WHEN o gerenciador de senhas nativo do Chrome, do Safari ou do
  Firefox preenche o campo, THEN o fundo segue escuro e o texto legível.
- **A4** — GIVEN as telas de login, WHEN o usuário entra por autofill ou erra a senha, THEN o preenchimento
  automático funciona e foco e mensagem de erro aparecem como hoje.
- **A5** — GIVEN um usuário com um atributo de perfil que só o admin edita, WHEN abre a tela de atualização de perfil,
  THEN o campo desabilitado mostra o valor com contraste ≥ 4,5:1 sobre `--mth-painel` e texto diferente do campo
  editável. Das demais telas citadas no handoff, troca e recuperação de senha não têm campo somente leitura próprio
  nos templates (cobertas por A2), e o seletor de idioma não tem estado desabilitado.

## Métrica de sucesso

0 campo abaixo de 4,5:1 no que se mede em produção: usuário, senha e somente leitura (V.1) e autofill (V.2), nos dois
modos. Para o treinador: entra sem dúvida sobre qual conta está usando; a rotina não muda.

## Riscos e mitigações

- O tema é a porta de entrada: rollback por revert + redeploy da imagem (sujeito ao mesmo cache de 4 horas).
- Cache: o CSS de produção sai com `cache-control: max-age=14400` (medido em 2026-12-28, atrás do Cloudflare), e o
  tema usa o nome fixo `css/menthoros.css`. Por até **4 horas** após o redeploy, quem já visitou o login pode ver o
  CSS antigo. Aceito sem renomear o arquivo; V.1 mede depois desse prazo.

## Open Questions & Assumptions

- **Hipótese (não medida):** o campo de senha branco relatado pelo fundador vem do autofill. Um caminho possível é o
  engine descartar a lista inteira `:-webkit-autofill, :autofill` por não conhecer um dos seletores.
  Quem responde: a verificação V.2.
- **Aberto (fundador):** em que navegador e aparelho o campo de senha saiu branco, e se chegou preenchido pelo
  gerenciador? Só prioriza o engine da verificação.
- **Assumido (fundador confirma):** o conserto vale para todas as telas do tema, não só a de login (A2, A5).
- **Assumido (fundador confirma):** verificação mínima em Chrome, Safari e Firefox nas versões atuais, no desktop;
  iOS e Android ficam fora da verificação mínima; não há lista oficial.
- **Hipótese:** o fundador usa o sistema em modo escuro ou claro, não registrado. No escuro o campo somente leitura
  atual não reproduz o 1,09:1.
- **Assumido:** o campo somente leitura pode ter o mesmo fundo do editável; o botão de reiniciar ao lado já indica
  que o valor está fixo.
- **Aberto (fundador, no Railway):** o merge em `main` do `menthoros-infra` publica a imagem do Keycloak sozinho, ou
  o redeploy é manual? O repositório não registra. Não bloqueia: V.1 exige registrar o deploy conferido.
