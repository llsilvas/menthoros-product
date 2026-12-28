---
seq: 2
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: e9c6696dc53ef9b61f1a1d0fe30b825d1b22af4a5bdab4a0335ce5c9564d814e
spec_files: proposal.md=fa3d286429a5
commit: 662813cd
date: 2026-12-28
---
## Gate DoR: `fix-login-readonly-field-contrast`

**Resultado: NOT READY.** Há 2 gaps Major e nenhum Critical. O conserto do campo somente leitura funciona. O que não se sustenta é o que a spec afirma sobre o alcance e os dois modos de cor do remapeamento.

Não li `menthoros-product/reviews/` e não editei nada.

**Limite desta revisão:** não tenho shell, então não rodei Docker, `sha256` nem `git`. Para PatternFly e templates usei uma extração que já existia em `/private/tmp/claude-501/s/956024112273/scratchpad/kc/x/theme/`. Não fui eu que a criei, e não confirmei que veio da imagem 26.7.0. Nada foi medido em navegador; os contrastes abaixo são calculados.

Caminhos usados nas citações:
- `css` = `menthoros-infra/keycloak/themes/menthoros/login/resources/css/menthoros.css`
- `pf` = `.../kc/x/theme/keycloak/common/resources/vendor/patternfly-v5/patternfly.min.css` (minificado, tudo na linha 1)
- `ftl/` = `.../kc/x/theme/keycloak.v2/login/`

### Major 1: a spec ignora o modo escuro do sistema, onde o PatternFly troca o papel de `--100/200/300`

**Na spec:** `proposal.md:25-28` (premissa), `proposal.md:38-41` (mapeamento texto, borda, fundo), `tasks.md:8-10`, `tasks.md:14-23`.

**No código:**
- O tema pai tem `darkMode=true` (`ftl/theme.properties:7`), o tema Menthoros não sobrescreve, e `ftl/template.ftl:68-85` põe `pf-v5-theme-dark` no `<html>` quando o sistema está em modo escuro.
- `pf:1`, regra `:where(.pf-v5-theme-dark) .pf-v5-c-form-control`: somente leitura usa fundo `--200`; desabilitado usa texto `--300` e fundo `--200`.
- `pf:1`, `:where(.pf-v5-theme-dark) .pf-v5-c-button`: `--disabled--Color` é `--300`.
- A premissa "fundo `--300`, texto `--100`" (`proposal.md:25-28`) vale só no modo claro.

**Consequências ao seguir a spec (`--100` = texto suave, `--200` = borda, `--300` = painel):**
- Em modo escuro, texto desabilitado fica `#0E1B30` sobre `#1E293B`, cerca de 1,18:1. Atinge `pf-m-disabled` e botão desabilitado não primário. Não achei nenhum dos dois alcançável nos templates de login hoje (o primário é coberto por `css:506-513`), por isso Major e não Critical. A5 fica falso como regra geral.
- Somente leitura em modo escuro recebe `--mth-borda`, e não `--mth-painel` como a spec diz.
- A task 1.1 não reproduz o defeito numa máquina em modo escuro: o fundo atual ali é `--200` = `#444548`, cerca de 9:1, e não 1,09:1.
- Nenhum critério ou task fixa o `prefers-color-scheme`. A1 e A2 podem passar só no claro (padrão do Playwright).

**Correção:**
- Definir o mapeamento considerando os dois modos, de forma que todo valor usado como texto seja legível sobre o fundo que o acompanha.
- Exigir A1, A2 e A5 em `colorScheme` claro e escuro.
- Fixar o modo na task 1.1 e incluir os dois em 3.1, 3.2, V.1 e V.2.

### Major 2: o remapeamento não alcança os campos desabilitados de perfil, e A5 não tem como prová-lo

**Na spec:** `proposal.md:39-41` ("Corrige a origem para somente leitura e desabilitado, em todas as telas, sem seletor novo"), `proposal.md:58-60` (A5).

**No código:**
- `ftl/user-profile-commons.ftl:89-106` põe `disabled` no `<input>`, e o wrapper não recebe `pf-m-disabled`.
- Em `pf:1`, o único estado desabilitado de `form-control` que consome essas variáveis é `.pf-v5-c-form-control.pf-m-disabled`. Não há seletor `:disabled` nem `:has(:disabled)` para o componente.
- Nenhum `.ftl` de login usa `pf-m-disabled`.
- Esses campos já saem escuros hoje, por `css:260-272` e `css:396-400`, sem nenhuma aparência de desabilitado, e continuam assim depois da mudança.
- `proposal.md:32` registra o fato (`disabled` no input), mas não tira a conclusão.
- Os exemplos de A5 (recuperação, seletor de idioma) não têm campo somente leitura nem desabilitado próprio. A5 também não tem WHEN.

**Correção:**
- Retirar "desabilitado" da promessa do remapeamento, ou dizer como os `input:disabled` serão tratados.
- Reescrever A5 em Given/When/Then, nomeando telas e campos que existem e são alcançáveis (e como chegar lá).

