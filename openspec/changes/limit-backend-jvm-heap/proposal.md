**Tamanho:** S · **Trilha:** Full
**Iniciativa:** nenhuma — achado da auditoria de memória do backend no Railway (infraestrutura)
**Gaps:** nenhum
**Evidências:** HND-heap-fixo-gc-log-20261228 · `menthoros-brain/20-Engineering/Railway Backend - Memoria (Audit 2026-12-28).md`

# Heap com teto explícito e log de GC no backend de produção

Onda 1 de 3 da auditoria de memória. Trilha Full apesar do tamanho: há incerteza de design (os
tetos) num serviço de produção único.

## Why

A JVM de produção sobe só com `-XX:MaxRAMPercentage=75.0` (`docker/Dockerfile.cloud:62-71@d041b35`).
Com o limite de 8.000 MB do serviço, o heap pode chegar a 6 GB. Em 30 dias: média 984 MB, pico
2.602 MB, CPU ociosa; memória é 97,6% da fatura (Railway, 2026-12-28). Não há log de GC, e hoje não
dá para separar heap de não-heap dentro do container.

## What Changes

No `CMD` de `docker/Dockerfile.cloud`, e só ali:

- teto explícito de heap (`-Xmx`) no lugar de `-XX:MaxRAMPercentage`;
- teto de metaspace, code cache e memória direta;
- `-XX:+ExitOnOutOfMemoryError`;
- log de GC em stdout.

Valores e justificativa em `design.md`.

## Impact

- Repositório: `menthoros-backend` (um arquivo). Sem API, schema, dependência ou código Java.
- O mesmo Dockerfile serve o ambiente de testes (`develop`) e produção (`main`).
- Rotina do treinador: nada muda. Enabler de custo.
- Rollback: reverter o commit e redeployar.

### Non-goals

- Limite de memória do serviço e variáveis do Railway, inclusive `JAVA_OPTS_PROD` (onda 3).
- springdoc, Tomcat, scheduler, filas e jar do OTel (onda 2).
- `Dockerfile`, `Dockerfile.multi-tenancy`, `Dockerfile.local`, `docker-compose.cloud.yml`.
- Heap dump (conteria dado pessoal, em disco efêmero), troca de imagem base, Keycloak.

## Critérios de aceite

- **A1** — Given o deploy feito, When o serviço sobe e coleta lixo, Then o log do deployment mostra
  linhas de GC com heap usado e commitado, antes e depois da coleta.
- **A2** — Given o serviço em produção por 7 dias, Then o heap commitado nunca passa do teto
  configurado, `GET /actuator/health` responde 200 e não há reinício por memória.
- **A3** — Given 30 dias em produção, Then o pico de memória residente é ≤ 1,5 GB e não há OOMKill.
- **A4** — Given o log de um ciclo com lote de geração de planos, Then é possível informar heap
  usado/commitado, metaspace e a parcela não-heap estimada (residente menos heap commitado).
- **A5** — Given a mudança, Then a suíte do backend passa e, após o deploy, geração de plano, análise
  pós-treino e ingestão funcionam.

## Métrica de sucesso

Pico de memória residente em 30 dias ≤ 1,5 GB (hoje 2.602 MB), sem OOMKill. Não há métrica direta de
rotina do treinador; a condição é que ela não piore (A5).

A change é proteção contra pico e medição; **não promete economia**. O Railway cobra memória usada
no tempo e o patamar ocioso pode não mudar: registrar média de 30 dias e custo de memória do
backend antes (984 MB, US$ 10,96/mês) e depois, sem meta.

## Premissas conferidas (backend `d041b35`, 2026-12-29)

| Premissa | Evidência |
|---|---|
| Só 4 flags `-XX`, sem teto nem log de GC | `docker/Dockerfile.cloud:62-71` |
| É o Dockerfile do Railway | `railway.toml:4-6` |
| `healthcheckPath` comentado; reinício `ON_FAILURE`, até 3 tentativas | `railway.toml:11,13-14` |
| `/actuator/health` é público | `src/main/resources/application.yml:370`; `config/core/CoreSecurityProperties.java:26` |
| O `CMD` não lê `JAVA_OPTS_PROD` | `docker/Dockerfile.cloud:59-71`; modelo em `.env.example:83` |
| O CI não constrói a imagem | `.github/workflows/ci.yml` (sem passo de Docker) |

Os números de Railway e do container são de 2026-12-28 e não foram medidos de novo.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Heap pequeno demais: `OutOfMemoryError` em pico de lote. O conjunto vivo nunca foi medido. | Um lote em `develop` é condição para promover a `main` (V3). |
| `ExitOnOutOfMemoryError` + limite de 3 reinícios: OOM repetido deixa o serviço fora do ar. | Gatilho: qualquer `OutOfMemoryError` em produção → reverter o commit e redeployar, por quem fez o deploy. |
| Reinício no meio de um lote: o job fica em andamento até um boot posterior a 30 min de sua criação (`services/BatchPlanRecoveryService.java`). Comportamento já existente. | O teto menor torna o gatilho mais provável: V3 cobre. Se ocorrer, um redeploy 30 min após a criação do job o encerra; planos gerados persistem. Corrigir a recuperação fica fora do escopo. |
| Teto de memória direta atingido por biblioteca pode não derrubar a JVM, só falhar a chamada. | Procurar `OutOfMemoryError` no log nos 7 dias. |

## Open Questions & Assumptions

| Item | Recomendação | Quem responde |
|---|---|---|
| Tetos: heap 1.024 MB, metaspace 256 MB, code cache 128 MB, direct 64 MB. Diverge do handoff (1.792 MB com `Xms` igual; ver `design.md`). | adotar os de `design.md` | engenharia (DoR) |
| Manter `-XX:+UseStringDeduplication`? O handoff recomenda remover. | manter (ver `design.md`) | engenharia (DoR) |
| Esta onda não toca o Railway; o destino de `JAVA_OPTS_PROD` fica na onda 3. Confirmado pelo fundador em 2026-12-29. | resolvido | — |
| Hipótese não medida: o patamar ocioso de 780–930 MB é heap commitado retido pelo G1. | o log de GC da própria change responde | engenharia, na validação |
| Premissa: heap + não-heap cabem em 1,5 GB (não-heap estimado em ~400 MB, não medido). Os tetos somados (1.472 MB, fora pilhas e G1) **não** provam a folga. | só V6 (pico em 30 dias) decide | engenharia, na validação |
| Maior carga esperada no piloto: 30 a 40 atletas (fundador, 2026-12-29). A API aceita 20 por lote (`dto/input/BatchGeracaoPlanoInputDto.java:17@d041b35`), então são 2 lotes simultâneos; V3 testa 2 × 20. Subir o limite fica fora do escopo. | resolvido | — |
