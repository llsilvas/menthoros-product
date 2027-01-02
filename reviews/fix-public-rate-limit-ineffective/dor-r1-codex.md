---
seq: 1
change: fix-public-rate-limit-ineffective
gate: dor
kind: review
round: 1
reviewer: codex
verdict: NOT READY
spec_hash: 79b7b5e93ac26cc46d2a085ca4d8d4d0bb073ab551a909ffaf0fa50b14676457
spec_files: proposal.md=2431f1db5c3f design.md=6723bd46d33a specs/public-endpoint-rate-limit/spec.md=7a075ab3cd40
commit: 147184a9
date: 2027-01-02
---
Revisão estática, sem requisições nem acesso a `menthoros-product/reviews`. Conferidos código e fontes locais de Spring Boot 3.5.14, Spring 6.2.18 e Caffeine 3.2.3.

- **Major — Confiança ainda indefinida.** [D2](</Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/fix-public-rate-limit-ineffective/design.md:10>) apresenta alternativas, mas não escolhe a origem confiável nem comprova os saltos. Observar cabeçalhos em testes não garante sobrescrita em todos os acessos de produção. Concluir Q1/Q3 e documentar a fronteira de confiança antes da implementação.

- **Major — Ordenação inexequível apenas com `@Order`.** D1 exige executar antes do `ForwardedHeaderFilter`, mas `ServletWebServerFactoryAutoConfiguration:108` registra esse filtro em `HIGHEST_PRECEDENCE`. Definir substituição/reordenação explícita e testar preservação de OAuth e URLs.

- **Major — Cabeçalho de prefixo omitido.** `ForwardedHeaderFilter:418–432` altera URI e contexto usando `X-Forwarded-Prefix`; o filtro compara URI absoluta. Se esse cabeçalho chegar controlável, corrigir somente IP e percent-encoding pode preservar o desvio. Incluir casamento relativo à aplicação e regressão.

- **Major — HEAD continua descoberto.** `RequestMethodsRequestCondition:165` aceita HEAD em handlers GET; `PublicEndpointRateLimitFilter:119–123` conta somente GET. Consultas de convite e callback podem executar sem contagem. Definir bloqueio ou compartilhamento da política.

- **Major — Falhas de resolução sem contrato.** D2 não define comportamento para cabeçalho ausente, inválido, duplicado ou cadeia menor que os saltos esperados. Exigir resultado determinístico que não permita evasão nem concentre clientes na mesma chave.

- **Major — Garmin sem decisão operacional.** [Task 1.3](</Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/fix-public-rate-limit-ineffective/tasks.md:7>) manda medir, mas não define ação se o volume exceder 300. V4 tampouco distingue bloqueio legítimo de perda de eventos. Fixar condição de deploy e tratamento de reenvios.

- **Major — Produção pode bloquear todos e passar.** V3 verifica A1/A2; A3 roda apenas em testes. Uma chave compartilhada satisfaz ambos. Exigir isolamento entre clientes também em produção.

- **Minor — A4 insuficientemente exercitado.** V1 usa waitlist, sem segredo no caminho. `mascararIp:171–172` também não cobre IPv6 terminado em `]`. Acrescentar regressões de segredo e formatos IPv6.

- **Minor — Janela sem aceite verificável.** Faltam fronteira N/N+1, recuperação após expiração e concorrência; o Caffeine expira desde a criação/substituição, não por minuto civil.

- **Minor — Garantia absoluta incompatível com cache limitado.** `maximumSize(10_000)` permite expulsar contadores antes da janela. Registrar essa limitação e a condição operacional aceita.

VEREDITO: NOT READY
