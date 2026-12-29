---
seq: 6
change: reduce-backend-runtime-surface
gate: qa
kind: review
round: 1
reviewer: code-reviewer
verdict: não informado
commit: fc84318
date: 2026-12-29
---
**Revisão de `origin/develop...HEAD` (seção 1 do tasks.md): nenhum achado Crítico ou Importante.**

Base: `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-reduce-backend-runtime-surface/`

**Menor**

1. **A documentação reabre com valor diferente de `false`** (`…/src/main/resources/application-cloud.yml:93` e `:95`). As condições do springdoc não têm `havingValue` (conferi no bytecode de `api-docs`; para a UI presumo o mesmo). Nesse caso o Spring liga o recurso para qualquer valor diferente de `false`. Assim, `API_DOCS_ENABLED=` (vazia no Railway), `0`, `no` ou `off` publicam `/api-docs` sem autenticação em produção. O default, com a variável ausente, está correto. Não reproduzi em execução.
   - Correção mínima: comentar no YAML que só a ausência ou `false` fecham.
   - Correção robusta: normalizar na subida (só `true` abre), com um IT para o valor vazio.

2. **`API_DOCS_ENABLED` não está em `.env.example`.** A variável só aparece no YAML. Incluir `API_DOCS_ENABLED=false`, com a mesma ressalva.

3. **O teste dos executores usa lista manual** (`…/src/test/java/br/com/menthoros/backend/config/external/ExecutoresSemThreadRetidaTest.java:21-33`). Um sétimo `ThreadPoolTaskExecutor` sem a flag passaria despercebido. Hoje os seis cobrem todos os que existem em `src/main/java`, então a task 1.3 está atendida.

**Conferido, sem defeito**
- **Tenant nas threads recriadas:** `TenantContext` e os demais `ThreadLocal` não são herdáveis. Expirar e recriar threads de core não propaga tenant de quem submeteu a tarefa.
- **Perfis:** o `railway.toml` usa `docker/Dockerfile.cloud`, que ativa `cloud` por padrão. A configuração vale em produção.
- **Rotas do A1:** os ITs cobrem o fechamento e a reabertura. A ordem `cloud,integration` preserva o datasource do Testcontainers.
- **Escopo:** máximo do Tomcat, scheduler, core, máximo e filas não mudaram, conforme o design.