### Minor (corrigir antes ou durante a implementação)
1. `tasks.md:16` e `proposal.md:69-70`: conferir o botão de envio durante o submit não testa nada. O botão é `pf-m-primary`, e `css:506-513` vem depois do PatternFly e vence a regra de desabilitado. Um alvo útil seria um controle desabilitado não primário.
2. `tasks.md:20`: "autofill (simulado)" não diz o mecanismo. Também faltam porta, fixture e comando das medições.
3. `tasks.md:31-33`: V.1 e V.2 sem responsável nem data.
4. Cache (não verificado): o navegador pode manter o `menthoros.css` antigo após o redeploy, se a URL de recursos do Keycloak não mudar sem troca de versão. Conferir os cabeçalhos em V.1, porque o `sha256` servido a um `curl` não prova o que o usuário recorrente vê.
5. `proposal.md:85-86`: não se sabe se o merge publica a imagem sozinho. Resolver antes de V.1.

### Lentes
- **L1 (transação):** não se aplica, não há escrita em banco.
- **L2 (concorrência):** não se aplica.
- **L3 (leitores de estado):** não se aplica, não há estado novo. O alcance das variáveis CSS está em Major 1 e 2.
- **L4 (dados pessoais):** não se aplica.
- **L5 (contrato de API):** não se aplica.
- **L6 (tempo):** não se aplica.
- **L7 (front-end e terceiros):** aplica-se.
  - L7.1: primeira visita carrega `styles.css` e depois `menthoros.css` (`theme.properties:11`). Outra aba, callback, offline e tela de erro não foram verificados. O cache é o Minor 4.
  - L7.2: a página é renderizada no servidor, sem componente montado. O botão de reiniciar navega (`ftl/template.ftl:16-17`), e a change não altera isso.
  - L7.3: nenhum módulo lazy envolvido; é CSS estático.
  - L7.4: li o PatternFly no CSS minificado; nada foi medido em navegador. A hipótese do autofill está declarada como não medida (`proposal.md:76-78`).
- **L8 (critérios e testes):** aplica-se.
  - L8.1: "paleta escura" não tem definição única. No modo escuro pode ser `--mth-painel` ou `--mth-borda`.
  - L8.2: nível é manual e visual. O fixture (login em dois passos) é alcançável por `seed-organization.sh`; faltam comandos (Minor 2).
  - L8.3: A1 mede o efeito (estilo computado e pixel). A5 não (Major 2).
  - L8.4: a task 1.1 falha pelo defeito só no modo claro (Major 1).
  - L8.5: foco, erro e autofill cobertos. O modo de cor não.
  - L8.6: mecanismo manual; porta e isolamento não definidos (Minor 2).
  - L8.7: proposal e tasks batem em A1 a A4. Não há design nem spec delta.
  - L8.8: fenômeno reproduzível em produção, sem responsável nem data (Minor 3).
- **L9 (tamanho):** aplica-se.
  - L9.1: só a L7 além de L8 e L9; a trilha Fast é adequada.
  - L9.2: a proposta não declara dependência de outra change.
  - L9.3: não há migration.
  - L9.4: as suposições sobre navegadores estão declaradas. A limitação do modo escuro e dos campos desabilitados não está.

### Decisões conferidas
| Decisão ou premissa | Resultado |
|---|---|
| `menthoros.css` tem 604 linhas, sem `disabled` nem `readonly` | sustenta (o `sha256` não foi conferido) |
| Globals remapeados em `css:91-116`, sem `disabled-color` | sustenta |
| Cor do input fixa (`css:396-400`) | sustenta |
| A regra `pf-m-readonly` é mais específica que a do tema e usa `--300` | sustenta no modo claro; **não sustenta** no escuro (usa `--200`) |
| `pf-m-disabled` usa `--300` no fundo e `--100` no texto | **não sustenta** no escuro |
| Somente leitura é o macro `username` (`ftl/template.ftl:4-24`, incluído em `:201-229`) | sustenta |
| Desabilitado de perfil vai no `<input>` (`user-profile-commons.ftl:93`) | sustenta |
| O remapeamento corrige somente leitura | sustenta (o `:root` vence o `:where` nos dois modos) |
| O remapeamento corrige desabilitado em todas as telas | **não sustenta** |
| `disabled-color` alimenta botões | sustenta; o botão de envio escolhido para conferir não é afetado |
| Rollback de `loginTheme` descrito no README (`menthoros-infra/README.md:77-85`) | sustenta |
| Imagem 26.7.0 em `docker/Dockerfile.keycloak:7` | sustenta (a spec cita `:5`, que é comentário) |

**Não conferidas:** `sha256` e commit `e435036`; o 1,09:1 medido em produção; a causa do campo de senha branco; o autofill em cada navegador; o comportamento de publicação no Railway; o cache de recursos.

VEREDITO: NOT READY
