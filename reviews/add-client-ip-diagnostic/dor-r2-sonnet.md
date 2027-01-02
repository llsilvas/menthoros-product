---
seq: 4
change: add-client-ip-diagnostic
gate: dor
kind: review
round: 2
reviewer: sonnet
verdict: READY
spec_hash: 8259a0b1f9ecba0489f4de764da48fc1b0462c9fa599cce971e85777cff94cdc
spec_files: proposal.md=9d4c0f15220f design.md=f90ad5ab79b1
commit: 81fc4405
date: 2027-01-02
---
**READY.** Nenhum Critical ou Major. Não li `reviews/`, não disparei requisições e não vi relatório anterior.

**Minor (ajustar na implementação)**
1. A ordem antes do rate-limit (`design.md:11`) não tem critério nem teste. Incluir no IT uma requisição bloqueada (429) que ainda gera a linha. A ordem precisa ser menor que -101 (`PublicEndpointRateLimitFilter.java:44`).
2. A2 cita variável "em branco", mas a task 1.1 só cita "ausente ou vazia" (`tasks.md:7`).
3. O "caminho" pode levar token de convite ou segredo do webhook Garmin ao log (`PublicEndpointRateLimitFilter.java:50-60`). Registrar com placeholder ou declarar que as sondas não usam essas rotas.
4. `Forwarded` forjado e malformado pode virar 400 no `ForwardedHeaderFilter`, sem linha no log (não verificado no bytecode). Na V1, usar valores sintaticamente válidos.
5. Os IPs sem máscara ficam nos logs; o arquivo retém 30 dias (`logback-spring.xml:50`). Remover a variável não os apaga.

**Decisões conferidas**
- `framework` (`application.yml:9`): sustains. A variável `FORWARD_HEADERS_STRATEGY` no Railway fica para a V1.
- Logger `security` em INFO passa com root `warn` (`logback-spring.xml:66`, `application-cloud.yml:107`): sustains.
- nginx acrescenta ao fim do XFF (`nginx.conf.template:63`): sustains.
- Remoção do filtro prevista (`fix-public-rate-limit-ineffective/tasks.md:11`): sustains.
- Desembrulhar até a requisição original: não conferido por `javap`; o IT com servidor real prova.
- Perfil ativo e variáveis no Railway: não conferidos.

**Lentes**
- L1, L2, L3: não se aplicam (sem escrita nem estado novo).
- L5, L6: não se aplicam (sem endpoint nem prazo).
- L4: aplica.
  - L4.1: não há delete.
  - L4.2: sobra no log, sem anonimização (Minor 5).
  - L4.3: só requisições marcadas com o token; sem gate adicional.
- L7: aplica (biblioteca).
  - L7.1: não se aplica, sem front.
  - L7.2: não se aplica.
  - L7.3: não se aplica.
  - L7.4: `javap` declarado, sem log salvo; não conferido.
- L8: aplica.
  - L8.1: "original" e "efetivo" definidos (`design.md:5-6`).
  - L8.2: IT e `verify`; fixtures alcançáveis.
  - L8.3: asserta a própria linha.
  - L8.4: filtro novo, sem defeito de base; os casos negativos precisam do positivo no mesmo IT.
  - L8.5: ver Minor 1.
  - L8.6: servidor real; porta e isolamento não especificados.
  - L8.7: sem contradição, só a lacuna do Minor 2.
  - L8.8: V1 a V3 têm dono e momento relativo, sem data fixa.
- L9: aplica.
  - L9.1: duas lentes além de L8/L9; não precisa dividir.
  - L9.2: sem dependência.
  - L9.3: sem migration.
  - L9.4: o risco de token vazado também inclui encher o log.

VEREDITO: READY
