---
seq: 4
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 2
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: d4769f910560abb70840e2cf17165e55e8d8c1869cbd5e014b147c1b744d79a2
spec_files: proposal.md=9e54985a6380
commit: 662813cd
date: 2026-12-28
---
# DoR: `fix-login-readonly-field-contrast` (Fast, S)

**Veredito: NOT READY** (1 Major, 0 Critical). O conserto em CSS se sustenta. O gap é a chegada dele a quem já visitou o login.

**Sobre a evidência**
- Não li `menthoros-product/reviews/`.
- Não tenho execução de comandos, então não rodei Docker.
- O PatternFly e os templates `keycloak.v2` vieram de uma extração que já estava em `/private/tmp/claude-501/s/956024112273/scratchpad/kc/x/theme/`. Não conferi a origem dela contra a imagem.
- O tema `base` não está extraído, e não li os jars.

## Major

**M1. O risco de cache não tem mitigação, e V.1 e a métrica dependem de um comportamento não conferido.**
- **Na spec:** `proposal.md:83-84` cita o CSS antigo em cache e só manda conferir. `tasks.md:38-41` (V.1) espera o sha256 do `main` num navegador que já visitou o login. `proposal.md:76` promete 0 campo abaixo de 4,5:1.
- **Evidência:** `theme.properties:11` usa o nome fixo `css/menthoros.css`, e o `template.ftl:58` do `keycloak.v2` monta `${url.resourcesPath}/${style}`, sem nada derivado do conteúdo.
- **Do meu conhecimento do Keycloak, não verificado no código nem medido:** o hash em `/resources/<hash>/` muda com a versão do Keycloak, não com o conteúdo do tema, e os recursos saem com `max-age` de 30 dias em `start`.
- **Cenário:** o treinador já visitou o login, há redeploy com a mesma 26.7.0, e o navegador segue com o CSS antigo (campo a 1,09:1) por até 30 dias. V.1 falha, e consertar exige mudar o que se constrói.
- **Como fechar:**
  - Medir antes: `curl -sI` no CSS de produção para ver o `Cache-Control`, e ver se o `<hash>` muda após um rebuild com outro CSS.
  - Se confirmar, incluir na task 2.1 a troca de URL (renomear o arquivo CSS e ajustar `styles=`, com a task e V.1 citando o novo nome).
  - A alternativa é declarar a limitação com o tamanho real (até 30 dias) e ajustar V.1 e a métrica.
  - Se a medição mostrar que a URL muda ou que há revalidação, o gap cai. Basta registrar o resultado.

## Minor (corrigir antes ou durante a implementação)

1. **A5 e task 3.2:** o `verify` (`tasks.md:29`) só pede contraste ≥ 4,5:1. Hoje o campo desabilitado já passa nisso (`menthoros.css:396-400`). Falta o "texto diferente do campo editável" de `proposal.md:70`, único ponto que falha no baseline.
2. **A5:** dizer que o usuário pode ver o atributo e só o admin edita. Sem permissão de leitura, o campo não aparece.
3. **Task 3.1:** o autofill simulado (`tasks.md:24-26`) não prova que os seletores casam. Só 3.4 e V.2 provam A2 "preenchido pelo navegador" e A3. Vale escrever isso, e Firefox só entra em 3.4.
4. **Medição sem comando:** não há script nem local do Playwright, e o repo não tem harness que eu tenha visto. Dizer como rodar e onde o script fica, mesmo descartável.
5. **Task 1.1, ambiente local:**
   - `sync-realm.sh:94-99` e `seed-organization.sh:15-17` chamam `KEYCLOAK_URL` com `curl` no host. Não achei `host.docker.internal` no `/etc/hosts`, e não testei se resolve.
   - O `ENV_FILE` também precisa das credenciais admin e de `KC_SMTP_USER` e `KC_SMTP_PASSWORD` (`sync-realm.sh:57-59,139-140`).
   - O seed exige `SEED_PASSWORD` (`seed-organization.sh:50`).
6. **Rollback por `loginTheme`** (`proposal.md:81-82`, `README.md:77-85` do infra): pelo meu conhecimento, omitir o campo no import pode não desfazer o valor no realm. Não verifiquei. O rollback por revert e redeploy continua valendo, mas sofre o mesmo cache de M1.
7. **Celular:** A3 não diz se iOS e Android entram. Não conferi se o iOS Safari reduz a opacidade de campo desabilitado. `-webkit-text-fill-color` sozinho pode não bastar ali.
8. **Referência errada:** `proposal.md:21` cita `Dockerfile.keycloak:5`, mas o `FROM` está na linha 7.

