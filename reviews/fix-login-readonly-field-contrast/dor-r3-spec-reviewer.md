---
seq: 6
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 3
reviewer: spec-reviewer
verdict: READY
spec_hash: a1cd0b180dbdf0c0e6ab6c8e7d8dafcffddf928bf59678a69bd9a725bddedfbc
spec_files: proposal.md=17d22f7899a9
commit: 662813cd
date: 2026-12-28
---
## DoR — `fix-login-readonly-field-contrast` (Fast, S): READY

Não há gap Critical nem Major. Não li nem vi `menthoros-product/reviews/`. Nada foi editado.

Caminhos usados:
- Spec: `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/fix-login-readonly-field-contrast/`
- Tema: `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-infra/keycloak/themes/menthoros/login/`
- Imagem extraída: `/private/tmp/claude-501/s/407756206729/scratchpad/kc/`

### Gaps Minor (corrigir antes ou durante a implementação)
1. **A2, autofill em recuperação e redefinição não é exercitado.** A2 (`proposal.md:65-67`) inclui "preenchido pelo navegador" para as quatro telas. A 3.1 (`tasks.md:33-34`) simula só usuário e senha, e 3.4/V.2 falam do login. A regra CSS é a mesma (`menthoros.css:419-426`). Basta estender a simulação da 3.1 ou restringir o texto do A2.
2. **Senha do seed.** A 1.1(d) não diz que `SEED_PASSWORD` precisa de 12 ou mais caracteres. O realm exige `length(12)` (`keycloak/menthoros-realm.json:11`) e `seed-organization.sh:53-54` falha na criação do usuário.
3. **Worktree sem `.env`.** O serviço `app` declara `env_file: .env` (`docker-compose.yml:117-118`), arquivo ignorado que não vem no worktree. Não testei se o `docker compose up keycloak` reclama da falta; vale prever a cópia na 1.1.
4. **Linha de base de A4 e A5.** A 3.3 pede captura "antes e depois" e a A5 compara com o campo editável, mas só a 1.1 roda antes do CSS. Capturar ali o erro de senha e o campo desabilitado.
5. **Medição sem comando.** O script Playwright é "descartável, fora do repo" (`tasks.md:6-7`), sem nome nem comando. Aceitável no Fast, desde que a tabela da 3.1 seja anexada.
6. **Mobile fora da verificação mínima** (`proposal.md:96-97`). O próprio tema cita o treinador entrando pelo telefone (`menthoros.css:594-596`). A premissa ainda espera confirmação do fundador.

### Lentes
- **L1, L2:** não se aplicam (nenhuma escrita em banco nem concorrência).
- **L3:** não se aplica (nenhum campo ou estado novo).
- **L4:** não se aplica (sem exclusão nem dado pessoal novo).
- **L5:** não se aplica (sem endpoint).
- **L6:** não se aplica (o cache de 4 h é tratado em L7).
- **L7:** aplica (CSS, navegador, PatternFly, cache).
  - L7.1: a primeira visita recebe o CSS novo. Quem já visitou pode ver o antigo por até 4 h (`proposal.md:85-87`). Aba já aberta só muda ao recarregar. A tela de erro e o offline não foram verificados. Service worker do front: não verificado.
  - L7.2: não há componente nem controle novo, então não há input a perder.
  - L7.3: não há módulo lazy afetado. O script de modo escuro é um módulo `async blocking="render"` (`template.ftl:68-87`).
  - L7.4: a cascata do PatternFly foi conferida no `pf.css` da imagem, e a ordem em `theme.properties:11`. O autofill está declarado como hipótese, a medir em 3.4/V.2. "O Safari ignora `color` em desabilitado" e o `max-age=14400` não foram verificados. O primeiro não muda o que se constrói, porque as duas propriedades são declaradas.
- **L8:** aplica.
  - L8.1: "texto", "fundo" e contraste têm definição única (`proposal.md:58-61`). "Legível" (A3) fica coberto pelo limite de 4,5 de A2.
  - L8.2: nível e fixture estão definidos (Keycloak local, seed, atributo na 3.2). O comando não está nomeado (Minor 5).
  - L8.3: mede o efeito (cor computada e pixel do fundo).
  - L8.4: a 1.1 reproduz o 1,09:1 na linha de base. A5 não tem captura de base (Minor 4).
  - L8.5: a 3.4 manda repetir 3.1 a 3.3 se o CSS mudar. A combinação de autofill é o Minor 1.
  - L8.6: compose local, porta `KC_PORT` (8080), usuário do seed, sem specs paralelas.
  - L8.7: proposal e tasks concordam. Não há design nem spec delta.
  - L8.8: V.1 e V.2 têm dono, prazo e ambiente (`tasks.md:49-55`).
- **L9:** aplica.
  - L9.1: só uma lente além de L8 e L9, então a trilha Fast é adequada.
  - L9.2: não há dependência declarada.
  - L9.3: não há migration.
  - L9.4: o cache está descrito no tamanho real. A exclusão de mobile é o Minor 6.

### Decisões conferidas no código
| Decisão ou premissa | Resultado |
|---|---|
| `menthoros.css` tem 604 linhas, sem `disabled` nem `readonly`; globals em `:91-116` sem `disabled-color`; cor do input fixa em `:396-400` | sustenta |
| `darkMode=true` (`theme.properties:7` do v2), não sobrescrito; classe aplicada em `template.ftl:68-85` | sustenta |
| `.pf-m-readonly` usa `--m-readonly--BackgroundColor`: `#f0f0f0` no claro, `#444548` no escuro | sustenta |
| Declarar a variável em `.pf-v5-c-form-control` vence nos dois modos: a regra escura usa `:where(.pf-v5-theme-dark)` e o tema carrega depois | sustenta (pela cascata; a 2.1 prova no navegador) |
| Somente leitura é o macro `username` (`template.ftl:4-24`, classe `kcFormReadOnlyClass`) | sustenta |
| Perfil desabilitado põe `disabled` no `<input>` sem classe no wrapper (`user-profile-commons.ftl:89-107`) | sustenta |
| PatternFly sem regra `:disabled` para o campo (só `select :disabled` de opção) | sustenta |
| `.pf-v5-c-form-control > :disabled` (0,2,0) vence `> input` (0,1,1); o input do perfil é filho direto do wrapper | sustenta |
| Contrastes de 1,09:1 e 6,72:1 | sustenta (1,09 recalculado; 6,72 confere com `menthoros.css:21`) |
| Banco `keycloak` não é criado pelo compose (`docker-compose.yml:17,90`) | sustenta |
| Recuperação e redefinição sem campo somente leitura próprio | sustenta |

**Não conferido:** sha256 do CSS (não tenho shell), medição de 1,09:1 em produção, `max-age=14400`, comportamento do Safari em campo desabilitado, causa do campo de senha branco (a spec a declara como hipótese) e o redeploy automático do Railway (questão aberta, não bloqueia).

VEREDITO: READY
