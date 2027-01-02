---
seq: 2
change: fix-public-rate-limit-ineffective
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 79b7b5e93ac26cc46d2a085ca4d8d4d0bb073ab551a909ffaf0fa50b14676457
spec_files: proposal.md=2431f1db5c3f design.md=6723bd46d33a specs/public-endpoint-rate-limit/spec.md=7a075ab3cd40
commit: 147184a9
date: 2027-01-02
---
## DoR — `fix-public-rate-limit-ineffective` (rodada 1): NOT READY

1 Critical, 1 Major, vários Minor. Não li `menthoros-product/reviews/` e não disparei requisições. Revisão estática no backend e no front; o código de bibliotecas em jar (Spring `ForwardedHeaderFilter`) não foi lido.

Raiz dos caminhos: `/Users/leandrosilva/dev/workspace/menthoros-workspace/`. A change está em `menthoros-product/openspec/changes/fix-public-rate-limit-ineffective/`.

### Critical

**C1. A spec ignora o segundo caminho de entrada até o backend: o proxy `/api/` do front.**

Na spec:
- `proposal.md:31` descreve só a API de testes atrás de Cloudflare e da borda do Railway.
- `design.md:12-16` escolhe a chave a partir de "a borda".
- `design.md:24` fala em "bordas diferentes" sem dizer quais.
- `tasks.md:17-19` não nomeia o host do smoke.

No código:
- `apps/menthoros-front/docker/nginx.conf.template:56-66` faz `proxy_pass` de `/api/` para `BACKEND_URL`.
- `apps/menthoros-front/.env.example:7-12` documenta que no Railway esse destino é a rede privada (`pacific-renewal.railway.internal:8080`), e que `VITE_API_BASE_URL` vazio usa esse proxy.
- `apps/menthoros-front/src/config/env.ts:34-38` tem `''` como padrão.
- Os formulários chamam `${OpenAPI.BASE}/api/public/...` e `/api/v1/waitlist` (`CoachSignupService.ts:26`, `AthleteInviteService.ts:43`, `WaitlistService.ts:21`).

Não conferi o valor da variável em produção. Mesmo que o SPA chame `api.` direto, o host do front continua expondo `/api/` publicamente.

O que acontece seguindo a spec:
- Nesse caminho o `remoteAddr` é o do nginx, e entre nginx e backend não há borda.
- O nginx repassa por padrão os cabeçalhos do cliente. Ele só reescreve `Host`, `Origin`, `X-Real-IP`, `X-Forwarded-For` (anexando) e `X-Forwarded-Proto` (linhas 60-64). `Forwarded`, `CF-Connecting-IP` e `X-Envoy-External-Address` passam, salvo se a borda na frente do front os sobrescrever.
- **Candidato 1 (cabeçalho da borda):** se o host do front não passar pelo Cloudflare, ou tiver domínio `*.up.railway.app` acessível, o atacante forja a chave. Se o cabeçalho não vier, e o fallback for o `remoteAddr`, todos os usuários dividem um contador (cadastro: 3 por hora no total).
- **Candidato 2 (número fixo de saltos):** a cadeia tem comprimento diferente em `api.` e no front. O mesmo N erra em um dos dois.
- Os smokes V1 a V3 podem passar em `api.` e o desvio continuar aberto no host do front.

Correção:
- Listar todos os caminhos de entrada: `api.`, o front `/api/` e os domínios `*.up.railway.app` de ambos.
- Medir cada um na task 1.1.
- Dizer a regra da chave quando o cabeçalho confiável falta ou o caminho é outro. D2 só trata o acesso direto ao Railway invalidando o cabeçalho do Cloudflare (`design.md:16`).
- Exigir A1, A2 e A3 em cada caminho, com o host nomeado em V1 a V3.
- Se a solução exigir mudar o nginx, incluir o front no escopo e nas tasks (a seção de tasks é só "Backend").

### Major

