# Design — limit-backend-railway-memory

## Onde o limite mora

No painel do Railway (limite de réplica do serviço, por ambiente), registrado em
`menthoros-infra/docs/railway-servicos.md`.

`railway.toml` com `deploy.limitOverride` foi descartado: o schema aceita, mas o Railway deixa de ler
esses arquivos em 2027-01-01. A referência de Infrastructure as Code não documenta limite de memória;
quando a migração acontecer, a change dela decide se o limite entra no código.

O documento não aplica nada e pode divergir do painel: quem muda o limite atualiza o documento, e a
conferência pelo cgroup (A1) é a fonte.

## Valor

3 GB: o dobro do pico esperado após a onda 1 (≤ 1,5 GB, não medido) e acima do pico histórico de
2.602 MB. Pico medido > 2.500 MB na onda 1: parar e voltar ao fundador, sem escolher outro valor aqui.

## `JAVA_OPTS_PROD`: remover em vez de ler

Fazer o `CMD` ler a variável contraria a decisão registrada no próprio Dockerfile (flags inline, sem
expansão no `sh`) e tiraria as flags do versionamento. A fonte única é o `CMD`.
