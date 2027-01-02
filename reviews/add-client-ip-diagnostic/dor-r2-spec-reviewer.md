---
seq: 3
change: add-client-ip-diagnostic
gate: dor
kind: review
round: 2
reviewer: spec-reviewer
verdict: READY
spec_hash: 8259a0b1f9ecba0489f4de764da48fc1b0462c9fa599cce971e85777cff94cdc
spec_files: proposal.md=9d4c0f15220f design.md=f90ad5ab79b1
commit: 81fc4405
date: 2027-01-02
---
**Veredito: READY.** Não há Critical nem Major. Não li `menthoros-product/reviews` e não disparei requisições.

**Minor (corrigir na implementação)**
1. O "caminho" pode conter segredo (webhook Garmin, token de convite). Usar `StructuredLoggingFilter.uriParaLog` (`StructuredLoggingFilter.java:125`).
2. `PublicRequestSizeLimitFilter` tem ordem `DEFAULT-2` (`CoachSignupWebConfig.java:27`), antes do rate limit (`PublicEndpointRateLimitFilter.java:44`). Ordenar o filtro antes de ambos, ou os 413 ficam sem registro.
3. A task 1.1 não testa valor "em branco", quebra de linha, método e caminho, nem requisição bloqueada com 429. A quebra de linha pede teste unitário, pois o servidor real tende a recusar CR/LF.
4. O limite de 500 caracteres vale por valor, mas o número de ocorrências é livre.
5. V1 e V2 gravam IPs sem máscara no `proposal.md`, que fica no histórico do git. Convém redigi-los.

**Lentes**
- L1, L2, L3, L5, L6: não se aplicam (sem banco, estado, endpoint ou janela).
- L4: aplica (IP é dado pessoal).
  - L4.1: não há delete.
  - L4.2: só o log guarda o dado, além do `proposal.md` (item 5); sem anonimização.
  - L4.3: nenhum gate legal declarado; o registro se limita a requisições marcadas.
- L7: aplica (comportamento do Spring).
  - L7.1 a L7.3: não se aplicam (sem front).
  - L7.4: a spec cita `javap`; não conferi o jar.
- L8
  - L8.1: "original" e "efetivo" definidos (`design.md:3-6`).
  - L8.2: IT em servidor real, `./mvnw clean verify`.
  - L8.3: a linha de log é o próprio efeito.
  - L8.4: não se aplica (funcionalidade nova).
  - L8.5: filtro sem estado; duas linhas de XFF cobertas.
  - L8.6: há precedente com `RANDOM_PORT` (`LogSecretHygieneServerIT.java:35`).
  - L8.7: consistente, salvo o item 3.
  - L8.8: V1 a V3 têm dono e prazo relativo.
- L9
  - L9.1: só L4 e L7, além de L8 e L9.
  - L9.2: sem dependência declarada.
  - L9.3: sem migration.
  - L9.4: risco de vazamento do token descrito.

**Decisões conferidas**
- `forward-headers-strategy=framework` (`application.yml:9`): sustenta.
- Logger `security` em INFO passa no `cloud` (`logback-spring.xml:66`, `application-cloud.yml:105-107`): sustenta.
- Rate limit usa o `remoteAddr` efetivo (`PublicEndpointRateLimitFilter.java:159`): sustenta.
- Proxy `/api/` do front (`nginx.conf.template:56-64`): sustenta.

**Não conferidas:** herança dos wrappers no `spring-web` 6.2.18, ordem do `ForwardedHeaderFilter` e variáveis no Railway. O IT e o V1 cobrem isso.

VEREDITO: READY
