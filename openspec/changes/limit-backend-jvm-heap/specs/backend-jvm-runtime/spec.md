## ADDED Requirements

### Requirement: Heap com teto explícito na imagem de produção

A imagem de produção do backend SHALL iniciar a JVM com teto explícito de heap, independente do
limite de memória do container, e SHALL encerrar o processo em `OutOfMemoryError` da JVM.

#### Scenario: limite do container maior que o teto
- **WHEN** o container sobe com limite de memória de 8 GB
- **THEN** o heap máximo efetivo é o teto configurado, não uma fração do limite

#### Scenario: tetos de não-heap
- **WHEN** a JVM inicia
- **THEN** metaspace, code cache e memória direta têm os tetos configurados

#### Scenario: falta de memória
- **WHEN** a JVM lança `OutOfMemoryError`
- **THEN** o processo encerra, por `-XX:+ExitOnOutOfMemoryError`

### Requirement: Log de GC em stdout

A imagem de produção do backend SHALL emitir log de GC em stdout com heap usado antes e
depois de cada coleta, o commitado, e o uso de metaspace.

#### Scenario: coleta de lixo
- **WHEN** ocorre uma coleta
- **THEN** o log do serviço mostra o heap antes, depois e o commitado
