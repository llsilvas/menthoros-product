# Design — tetos da JVM e log de GC

## CMD proposto

```
java
  -XX:+UseContainerSupport
  -Xmx1024m
  -XX:MaxMetaspaceSize=256m
  -XX:MaxDirectMemorySize=64m
  -XX:+ExitOnOutOfMemoryError
  -XX:+UseG1GC
  -XX:+UseStringDeduplication
  -Xlog:gc*:stdout:time,level,tags
  -Djava.security.egd=... -Dserver.port=... -Dspring.profiles.active=...   (inalterados)
```

Flags inline, como hoje (`Dockerfile.cloud:59`); sem variável de opções.

## Decisões

### Sem `-Xms`; `-Xmx` de 1.024 MiB

O handoff recomenda 1.792 MB com `Xms` igual. Isso trabalha contra o A3 e contra o custo:

- com `Xms = Xmx` o G1 não devolve memória ao sistema; as regiões tocadas ficam residentes;
- 1.792 MB de heap mais o não-heap passa de 1,5 GB, então o teto não garante o A3;
- o Railway cobra memória usada, e o ocioso de hoje é ~1 GB.

Unidades: o A3 usa MB como o gráfico do Railway mostra, lido como decimal; as flags da JVM são MiB.
Teto derivado do A3: 1.500 MB (~1.430 MiB) menos ~400 MiB de não-heap (estimativa) dá ~1.030 MiB;
1.024 MiB é o ponto de partida, não prova de folga: os tetos somados já dão 1.344 MiB (1.409 MB), fora
code cache, pilhas e G1. Se o log de GC mostrar ocupação após coleta perto do teto, subir o número e rever o A3 (decide o fundador; mudança no heap repete o V3).

### Tetos de não-heap

São proteção contra crescimento sem limite, não economia: code cache e metaspace só ocupam o que
usam. O code cache fica sem flag: o padrão da JVM já o limita, e um teto menor, se enchesse,
desligaria o JIT sem `OutOfMemoryError` nem reinício, degradando o serviço sem ninguém ver. A memória direta importa porque o default é igual ao heap máximo e há reactor-netty no
classpath (`spring-boot-starter-webflux`).

`-Xss` fica de fora: a pilha é commitada sob demanda, então reduzir quase não muda o residente e
abre risco de `StackOverflowError`.

### `UseStringDeduplication` mantido

Sem medição que justifique remover; com heap menor ela tende a ajudar, e removê-la junto
misturaria dois efeitos na leitura.

### Log de GC

`gc*` em `info` cobre antes/depois da coleta, heap commitado e metaspace, e a configuração efetiva no
boot para o heap. Sem arquivo e rotação: o filesystem é efêmero e o Railway coleta stdout.

**Limite do A4:** o log não detalha code cache, pilhas nem memória direta; o não-heap sai por
subtração. Como heap commitado pode não estar todo residente, a subtração é um piso: um valor baixo não prova que o não-heap é pequeno. Se precisar do
detalhe, Native Memory Tracking é uma change seguinte (a imagem não tem `jcmd`).

## Validação antes do merge

Construir a imagem e subir o container com `JDK_JAVA_OPTIONS=-XX:+PrintFlagsFinal`: o JVM imprime os
valores efetivos mesmo sem banco (`[gc,init]` só mostra o heap). A suíte Maven não exercita o `CMD`,
e o CI não constrói a imagem.
