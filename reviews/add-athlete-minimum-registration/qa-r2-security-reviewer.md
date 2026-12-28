---
seq: 27
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 2
reviewer: security-reviewer
verdict: não informado
commit: 38a888d7f888a8eecc4673e213dde078367bea42
date: 2026-12-28
---
**QA rodada 2, commit 38a888d: nenhum achado Crítico ou Importante.** Análise estática, sem build nem testes. Caminhos relativos a `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-athlete-minimum-registration`, com `S = src/main/java/br/com/menthoros/backend`.

**Verificado**
- **Escritas:** os dois POST exigem `hasRole('ATLETA')` e `@RequireTenant` (`S/controller/OnboardingController.java:44-46,93-95`). O service exige posse sem bypass (`S/services/onboarding/impl/OnboardingServiceImpl.java:213,279`). `@EnableMethodSecurity` está ativo (`S/config/core/CoreSecurityConfig.java:25`) e não há `RoleHierarchy`. Quem acumula ATLETA e TECNICO/ADMIN só escreve no próprio atleta.
- **Leituras:** o coach continua lendo rascunho e calibração (`OnboardingController.java:68,115` e `isCoach()`). O atleta comum só lê o próprio.
- **Tenant:** o atleta e o rascunho são buscados com `tenantId` (`OnboardingServiceImpl.java:215-219,258,280-290`), o `lockRow` filtra por `tenant_id` (`S/repository/AtletaRepository.java:126`), e o resolver do atleta autenticado também (`S/security/AuthenticatedAtletaResolver.java:36-40`).
- **Outros caminhos de escrita do coach:** não encontrei nenhum. `salvarRascunho` e `concluirOnboarding` só são chamados pelo controller, e o rascunho só é gravado por esses dois métodos. A geração de plano chama `montarContexto` e `avaliarCalibracaoSeAplicavel`, que gravam baseline e calibração, não o rascunho nem a conclusão. A edição do `Atleta` pelo CRUD do coach é outro fluxo e não foi auditada.

**Menor**
1. **Falta teste do 403 do coach nas escritas** (`src/test/java/br/com/menthoros/backend/controller/OnboardingControllerTest.java:65-71`, `:155-166`). O slice usa `addFilters = false` e o 403 testado vem de exceção mockada no service. Não vi teste que prove que um token só TECNICO ou ADMIN é barrado pelo `@PreAuthorize`, então trocar a anotação para `hasAnyRole` não seria pego ali. Não procurei esse teste fora dos arquivos do onboarding. Correção: teste com method security habilitado, TECNICO e ADMIN nos dois POST, esperando 403.
2. **`validarPosseOuCoach(atletaId, false)` nas escritas** (`OnboardingServiceImpl.java:213,279`). Está correto, mas o literal deixa o bypass a um `true` de distância. Correção: extrair `validarPosse(atletaId)` e usá-lo nas escritas, com `validarPosseOuCoach` delegando a ele nas leituras.
3. **Pré-existente, fora do commit:** `OnboardingServiceImpl.java:472` usa `findByAtletaIdOrderByDataTreinoDesc(atletaId)` sem filtro de tenant. Não é explorável pelos caminhos vistos (`concluirOnboarding`, `montarContexto`, `avaliarCalibracaoSeAplicavel`), porque todos validam antes o atleta com `findByIdAndTenantId`. Correção: usar uma variante da consulta com `tenantId`.
