---
seq: 10
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 5
reviewer: spec-reviewer
verdict: READY
spec_hash: a1cd0b180dbdf0c0e6ab6c8e7d8dafcffddf928bf59678a69bd9a725bddedfbc
spec_files: proposal.md=17d22f7899a9
commit: 662813cd
date: 2026-12-28
---
## Gate DoR: `fix-login-readonly-field-contrast` (Fast, S)

**Veredito: READY.** Não encontrei gap Critical nem Major. Não li `menthoros-product/reviews/` e não editei nada.

As decisões centrais de CSS se sustentam no `pf.css` e nos templates da 26.7.0. Há critérios em Given/When/Then, métrica, escopo e fora de escopo, rollback e riscos, e tasks com validação. Não há migration, contrato de API nem dependência de outra change.

### Gaps Minor (resolver antes ou durante a implementação)
1. **Origem do login local (`tasks.md:16,22`).** A task 1.1 define `KEYCLOAK_URL` com `host.docker.internal` e não diz o host para abrir `/realms/menthoros/account`. Em HTTP fora de `localhost` não há contexto seguro, e o PKCE do account console tende a falhar. Vale escrever `http://localhost:8080/...`. Não testado.
2. **Compose a partir de worktree (`tasks.md:12-14`).** O `app` declara `env_file: .env` (`menthoros-infra/docker-compose.yml:117-118`), e um worktree novo não leva arquivos ignorados. Algumas versões do compose falham mesmo subindo só `postgres` e `keycloak`. Os `container_name` fixos (`docker-compose.yml:15,69`) também colidem com uma stack já de pé. Não verificado em execução.
3. **Desabilitado em radio e checkbox (`proposal.md:46,70-72`).** A regra `.pf-v5-c-form-control > :disabled` não alcança os inputs de `user-profile-commons.ftl:214-220`. Não achei no `menthoros-realm.json` atributo de perfil declarado que use esse tipo. Basta dizer que A5 vale para campos de texto, textarea e select.
4. **V.1 e V.2 (`tasks.md:54-60`)** não têm linha `verify:` dizendo onde registrar o resultado.

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED` (`proposal.md:10`) não é gap de DoR, mas a implementação ainda depende dessa autorização.

## Lentes
- **L1 Transação:** não se aplica, não há escrita em banco.
- **L2 Concorrência:** não se aplica.
- **L3 Leitores de estado:** não se aplica, não há dado novo.
- **L4 Deleção e dados de saúde:** não se aplica.
- **L5 API:** não se aplica, não há endpoint.
- **L6 Tempo:** não se aplica ao comportamento. A janela de cache de 4 h é procedimento de V.1.
- **L7 Front e terceiros:** aplica-se.
  - L7.1: a primeira visita recebe o CSS novo. Quem já visitou pode ver o antigo por até 4 h (`proposal.md:84-86`). O polling entre abas (`template.ftl:102-110`) não é afetado pelo CSS. A tela de login já é pública. Offline não se aplica. A tela de erro não foi verificada.
  - L7.2: a change não cria controle nem comportamento. O botão de reiniciar (`template.ftl:16-17`) já existe.
  - L7.3: não há módulo lazy envolvido.
  - L7.4: a cascata foi lida no `pf.css` (minificado, linha 1). O comportamento do Safari em campo desabilitado (`proposal.md:46`) e o do autofill não foram medidos por mim. As tasks 3.4 e V.2 os medem.
- **L8 Critérios e testes:** aplica-se.
  - L8.1: contraste, texto e fundo têm definição única (`proposal.md:58-61`). Somente leitura e desabilitado são distinguidos em `proposal.md:32-36`.
  - L8.2: o nível é script Playwright descartável mais verificação manual, com o ambiente em `tasks.md:11-22`. A fixture de A5 (`tasks.md:40-41`) é alcançável, porque atributo só leitura vira `disabled` (`user-profile-commons.ftl:93`). O script não é versionado, então não há comando de regressão.
  - L8.3: mede o efeito (cor computada e pixel do fundo), não o evento.
  - L8.4: a task 1.1 reproduz 1,09:1 antes da mudança. Em A5, a asserção "texto diferente do editável" falha no baseline, já que `menthoros.css:396-400` pinta os dois igual.
  - L8.5: claro e escuro estão cobertos, e há repetição de 3.1 a 3.4 se o CSS mudar. A troca de esquema com a página aberta (`template.ftl:75`) não é testada, e o efeito é só de CSS.
  - L8.6: Keycloak local, `KC_PORT` 8080, volume novo. Não há specs paralelas.
  - L8.7: proposal e tasks são coerentes. Não há design nem spec delta.
  - L8.8: V.1 e V.2 têm dono e prazo (2 dias após o merge) em produção.
- **L9 Tamanho:** aplica-se.
  - L9.1: só a L7 além de L8 e L9, então Fast é adequado.
  - L9.2: não há dependência declarada.
  - L9.3: não há migration.
  - L9.4: a limitação de cache está no tamanho certo. O `max-age` de produção não foi verificado por mim.

## Decisões conferidas no código
| Decisão ou premissa | Resultado |
|---|---|
| Fundo do somente leitura vem de `--m-readonly--BackgroundColor`: `#f0f0f0` no claro, `#444548` no escuro (`pf.css:1`) | sustains |
| Sobrescrever a variável em `.pf-v5-c-form-control` vale nos dois modos. O bloco escuro é `:where(.pf-v5-theme-dark) .pf-v5-c-form-control`, de mesma especificidade, e o tema carrega depois (`login/theme.properties:11`, `template.ftl:47-60`) | sustains |
| `--BackgroundColor` do tema perde para `.pf-m-readonly`, mais específico (`menthoros.css:261`) | sustains |
| `darkMode=true` e classe no `<html>` (`keycloak.v2/login/theme.properties:7,131`, `template.ftl:68-88`) | sustains |
| O campo somente leitura é o macro `username` (`template.ftl:4-24`, classe `pf-m-readonly`) | sustains |
| Campo desabilitado usa `disabled` no input, sem `pf-m-disabled`, e o PatternFly não tem `:disabled` para o campo | sustains |
| `.pf-v5-c-form-control > :disabled` (0,2,0) vence `> input` (0,1,1) de `menthoros.css:396-400`, inclusive quando o próprio input leva a classe (`user-profile-commons.ftl:91`) | sustains |
| Troca e recuperação de senha não têm somente leitura próprio (`login-update-password.ftl`, `login-reset-password.ftl`) | sustains |
| O seletor de idioma não tem estado desabilitado (`template.ftl:164-177`) | sustains |
| `createdb` separado, admin padrão e política de 12 caracteres (`docker-compose.yml:17,80-81,90`, `menthoros-realm.json:11`) | sustains |

**Não conferido:**
- O 1,09:1 medido em produção (só conferi a aritmética das cores, que bate).
- O sha256 do CSS.
- O `cache-control` de produção.
- Se o realm local recém-criado cai no fluxo de usuário e depois senha (a task 1.1 detecta se não cair).
- O comportamento real de autofill e de campo desabilitado em Safari e Firefox.
- O deploy automático no Railway.

VEREDITO: READY
