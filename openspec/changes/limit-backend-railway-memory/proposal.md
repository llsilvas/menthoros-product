**Tamanho:** S · **Trilha:** Full
**Iniciativa:** nenhuma — achado da auditoria de memória do backend no Railway (infraestrutura)
**Gaps:** nenhum
**Evidências:** HND-limite-memoria-railway-20261228 · `menthoros-brain/20-Engineering/Railway Backend - Memoria (Audit 2026-12-28).md`

# Limite de memória do serviço registrado e sem variável de JVM órfã

Onda 3 de 3 da auditoria de memória. Trilha Full apesar do tamanho: produção é um serviço único e um
limite baixo demais vira OOMKill.

## Dependência

**Depende da onda 1 (`limit-backend-jvm-heap`) em produção e medida:** V4, V5 e V7 daquela change
marcados (deploy, log de GC lido num ciclo com lote, 7 dias sem falha). Até lá **nada muda no
Railway**. Os PRs desta change não mudam configuração, mas o merge no backend pode disparar deploy em
testes: fazê-lo fora das janelas de carga e validação da onda 1.

## Why

O serviço `menthoros-backend` em produção tem limite de 8.000 MB, com média de 984 MB e pico de
2.602 MB em 30 dias (Railway, 2026-12-28). O limite não está registrado em repositório algum, e o
serviço tem `JAVA_OPTS_PROD`, que o `CMD` não lê: quem olha o painel vê flags que não rodam.

O que o limite menor dá: teto de gasto caso a memória fora do heap vaze. O que custa: o que hoje
seria fatura maior passa a ser OOMKill e, após 3 tentativas, serviço fora do ar. Ele **não** reduz a
fatura do uso normal (o Railway cobra o que se usa, e o `-Xmx` da onda 1 já contém o heap).

## What Changes

- Railway, manual, testes e depois produção: limite de memória do backend em 3 GB e remoção de
  `JAVA_OPTS_PROD`.
- `menthoros-infra/docs/railway-servicos.md` (novo): limite por ambiente, data, quem mudou e como
  conferir.
- Backend, `.env.example`: remover `JAVA_OPTS_PROD` e o cabeçalho "JVM SETTINGS (PRODUÇÃO)".

Detalhes em `design.md`.

## Impact

- Repositórios: `menthoros-infra` (um documento) e `menthoros-backend` (`.env.example`), mais
  configuração manual no Railway. Sem código Java, API ou schema.
- Aplicar o limite e remover a variável reiniciam o serviço. Não fazer durante a entrada das
  assessorias fundadoras nem com lote em andamento.
- Rotina do treinador: nada muda. Enabler de custo.
- Rollback: voltar o limite a 8 GB no painel (reinicia o serviço, sem deploy de código) e atualizar o
  documento. **Não** usar redeploy de deployment antigo como rollback do limite. Se a onda 1 for
  revertida, voltar antes o limite a 8 GB: com `MaxRAMPercentage=75.0` o heap passaria de 2 GB sob 3 GB.

### Non-goals

- Migrar para Infrastructure as Code do Railway: change própria.
- Flags da JVM e log de GC (onda 1); springdoc, Tomcat, scheduler, filas e OTel (onda 2).
- Keycloak, Postgres, front; `KC_ADMIN_PASSWORD` (usada em `application.yml:519@bf1c8e4`).
- `Dockerfile`, `Dockerfile.multi-tenancy`, `docker-compose.cloud.yml` (usam `JAVA_OPTS`, outra variável).
- Limite de CPU.

## Critérios de aceite

- **A1** — Given o limite aplicado em produção, Then `/sys/fs/cgroup/memory.max` dentro do container
  do deployment ativo é maior que o pico medido (2.602 MB) e não passa de 3.072 MiB (3221225472).
- **A2** — Given 7 dias em produção, Then não há reinício por memória nem OOMKill e
  `GET /actuator/health` responde 200.
- **A3** — Given o serviço em produção, Then `JAVA_OPTS_PROD` não existe no env, o `.env.example` não
  a declara e as flags da JVM são as do `CMD` de `docker/Dockerfile.cloud`.
