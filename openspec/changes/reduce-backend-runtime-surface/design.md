## Contexto

Threads ociosas medidas localmente (58): 13 de GC, 10 de requisição do Tomcat, 8 do event loop do
Reactor, 5 do scheduler; o resto é JVM, Tomcat (acceptor, poller, utilitárias) e bibliotecas.

## Decisões

1. **Desligar a documentação por configuração no `application-cloud.yml`**
   (`springdoc.api-docs.enabled` e `springdoc.swagger-ui.enabled` = `${API_DOCS_ENABLED:false}`,
   `springdoc.show-actuator: false`). Uma variável explícita, para JSON e UI não reabrirem separados.
   As rotas continuam em `public-paths`: sem handler respondem 404. Tirá-las da lista trocaria 404 por
   401 e exigiria lista por perfil. Reabertura sem código.
2. **Tomcat: só `server.tomcat.threads.min-spare: 2`.** Máximo (200) e `accept-count` ficam. O handoff
   sugeria máximo 50: não reduz ociosidade e acrescenta risco de saturação.
3. **Scheduler: fica em 5.** Os pulls do Strava e do intervals.icu e o reenvio rodam síncronos e
   podem ocupar 3 threads juntos; com pool menor o ping do Garmin (1 min) atrasaria, e o perfil
   `cloud` (log em WARN) não mostraria. Baixar o `min-spare` para 2 rende o mesmo sem esse risco.
4. **Executores: `allowCoreThreadTimeOut(true)`** nos 6, com o `keepAlive` padrão (60 s). Core, máximo
   e fila não mudam.
5. **Reactor: `-Dreactor.netty.ioWorkerCount=2`** no `CMD`.
6. **GC: `-XX:ParallelGCThreads=2 -XX:ConcGCThreads=1`** no `CMD`. `ActiveProcessorCount` foi
   descartado: mudaria também o JIT, o `ForkJoinPool` e as bibliotecas de uma vez.
7. **OTel: remover o `COPY`** do `Dockerfile.cloud`. A imagem de build continua a mesma.

## Ordem

Depois do merge de `limit-backend-jvm-heap`: o `CMD` é o mesmo.
