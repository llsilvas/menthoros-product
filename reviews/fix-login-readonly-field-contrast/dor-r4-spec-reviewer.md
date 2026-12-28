---
seq: 7
change: fix-login-readonly-field-contrast
gate: dor
kind: review
round: 4
reviewer: spec-reviewer
verdict: READY
spec_hash: a1cd0b180dbdf0c0e6ab6c8e7d8dafcffddf928bf59678a69bd9a725bddedfbc
spec_files: proposal.md=17d22f7899a9
commit: 662813cd
date: 2026-12-28
---
**Gate DoR: `fix-login-readonly-field-contrast` (Fast, S). Veredito: READY**

Não há gap Critical nem Major. Não li `menthoros-product/reviews/`.

Base: `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/fix-login-readonly-field-contrast/`. A análise foi estática: não subi o Keycloak nem medi contraste.

## Gaps Minor (tratar antes ou durante a implementação)

1. **Volume novo (`tasks.md:11-20`).** A task não diz como obter o volume novo sem tocar no ambiente local já existente. O `docker-compose.yml` usa `container_name` fixo e um volume `pg_data` que um `down -v` apagaria. Indicar um isolamento, por exemplo um nome de projeto próprio com os contêineres atuais parados.
   - O serviço `app` declara `env_file: .env` (`docker-compose.yml:117-118`), que pode faltar num worktree. Não conferi se isso faz o compose falhar.
2. **Linha de base do foco (`tasks.md:22-23`).** A A4 exige foco e erro "como hoje", mas a 1.1 só captura o erro, e a 3.3 pede captura antes e depois. Capturar o foco também antes de mudar o CSS.
3. **Somente leitura na redefinição (`tasks.md:36`).** A A2 cobre quatro telas, e a 3.1 só mede o somente leitura na tela de senha. O macro `@username` sai do layout comum (`template.ftl:201-229`), então pode aparecer também em `UPDATE_PASSWORD`; não conferi. Se aparecer, medir.
4. **"Legível" na A3 (`proposal.md:67-68`, `tasks.md:46-48`).** Dizer que vale o mesmo ≥ 4,5:1, ou que o julgamento manual é visual.
5. **Safari (`proposal.md:46`).** "O Safari ignora `color` em campo desabilitado" não tem evidência anexada. A declaração extra é inofensiva e a 3.4 confere o resultado.

## Lentes

- **L1 Transação:** não se aplica, não há escrita em banco.
- **L2 Concorrência:** não se aplica.
- **L3 Leitores de estado:** não se aplica, não há dado ou estado novo.
- **L4 Exclusão e saúde:** não se aplica.
- **L5 Contrato de API:** não se aplica, não há endpoint.
- **L6 Tempo e ordem:** não se aplica. O TTL de cache está tratado na L7.
- **L7 Front-end e terceiros:** aplica-se.
  - **L7.1** A primeira visita recebe o CSS novo. Quem já visitou pode ver o antigo por até 4 h (`proposal.md:84-86`), e a V.1 cobre isso. A tela de login é pública, e o erro de senha está em A4. Offline não se aplica. Outra aba: não conferido, sem efeito esperado numa mudança só de CSS.
  - **L7.2** A página é renderizada no servidor e o campo continua no erro. Não há controle novo.
  - **L7.3** Não há módulo lazy no conserto. A classe escura é posta por script (`template.ftl:68-88`), e o override vale com ou sem ela.
  - **L7.4** Li o comportamento do PatternFly no `pf.css` extraído, e ele confere. A cascata renderizada não foi medida, e a 2.1 a prova. A hipótese do autofill está declarada como não medida (`proposal.md:90-92`).
- **L8 Critérios e testes:** aplica-se.
  - **L8.1** Texto e fundo têm definição (`proposal.md:58-61`). "Legível" não tem (Minor 4).
  - **L8.2** Nível, fixture e procedimento estão em `tasks.md:11-48`, com Playwright descartável e passos manuais. Não há comando literal para o script. Que o seed leve ao fluxo em duas etapas com o campo somente leitura não foi conferido em execução; a 1.1 revela se não levar.
  - **L8.3** Mede o contraste efetivo. O autofill simulado está declarado como insuficiente, e a prova real fica na 3.4 e na V.2.
  - **L8.4** A 1.1 reproduz o 1,09:1 pelo próprio defeito. A linha de base de A5 também é capturada.
  - **L8.5** Os dois modos de cor e a repetição após mudar o CSS estão cobertos (`tasks.md:47`). A troca de tema com a página aberta não foi conferida.
  - **L8.6** Servidor local na porta `KC_PORT`, fixture pelo seed. Não há specs paralelas. Isolamento do ambiente: Minor 1.
  - **L8.7** Proposal e tasks concordam, salvo os detalhes dos Minor 2 e 3. Não há spec delta.
  - **L8.8** V.1 e V.2 têm dono (fundador), prazo de 2 dias após o merge e ambiente de produção (`tasks.md:52-58`).
- **L9 Tamanho e fronteira:** aplica-se.
  - **L9.1** Só a L7 além de L8 e L9. A trilha Fast é adequada.
  - **L9.2** A spec não declara dependência.
  - **L9.3** Não há migration.
  - **L9.4** A limitação de cache de 4 h está descrita. O header e o Cloudflare não foram conferidos por mim.

## Decisões conferidas no código

| Decisão ou premissa | Resultado |
|---|---|
| Fundo somente leitura vale `disabled-color--300` no claro e `--200` no escuro (`pf.css`) | sustains |
| Definir a variável em `.pf-v5-c-form-control` vence o modo escuro: o PF usa `:where(.pf-v5-theme-dark)` e o tema carrega depois (`template.ftl:47-60`, `theme.properties:11`) | sustains (estático) |
| O tema não remapeia `disabled-color` e fixa a cor do texto (`menthoros.css:91-116`, `:396-400`) | sustains |
| `darkMode=true` herdado, com classe no `<html>` | sustains |
| O somente leitura é o macro `username` com `pf-m-readonly` (`template.ftl:4-24`) | sustains |
| Campos de perfil usam `disabled` sem classe de estado (`user-profile-commons.ftl:93,128,140`). O próprio `<input>` também leva a classe `pf-v5-c-form-control` (`:91`), e a regra `> :disabled` (especificidade 0,2,0) ainda vence | sustains |
| O PatternFly não tem regra `:disabled` para o campo (só a do placeholder de `select`) | sustains |
| "Botões e outros componentes não mudam". A variável também alcança o outro campo somente leitura, o clipboard (`field.ftl:112`, usado em `code.ftl:14`), que passa a escurecer como o esperado | sustains |
| O compose cria só o banco `menthoros` e o Keycloak usa `keycloak` (`docker-compose.yml:17,90`) | sustains |

**Não conferido:**
- sha256 e o print de produção;
- header de cache;
- contrastes renderizados;
- autofill e Safari reais;
- fluxo em duas etapas no ambiente local recriado;
- redeploy do Railway.

VEREDITO: READY