- **A4** — Given 7 dias em produção, Then a memória média do serviço é ≤ 800 MB (hoje 960 MB) e o
  custo de memória do ciclo seguinte é menor que o do ciclo de 2026-12-28.
- **A5** — Given a mudança aplicada, Then a suíte do backend passa e geração de plano, análise pós-treino e
  ingestão funcionam.

## Métrica de sucesso

Limite ≤ 3 GB, 30 dias sem OOMKill e média de 7 dias ≤ 800 MB. Não há métrica direta de rotina do
treinador; a condição é que ela não piore (A5).

O A4 é do handoff, mas mede o efeito das ondas 1 e 2 somadas, não o do limite. V5 e V6 se encerram
com o valor **registrado**; se a meta não for atingida, o fundador decide (aceitar ou abrir change).
Não há rollback desta change por A4.

## Premissas conferidas (backend `ccbfe82` = `develop`, `c2afd6d` = `main`, 2027-01-01)

| Premissa | Evidência |
|---|---|
| `develop` já tem `-Xmx1024m` (PR #310, mergeado em 2026-12-31) | `docker/Dockerfile.cloud@bf1c8e4` |
| `main` ainda usa `MaxRAMPercentage=75.0` | `docker/Dockerfile.cloud@c2afd6d` |
| Nenhum `CMD` de produção lê `JAVA_OPTS_PROD`; a única menção no repo é o modelo | `git grep JAVA_OPTS@bf1c8e4`: `.env.example:83` |
| `develop` não tem `railway.toml` (PR #311); `main` ainda tem o arquivo, sem limite | `git ls-tree` em `ccbfe82` e `c2afd6d` |
| Deploys efetivos: `docker/Dockerfile.cloud`, `ON_FAILURE`, 3 tentativas, sem `limitOverride`, testes e produção | `railway status --json`, leitura em 2027-01-01 |
| Railway deixou de ler `railway.toml` em 2027-01-01 | docs.railway.com/infrastructure-as-code, lido em 2026-12-31 |
| A referência de Infrastructure as Code não documenta campo de limite de memória | docs.railway.com/infrastructure-as-code/reference, 2026-12-31 |
| Retenção de log: 7 dias no Hobby, 30 no Pro (plano do projeto não conferido) | docs.railway.com/observability/logs |
| `/actuator/health` é público | `application.yml:370@bf1c8e4`; `CoreSecurityProperties.java:26` |

Os números do Railway são de 2026-12-28 (handoff) e não foram medidos de novo.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Limite baixo demais: OOMKill. O pico de 2.602 MB foi medido com heap de até 6 GB. | Se a onda 1 medir pico > 2.500 MB, parar e voltar ao fundador. Gatilho de rollback: OOMKill, reinício não causado por deploy ou erro de memória no log. |
| Ninguém perceber a queda. | Quem aplicou confere estado e log após cada lote, diariamente nos 7 dias e semanalmente até o 30º, exportando o log dentro da retenção. |
| A variável é usada por outro serviço ou ambiente fora do repositório. | Conferir os nomes das variáveis antes de remover (task 1.1). |
| Reinício no meio de um lote deixa o job em andamento (`BatchPlanRecoveryService`, já existente). | Aplicar sem lote em andamento. |

## Open Questions & Assumptions

| Item | Recomendação | Quem responde |
|---|---|---|
| Vale trocar fatura maior por risco de queda durante o piloto? Alternativa: só remover `JAVA_OPTS_PROD` e decidir o limite após os 30 dias da onda 1. | aplicar 3 GB depois da onda 1 medida e fora da entrada das fundadoras | fundador |
| 3 GB ou 3,5 GB? | 3 GB, sujeito ao pico medido na onda 1 | engenharia (DoR) |
| Onde registrar o limite? | `menthoros-infra/docs`, como o handoff recomendava: o `railway.toml` sai de uso | resolvido |
| `JAVA_OPTS_PROD` é usada por outro serviço ou ambiente? | conferir na task 1.1 | engenharia |
| Hipótese do handoff: baixar o limite corta a fatura. Não se sustenta com o `-Xmx` da onda 1. | tratar o A4 como medição das ondas | fundador |
