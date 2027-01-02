# O rate-limit dos endpoints públicos volta a disparar

**Tamanho:** S · **Trilha:** Full
**Iniciativa:** nenhuma — achado de segurança da validação 5.2 de `fix-log-secret-exposure`
**Gaps:** nenhum
**Decisões:** fundador, 2027-01-02: tratar em change própria
**Evidências:** `changes/archive/2027-01/2027-01-02-fix-log-secret-exposure/tasks.md` (registros da 5.2, 2026-12-11 e 2027-01-02)

Trilha Full: risco de segurança.

## Depende de `add-client-ip-diagnostic` (2027-01-02)

A DoR rodada 1 deu NOT READY (`reviews/fix-public-rate-limit-ineffective/`). O design só é decidido com as
medições do diagnóstico, e a spec volta à DoR depois. Pontos a fechar nessa reescrita:

- dois caminhos de entrada (`api.` e proxy `/api/` do front); A1–A3 em cada um, com o host nomeado; front no escopo se o nginx mudar;
- origem confiável escolhida, e a regra quando o cabeçalho falta, é inválido ou duplicado;
- `HEAD` nas rotas `GET`; `X-Forwarded-Prefix`; codificação também no último segmento das rotas exatas;
- log esperado para URI codificada (`[uri-nao-canonica]`);
- webhook do Garmin acima de 300/min: condição de deploy;
- isolamento entre clientes verificado também em produção;
- testes atuais que isolam contadores por `X-Forwarded-For`; limites do cache e IPv6.

## Why

No ambiente de testes o limite por IP não dispara. Em 2027-01-02 (`ccbfe82`): 840 POSTs no webhook do
Garmin (limite 300/min) e 12 em `/api/v1/waitlist` (limite 5/min), nenhum `429`. Em 2026-12-11 o mesmo
com a consulta de convite (15 GETs, limite 10).

O mesmo filtro é a única barreira por IP de `/api/public/coach-signups` e do aceite de convite de atleta,
que criam conta. O cadastro de treinador tem ainda limite por e-mail e teto diário no serviço
(`application.yml:217-225`). Produção também falha: em 2027-01-02 17:03 UTC (`main` `7e22012`),
13 POSTs com corpo vazio em `https://api.menthoros.com/api/v1/waitlist`, todos `400`, nenhum `429`. O
auto-cadastro de treinador está desligado em produção (`COACH_SIGNUP_ENABLED=false`).

## Premissas conferidas (backend `ccbfe82`)

- Rotas e limites: `PublicEndpointRateLimitFilter.java` (waitlist 5/min, signup e aceite 3/h, convites 10/min, callback Garmin 30/min, webhook 300/min).
- A chave do contador é só `request.getRemoteAddr()`.
- `server.forward-headers-strategy=framework` (`application.yml:9`): o `remoteAddr` vem dos cabeçalhos do proxy.
- A lógica e a cadeia funcionam em processo: `LogSecretHygieneServerIT` recebe `429` com servidor real.
- O `ForwardedHeaderFilter` do Spring roda antes: troca o `remoteAddr` e esconde `X-Forwarded-For`/`Forwarded` do filtro de rate-limit (comportamento da biblioteca, apontado na revisão; confirmar no teste de 2.1).
- A rota é casada pela URI literal: prefixo codificado (`athlete%2Dinvites`) chega ao controller sem contar no limite (registro 0.2 de `fix-log-secret-exposure`).
- A API de testes responde atrás de Cloudflare e da borda do Railway (cabeçalhos da resposta de 2027-01-02).

## What Changes

- Medir qual endereço o serviço enxerga por requisição no ambiente publicado.
- Casar a rota protegida do mesmo jeito que o roteamento a casa (fecha o desvio por codificação).
- Fazer a chave do contador ser o IP do cliente, sem depender de cabeçalho que o cliente controla.

## Capabilities

- `public-endpoint-rate-limit` (nova)

## Critérios de aceite

- **A1** — GIVEN o ambiente publicado, WHEN um cliente excede o limite de uma rota pública, THEN recebe `429` com `Retry-After`.
- **A2** — GIVEN o mesmo cliente variando `Forwarded`, `X-Forwarded-For` e `CF-Connecting-IP`, juntos e separados, a cada requisição, WHEN excede o limite, THEN recebe `429` do mesmo jeito.
- **A3** — GIVEN um cliente bloqueado, WHEN outro cliente de outro IP chama a rota, THEN não é bloqueado.
- **A4** — GIVEN o bloqueio, THEN a linha de log mantém rota mascarada e IP mascarado.

- **A5** — GIVEN um caminho com prefixo codificado que chega ao controller, WHEN excede o limite, THEN recebe `429`.

## Não-objetivos

Mudar limites ou janelas; contador compartilhado entre réplicas; WAF ou regra no Cloudflare como única
solução; CAPTCHA; rate-limit em rota autenticada.

## Métrica de sucesso

A1 e A2 verdes em produção. Sem efeito direto na rotina do treinador; protege o cadastro e o convite que
trazem treinador e atleta para dentro.

## Open Questions & Assumptions

- **Q1** — Qual `remoteAddr` chega ao filtro em testes e em produção? Responde: medição da task 1.1.
- **Q2** — respondida em 2027-01-02: produção também falha.
- **Q3** — O tráfego pode chegar ao Railway sem passar pelo Cloudflare? Muda quais cabeçalhos são confiáveis. Responde: task 1.1.
- Hipótese não confirmada: o endereço varia a cada requisição por causa do proxy.

## Riscos e mitigações

- **Chave errada bloqueia todo mundo junto** (ex.: IP da borda): A3 é critério e vai no smoke.
- **Cabeçalho forjado escapa do limite:** A2.
- **Webhook do Garmin bloqueado** quando o limite passar a valer: 300/min por IP nunca foi exercido em produção. Conferir o volume real antes do deploy (task 1.3).

Revisão adversarial (Codex, 2027-01-02): um bloqueio e três achados maiores, incorporados; o texto revisado não passou por nova rodada.

**Achado de 2027-01-02 (teste com servidor real, add-client-ip-diagnostic):** uma requisição com `X-Forwarded-Prefix` não é contada pelo rate-limit — com o limite de 1 por minuto, a segunda chamada recebeu `400` do controller em vez de `429`. O `ForwardedHeaderFilter` muda o `getRequestURI()` que o filtro compara.
