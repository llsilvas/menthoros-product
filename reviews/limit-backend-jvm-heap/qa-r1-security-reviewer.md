---
seq: 2
change: limit-backend-jvm-heap
gate: qa
kind: review
round: 1
reviewer: security-reviewer
verdict: não informado
commit: 134b1fe
date: 2026-12-29
---
**Veredito: APROVADO do ponto de vista de segurança.** Nenhum achado Critical, High ou Medium no diff `origin/develop...134b1fe`, que só altera `docker/Dockerfile.cloud`.

**Low: OOM agora derruba a instância inteira** (`docker/Dockerfile.cloud:70`, combinado com `railway.toml:14-15`)
- **Cenário:** uma operação de um único tenant que estoure o heap ou o metaspace encerra o processo e interrompe os requests de todos. Antes, em geral falhava só a thread, embora o processo pudesse ficar degradado.
- **Persistência:** com `restartPolicyType = "ON_FAILURE"` e `restartPolicyMaxRetries = 3`, OOMs repetidos podem esgotar os retries e deixar o serviço fora do ar. Não verifiquei como o Railway zera esse contador.
- **Trabalho em andamento:** o encerramento é abrupto, sem shutdown hooks. Transações não commitadas sofrem rollback no banco, mas processamento assíncrono em memória e sequências com chamadas externas podem ficar pela metade.
- **Teto do heap:** o `-Xmx1024m` (linha 67) aumenta a chance de OOM se o container tiver mais de cerca de 1,37 GB, porque antes o heap era 75% da RAM. Não conferi o tamanho do container.
- **Correção:** manter a flag, que é preferível a um processo zumbi. Adicionar alerta de restart ou crash no Railway e acompanhar o pico de heap nos logs de GC após o deploy.

**Sem achado**
- **Log de GC em stdout** (linha 73): `gc*` em nível info registra tamanhos de heap, tempos e configuração da JVM, sem conteúdo de objetos, PII, tokens ou variáveis de ambiente. O único efeito é mais volume de log.
- **Heap dump:** o diff não habilita `HeapDumpOnOutOfMemoryError`, então nenhum dump com PII ou segredos é gravado.
- **Limites de metaspace e memória direta** (linhas 68-69): não abrem superfície nova. O upload já é limitado a 10 MB (`src/main/resources/application.yml:53-54`).
- **Segredos, injeção, authz, tenant, CORS e JWT:** o diff não toca em nada disso e não adiciona interpolação de variável no `sh -c`.

**Observação operacional, não bloqueia**
- Pelo meu conhecimento da JVM (não testado aqui), `ExitOnOutOfMemoryError` não dispara para o `OutOfMemoryError: Direct buffer memory` lançado por código Java. Estourar os 64 MB da linha 69 pode, portanto, gerar erros em requests sem reiniciar o processo. Vale monitorar essa mensagem nos logs.

Arquivo revisado: `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/docker/Dockerfile.cloud`. Revisão estática, sem build nem execução.
