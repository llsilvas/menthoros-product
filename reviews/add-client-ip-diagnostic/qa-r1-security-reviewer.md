---
seq: 7
change: add-client-ip-diagnostic
gate: qa
kind: review
round: 1
reviewer: security-reviewer
verdict: não informado
commit: 3c61acf
date: 2027-01-02
---
**Auditoria de `origin/develop...HEAD` (3c61acf)**

**Critical:** nenhum. **Important:** nenhum. Pela ótica de segurança, o diff pode ir a produção. A revisão foi só de leitura do código, não rodei os testes.

Caminho: `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-client-ip-diagnostic/src/main/java/br/com/menthoros/backend/security/ClientIpDiagnosticFilter.java`

**Minor**

1. `ClientIpDiagnosticFilter.java:41-43`: não há tamanho mínimo de token, então `APP_DIAG_PROBE_TOKEN=1` ou `test` ativa o filtro. Como ele roda antes do rate limit (`:27`), quem adivinhar registra os próprios cabeçalhos sem teto, até cerca de 45 mil caracteres por requisição. Isso pode estourar o limite de 500 logs/s do Railway ou encher o log.
   - Correção: tratar token com menos de 32 caracteres como desativado, ou garantir na operação um valor aleatório (`openssl rand -hex 32`).
2. `ClientIpDiagnosticFilter.java:21-23`: o "temporário" depende só de alguém lembrar. A linha grava IP completo, que é dado pessoal, também no appender `FILE`, com retenção de 30 dias (`logback-spring.xml`).
   - Correção: definir a variável só durante a sonda, usar apenas requisições de quem está diagnosticando, remover a variável logo depois e manter a retirada do filtro em `fix-public-rate-limit-ineffective`.
3. `ClientIpDiagnosticFilter.java:49-50`: isto afeta a validade do diagnóstico, não a segurança. Se a produção tiver `FORWARD_HEADERS_STRATEGY=native`, o Tomcat altera o `remoteAddr` e o `X-Forwarded-For` antes de qualquer filtro, e `remoteOriginal` deixa de ser o original. O default é `framework` (`application.yml:9`).
   - Correção: conferir a variável no Railway antes de interpretar o resultado.

**Verificado sem achado**
- **Desativado por padrão:** variável vazia ou só com espaços não registra nada. Nenhum segredo está fixo no código de produção.
- **Comparação do token:** usa `MessageDigest.isEqual`, com o token como primeiro argumento.
- **Vazamento no log:** `X-Diag-Probe`, `Authorization`, `Cookie`, query string e corpo não são registrados. O token é substituído por `***` antes do truncamento. O path passa por `uriParaLog`, que mascara os tokens de convite e o segredo do webhook do Garmin.
- **Injeção de log:** caracteres de controle e U+2028/2029 são neutralizados. Um valor ainda pode imitar campos (`remoteEfetivo=...`) na mesma linha, mas só quem tem o token consegue.
- **Efeito na requisição:** o filtro só lê e segue a cadeia. Não altera autenticação, tenant, CORS nem resposta, e não acessa o banco.
- **Log no profile `cloud`:** o pacote `security` está em INFO no `logback-spring.xml`, então a linha deve sair mesmo com `root: warn`. Concluí isso pela configuração, não testei com o profile ativo.

**Nota de operação:** a variável de ambiente é `APP_DIAG_PROBE_TOKEN`.