**M1. A medição, da qual toda a solução depende, não é executável como está escrita.**
- `design.md:5-8` manda registrar os campos "no ambiente de testes" e diz que "O log sai antes do merge". `tasks.md:11` repete a remoção do log em 2.1.
- O ambiente de testes é publicado a partir de `develop` (`menthoros-infra/workspace/CLAUDE.md:275`, "toda branch de change entra em `develop`"). Sem merge, o log de diagnóstico não chega lá, e a spec não indica outro mecanismo de deploy.
- `proposal.md:64` diz que a task 1.1 responde Q1 "em testes e em produção", mas `tasks.md:5` e `design.md:5` medem só testes. Nenhuma task mede produção.

Correção: escolher o mecanismo. Por exemplo, um PR de diagnóstico para `develop` com PR de remoção depois, ou deploy manual da branch autorizado pelo fundador. Dizer também como a topologia de produção é conferida (medição própria, ou a premissa de que é igual à de testes e como isso é verificado).

### Minor (corrigir antes ou durante a implementação)
1. `proposal.md:50` e o cenário da spec delta falam em "prefixo codificado". Nas rotas exatas (waitlist, signup, aceitar; `PublicEndpointRateLimitFilter.java:117`) codificar o último segmento (`wait%6Cist`) tem o mesmo efeito. `proposal.md:36` já pede casar como o roteamento casa; alargar A5 e o teste para isso.
2. A4 contra A5: para URI codificada, `uriParaLog` devolve `[uri-nao-canonica]` (`StructuredLoggingFilter.java:130-131`), não a rota mascarada. Não vaza segredo, mas A4 precisa dizer qual é o esperado.
3. `WaitlistControllerIT`, `AthleteInviteControllerIT` (linhas 143-249) e `WaitlistNotificationIT` isolam contadores variando `X-Forwarded-For`. Com a chave nova podem cair todos em `127.0.0.1` e receber `429`. Prever o ajuste em 2.1.
4. D1 pede um filtro antes do `ForwardedHeaderFilter`. Segundo meu conhecimento da biblioteca (não conferido no jar), o Boot o registra em `HIGHEST_PRECEDENCE`, então não há ordem anterior. Prever a alternativa: substituir o registro ou desembrulhar o `ServletRequestWrapper`.
5. O log de diagnóstico tem `Forwarded` e a cadeia XFF, que são texto do cliente. Exigir mascaramento de todos os IPs dentro dessas strings, linha única e tamanho limitado.
6. A task 1.3 não diz o que fazer se o pico passar de 300, e mudar limites é não-objetivo. O registro anterior mostra log retornado parcial (`archive/2027-01/2027-01-02-fix-log-secret-exposure/tasks.md:192`), então a contagem pode subestimar.
7. O cenário "Cabeçalho forjado" da spec delta cita só `X-Forwarded-For`; A2 cita três cabeçalhos. V1 não pede "juntos e separados".
8. As tasks 1.1, 1.3, 2.1 e 2.2 não têm passo de validação próprio. V1 a V4 não têm responsável nem data.
9. Limitações não descritas: um cliente IPv6 pode trocar de endereço dentro do próprio /64, e o contador zera a cada deploy.

### Lentes
- **L1 Transação:** não se aplica (sem escrita em banco).
- **L2 Concorrência:** não se aplica (contador em memória, `AtomicInteger`).
- **L3 Leitores de estado:** não se aplica (sem campo ou status novo).
- **L4 Dado pessoal:** aplica-se (IP em log).
  - L4.1: não há delete.
  - L4.2: IP mascarado no log (`PublicEndpointRateLimitFilter.java:141-142`); o contador expira pela janela (`:66-69`). O log temporário está no Minor 5.
  - L4.3: sem gate de consentimento novo.
- **L5 Contrato:** aplica-se.
  - L5.1: `429` com corpo `{status,error,message}`, sem `code`, e `Retry-After` (`:149-155`).
  - L5.2: não ecoa entrada nem mensagem de exceção (`:153-155`).
  - L5.3: sem identificadores novos.
  - L5.4: a repetição segue em `429` até a janela expirar (`:139-144`).
  - L5.5: rotas públicas; não há tenant.
  - L5.6: a capability é nova, e não há equivalente em `openspec/specs/`.
  - L5.7: o caminho real inclui o nginx (C1). O tratamento de `429` nas telas não foi conferido (a busca por `429` em `src/services` não achou nada).