## Lentes

- **L1 (transação):** não se aplica, não há escrita em banco pela aplicação.
- **L2 (concorrência):** não se aplica.
- **L3 (leitores de estado):** não se aplica, não há dado nem estado novo.
- **L4 (deleção e dados de saúde):** não se aplica.
- **L5 (API):** não se aplica, sem endpoint nem spec delta.
- **L6 (tempo):** não se aplica.
- **L7 (front e terceiros):** aplica-se.
  - L7.1: na primeira visita vem o CSS novo. Em navegador que já visitou, ver M1. Aba já aberta segue com o antigo até recarregar. O callback de login e o offline não são afetados pelo CSS. A tela de erro não foi conferida.
  - L7.2: não há comportamento nem controle novo, só CSS.
  - L7.3: não há módulo lazy envolvido.
  - L7.4: li o PatternFly no `patternfly.min.css` extraído. Autofill e cache não foram medidos (M1).
- **L8 (critérios e testes):** aplica-se.
  - L8.1: "fundo", "texto" e "contraste" estão definidos (`proposal.md:58-59`). "Como hoje" é comparado por captura (3.3).
  - L8.2: há nível (manual e navegador) e fixtures alcançáveis, sem comando (Minor 4).
  - L8.3: mede o pixel, que é o efeito. A exceção é o autofill simulado (Minor 3).
  - L8.4: a task 1.1 reproduz o 1,09:1 no modo claro. O contraprova de A5 é fraca (Minor 1).
  - L8.5: cobre modo claro e escuro. Outras ordens de evento não foram tratadas e pouco importam para CSS.
  - L8.6: compose local, `KC_PORT`, Chromium e WebKit. Não há specs paralelas.
  - L8.7: proposal e tasks concordam, salvo o `verify` de A5. Não há design nem spec delta.
  - L8.8: V.1 e V.2 têm dono e prazo, e rodam em produção. Para o navegador com cache, ver M1.
- **L9 (tamanho):** aplica-se.
  - L9.1: só L7 além de L8 e L9. A trilha Fast é adequada.
  - L9.2: não há dependência declarada. `migrate-keycloak-dev-to-repo-build/design.md` cita o tema, e não conferi colisão.
  - L9.3: não há migration.
  - L9.4: a limitação de cache não está dimensionada (M1).

## Decisões conferidas

| Decisão ou premissa | Resultado |
|---|---|
| `menthoros.css` tem 604 linhas, sem `disabled` nem `readonly`; texto fixo em `:396-400`; remapeamento em `:91-116` | sustenta |
| `darkMode=true` no `keycloak.v2`, não sobrescrito; classe escura aplicada pelo `template.ftl:68-85` | sustenta |
| `pf-m-readonly` usa a variável de fundo, `#f0f0f0` no claro e `#444548` no escuro | sustenta |
| Definir a variável em `.pf-v5-c-form-control` vence nos dois modos (a regra escura é `:where(.pf-v5-theme-dark) .pf-v5-c-form-control`, mesma especificidade, carregada antes) | sustenta (leitura do CSS; falta medir na 2.1) |
| Campo somente leitura é o macro `username` (`template.ftl:4-24`) | sustenta |
| Perfil desabilitado põe `disabled` no input, sem modificador no wrapper (`user-profile-commons.ftl:89-93`). O input também leva `pf-v5-c-form-control`, e `> :disabled` casa mesmo assim | sustenta |
| PatternFly sem regra `:disabled` para o campo (só a de `option` em placeholder) | sustenta |
| `> :disabled` (0,2,0) vence `> input` e `> select` (0,1,1) | sustenta |
| Troca e recuperação de senha sem campo somente leitura próprio | sustenta (`keycloak.v2`) |
| Nenhum `.ftl` usa `pf-m-disabled` | sustenta no `keycloak.v2`; `base` não conferido |
| V.1 recebe o CSS novo em navegador que já visitou o login | não conferido (M1) |

**Não conferidos:**
- sha256 do CSS e o commit `e435036`
- o 1,09:1 medido em produção (a conta com as duas cores é coerente)
- templates do `base`, inclusive a tela de atualização de perfil usada em A5
- comportamento real do autofill
- como o deploy no Railway é disparado

VEREDITO: NOT READY
