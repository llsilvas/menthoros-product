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
- teto de metaspace e memória direta (code cache fica no padrão da JVM, ver `design.md`);
- `-XX:+ExitOnOutOfMemoryError`;
- log de GC em stdout.

Valores e justificativa em `design.md`.

## Impact

- Repositório: `menthoros-backend` (um arquivo). Sem API, schema, dependência ou código Java.
- O mesmo Dockerfile serve o ambiente de testes (`develop`) e produção (`main`).
- Rotina do treinador: nada muda. Enabler de custo.
- Rollback: primeiro redeployar no Railway o último deployment sem esta change (anotar o id antes da
  promoção), em até 30 min da detecção; isso desfaz também os deploys feitos depois dele. Depois
  reverter o commit por PR em `develop` e em `main`. Se um deploy posterior trouxe migration, não
  redeployar a imagem antiga: reverter o commit por PR e publicar o revert, que mantém o schema atual.
  Conferir lotes interrompidos.

### Non-goals

- Limite de memória do serviço e variáveis do Railway, inclusive `JAVA_OPTS_PROD` (onda 3).
- springdoc, Tomcat, scheduler, filas e jar do OTel (onda 2).
- `Dockerfile`, `Dockerfile.multi-tenancy`, `Dockerfile.local`, `docker-compose.cloud.yml`.
- Heap dump (conteria dado pessoal, em disco efêmero), troca de imagem base, Keycloak.

## Critérios de aceite

- **A1** — Given o deploy feito, When o serviço sobe e coleta lixo, Then o log do deployment mostra
  linhas de GC com heap usado antes e depois da coleta, e o commitado.
- **A2** — Given o serviço em produção por 7 dias, Then o Railway não mostra crash nem reinício do
  deployment, o log não tem `OutOfMemoryError` nem erro de memória direta e `GET /actuator/health` responde 200 no fim da janela.
- **A3** — Given 30 dias em produção, Then o maior ponto do gráfico de memória do serviço (Railway,
  Metrics) é ≤ 1.500 MB e não há OOMKill, reinício não causado por deploy nem erro de memória no log.
- **A4** — Given o log de um ciclo com lote de geração de planos, Then é possível informar heap
  usado/commitado, metaspace e a parcela não-heap estimada (residente menos heap commitado).
- **A5** — Given a mudança, Then a suíte do backend passa e, após o deploy, geração de plano, análise
  pós-treino e ingestão funcionam.

## Métrica de sucesso

Pico de memória residente em 30 dias ≤ 1,5 GB (hoje 2.602 MB), sem OOMKill. A série do Railway é
amostrada e pode não mostrar picos breves. Não há métrica direta de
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
| Heap pequeno demais: `OutOfMemoryError` em pico de lote. O conjunto vivo nunca foi medido. | A carga em `develop` (V3) é condição para promover a `main`; a trava é manual e fica no card do Kanban. Se V3 falhar, reverter em `develop` antes de qualquer promoção. |
| `ExitOnOutOfMemoryError` + limite de 3 reinícios: OOM repetido deixa o serviço fora do ar. | Gatilhos em produção, cada um suficiente: erro de memória no log (termos na linha de memória direta), OOMKill, crash ou reinício não causado por deploy (com ou sem mensagem) e tentativas de reinício esgotadas → rollback (ver Impact). Quem fez o deploy confere o log e o estado do serviço após cada lote e ao menos uma vez por dia nos 7 dias, e uma vez por semana até o 30º; um problema pode levar esse intervalo para ser notado. |
| Reinício no meio de um lote: o job fica em andamento até um boot posterior a 30 min de sua criação (`services/BatchPlanRecoveryService.java`). Comportamento já existente. | O teto menor torna o gatilho mais provável; V3 só confere que a carga não reinicia o serviço. A recuperação não é ensaiada: o código dela não muda. Se ocorrer, um redeploy 30 min após a criação do job o encerra; planos gerados persistem. Corrigir a recuperação fica fora do escopo. |
| Teto de memória direta atingido por biblioteca pode não derrubar a JVM, só falhar a chamada. | Procurar no log, sem diferenciar maiúsculas, `OutOfMemoryError`, `OutOfDirectMemoryError` e `of direct memory` (Netty) e `direct buffer memory` (JDK), em V3 e nos 7 dias. |
| Metaspace e memória direta nunca foram medidos; esgotar o metaspace com `ExitOnOutOfMemoryError` também leva a reinícios. | Registrar o metaspace em V1 e V3. Sem margem mínima para os dois: não há medição de onde tirá-la, e a memória direta não aparece no log de GC; o sinal de falta é o erro no log. |
| A retenção de log do Railway não foi conferida; log expirado daria falsa aprovação em V7. | Exportar o log nos dias 1, 3, 5 e 7 e depois a cada 7 dias até o 30º, sempre em intervalo menor que a retenção (conferida em 1.4). |

## Open Questions & Assumptions

| Item | Recomendação | Quem responde |
|---|---|---|
| Tetos: heap 1.024 MiB, metaspace 256 MiB, direct 64 MiB. Diverge do handoff (1.792 MB com `Xms` igual; ver `design.md`). | resolvido no DoR: os de `design.md` | — |
| Manter `-XX:+UseStringDeduplication`? O handoff recomenda remover. | resolvido no DoR: manter (ver `design.md`) | — |
| Esta onda não toca o Railway; o destino de `JAVA_OPTS_PROD` fica na onda 3. Confirmado pelo fundador em 2026-12-29. | resolvido | — |
| Hipótese não medida: o patamar ocioso de 780–930 MB é heap commitado retido pelo G1. | o log de GC da própria change responde | engenharia, na validação |
| Premissa: heap + não-heap cabem em 1,5 GB (não-heap estimado em ~400 MB, não medido). Os tetos somados (1.344 MiB, ou 1.409 MB, fora code cache, pilhas e G1) **não** provam a folga. | só V6 (pico em 30 dias) decide | engenharia, na validação |
| Maior carga esperada no piloto: 30 a 40 atletas (fundador, 2026-12-29). A API aceita 20 por lote (`dto/input/BatchGeracaoPlanoInputDto.java:17@d041b35`), então são 2 lotes simultâneos; V3 testa 2 × 20 em duas assessorias (3 gerações de lote em voo de um total de 4, 1 reservada à geração interativa, `application.yml:338-347`; V3 soma uma geração individual). Subir o limite fica fora do escopo. | resolvido | — |