- **L6 Tempo:** aplica-se.
  - L6.1: relógio interno do Caffeine, no processo.
  - L6.2: janela fixa a partir da primeira requisição (`expireAfterWrite`, `:67`); bloqueia quando passa do limite (`>`, `:140`).
  - L6.3: a expiração é do Caffeine; não há timer próprio.
- **L7 Terceiros:** aplica-se (Spring, Cloudflare, Railway, nginx).
  - L7.1: não se aplica (sem mudança de ciclo de vida no front).
  - L7.2: não se aplica.
  - L7.3: não se aplica.
  - L7.4: o comportamento do `ForwardedHeaderFilter` não foi lido no jar nem medido. A spec o declara a confirmar (`proposal.md:29`).
- **L8 Critérios:** aplica-se.
  - L8.1: "ambiente publicado" não diz host nem caminho (C1).
  - L8.2: A1 a A5 não trazem nível, fixture e comando por critério; D3 e as tasks cobrem em parte.
  - L8.3: o efeito provado é o `429` numa cadeia real (`design.md:25-26`), adequado.
  - L8.4: o teste unitário atual de XFF já passa na base (`PublicEndpointRateLimitFilterTest.java:33-41`), porque não inclui o `ForwardedHeaderFilter`. O contraprova de A2 precisa ser o IT com servidor real.
  - L8.5: expiração de janela e repetição não têm critério; o comportamento não muda.
  - L8.6: existe o padrão `RANDOM_PORT` com limites por propriedade (`LogSecretHygieneServerIT.java:35-39`); a spec não fixa o isolamento dos ITs atuais (Minor 3).
  - L8.7: divergências nos Minor 1 e 7, e em Q1 (M1).
  - L8.8: sem responsável nem data (Minor 8).
- **L9 Tamanho:** aplica-se.
  - L9.1: quatro lentes além de L8 e L9. A trilha já é Full; a divisão não foi discutida. Separar diagnóstico de correção ajudaria a resolver M1.
  - L9.2: `fix-log-secret-exposure` está em `changes/archive/2027-01/`, e a máscara está no código.
  - L9.3: sem migration.
  - L9.4: ver Minor 9. Múltiplas réplicas é não-objetivo.

### Decisões e premissas conferidas
| Item | Resultado |
|---|---|
| Rotas e limites (`proposal.md:25`; filtro `:81-102`) | sustains |
| Chave é só `getRemoteAddr()` (`:159`) | sustains |
| `forward-headers-strategy=framework` (`application.yml:9`) | sustains |
| Cadastro tem limite por e-mail e teto diário (`application.yml:224-225`) | sustains (configuração; o serviço não foi lido) |
| A cadeia recebe `429` com servidor real (`LogSecretHygieneServerIT.java:77-82`) | sustains (teste lido, não executado) |
| Rota casada por URI literal e prefixo codificado escapa (`:115-123`; registro 0.2, linhas 40-42) | sustains |
| A5, casar como o roteamento casa | sustains, com o alcance do Minor 1 |
| A borda é o único caminho relevante para a chave (D2, D3) | does not sustain (C1) |
| Medir em testes com o log removido antes do merge (D1) | does not sustain (M1) |

**Não conferidos:**
- O que o `ForwardedHeaderFilter` faz com `remoteAddr` e os cabeçalhos (`proposal.md:29`).
- Os cabeçalhos de Cloudflare e Railway (`proposal.md:31`).
- Os resultados das rajadas em produção (`proposal.md:19-21`) e `COACH_SIGNUP_ENABLED` em produção.
- O valor de `VITE_API_BASE_URL` e os domínios publicados do front.
- A precedência de `Forwarded` sobre `X-Forwarded-For` (`design.md:18-19`).

VEREDITO: NOT READY
