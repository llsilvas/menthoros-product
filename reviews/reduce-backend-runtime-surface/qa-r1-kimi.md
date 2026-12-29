---
seq: 9
change: reduce-backend-runtime-surface
gate: qa
kind: review
round: 1
reviewer: kimi
verdict: NOT READY
commit: a04ce59
date: 2026-12-29
---
**Decisão: NO-GO**

- **[MAJOR] `application.yml:36-43`, `StravaWebClientConfig.java:24-30`, `IntervalsIcuWebClientConfig.java:22-28`, `GarminWebClientConfig.java:28-34`** — A política de expiração cobre apenas os executores assíncronos selecionados. Permanecem fora dela o scheduler com cinco threads e os recursos globais do Reactor Netty, usados pelos três `HttpClient.create()` sem configuração explícita de event loops/conexões. Após carga, memória e threads podem continuar retidos, frustrando a redução de consumo. É necessário inventariar esses produtores e medir RSS/thread dump após carga e ociosidade.

- **[MAJOR] `pom.xml:367-397`, `code-1/CLAUDE.md:760-776`** — Os testes que validam o fechamento/reabertura real dos endpoints são `*IT` e só executam em `verify`. Não há evidência de execução dessa suíte; validar apenas `test` deixaria justamente a interação entre Springdoc, perfil `cloud` e segurança sem verificação. Exigir `./mvnw clean verify` bem-sucedido.

- **[MINOR] `LLMConfig.java:24-35`, `ExecutoresSemThreadRetidaTest.java:17-36`** — Não encontrei nenhum consumidor de `llmTaskExecutor` em `src/main/java`; as referências se limitam à declaração do bean. O timeout nesse executor não altera nenhuma tarefa de produção, enquanto o teste o instancia diretamente e transmite cobertura indevida.

- **[MINOR] `application-cloud.yml:6-8` e executores alterados** — Após a expiração das threads, uma rajada subsequente precisa recriá-las simultaneamente, incluindo o Tomcat com apenas duas threads iniciais. Sem ensaio de rajada após ociosidade, o trade-off pode aparecer como latência intermitente em webhooks e tarefas assíncronas.

**OpenSpec:** nenhuma change correspondente, `change-id` ou `tasks.md` atualizado foi localizada; a conformidade obrigatória não está demonstrada.

**Testes:** não executei a suíte nesta revisão e o patch não contém resultados de execução.

VEREDITO: NOT READY
