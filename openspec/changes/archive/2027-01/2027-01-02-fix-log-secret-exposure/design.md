# Design: fix-log-secret-exposure

Base de código: `apps/menthoros-backend` @ `ba4cd4c4` (`develop` em 2026-12-10).

## D1 — Uma função de máscara, que recusa URI não canônica

**Decisão.** Estender `StructuredLoggingFilter.uriParaLog(String)` e fazer dela o único caminho por
onde uma URI de requisição chega a um log.

- Ela já é `static` e package-private, e os três filtros que logam URI
  (`StructuredLoggingFilter`, `PublicEndpointRateLimitFilter`, `JwtTenantFilter`) estão no mesmo
  pacote `security`. Não precisa de classe nova nem de mudar visibilidade.
- Prefixos sensíveis (o segmento seguinte é segredo):
  `/api/v1/garmin/webhook/`, `/api/public/founding-invites/`, `/api/public/athlete-invites/`.
- Exceção literal: `/api/public/athlete-invites/aceitar` é sub-rota, não token — sai sem máscara.
- Saída para rota sensível: `<prefixo>***`. Para as demais: a URI como veio.

**Regra para URI não canônica (o que `N8` exige).** A função não decodifica nem normaliza. Uma URI
que contenha `%`, `..`, `;`, `\` ou `//` é logada como o marcador fixo `[uri-nao-canonica]`, sem
nenhum trecho dela. Só URI canônica chega ao casamento de prefixo.

Por que não normalizar: o segredo legítimo chega sempre em forma canônica (link do convite, chamada
do Garmin). URI codificada vem de cliente anômalo e carrega palpite, não segredo real — não paga um
decodificador com teto de rodadas, que é exatamente o tipo de código onde a máscara falharia.
Método, status e `request_id` continuam na linha.

`shortcut:` rota legítima com `%` no caminho perde a URI no log; evoluir para normalização se o
marcador aparecer em tráfego legítimo.

O teste é a tabela: para cada linha de `N8`, nem o valor cru, nem o decodificado, nem o parcialmente
decodificado aparece na saída.

**Alternativas descartadas**

| Alternativa | Por que não |
|---|---|
| Logar o template da rota (`BEST_MATCHING_PATTERN_ATTRIBUTE`) | só existe depois do dispatch; `request_started` e o filtro de rate-limit rodam antes |
| Mascarar todo último segmento de `/api/public/**` | apaga rota legítima (`/coach-signups`, `/aceitar`) e fere `A6` |
| Regex genérica "segmento com cara de token" | heurística; falha em silêncio para o próximo formato de token |
| Decodificar até estabilizar e resolver `..` antes de casar | mais diagnóstico para URI anômala, ao custo de um decodificador próprio em caminho de segurança |
| Classe utilitária nova (`LogSanitizer`) | a função já existe no lugar certo; mover só gera diff |

**Call sites que mudam**

| Arquivo | Linha @ `ba4cd4c4` | De | Para |
|---|---|---|---|
| `PublicEndpointRateLimitFilter` | 141 | `request.getRequestURI()` | `StructuredLoggingFilter.uriParaLog(...)` |
| `JwtTenantFilter` | 95, 114, 147 | `request.getRequestURI()` | idem |
| `StructuredLoggingFilter` | 65 | já usa | sem mudança de chamada |
| `GlobalExceptionHandler.handleNoResourceFound` | 374 | `ex.getResourcePath()` | `uriParaLog(...)` — só o log; o corpo da resposta não muda |

`getResourcePath()` vem sem a barra inicial; `uriParaLog` precisa casar o prefixo nas duas formas (a
task 1.9 fixa isso em teste). Para o handler alcançá-la, a função passa a `public` — é a única
mudança de visibilidade.

O casamento de rota do rate-limit (`politicaDe`, linhas 114-127) **não** muda — ver Non-goals.

## D2 — Strava: status e operação, nunca o corpo

**Decisão.** Replicar o padrão de `IntervalsIcuClientImpl.traduz` (linhas 331-337): corpo de terceiro
não entra em log nem em mensagem de exceção.

- `callTokenEndpoint` recebe a operação (`authorization_code` | `refresh_token`) e loga
  `status` + operação.
- A `IllegalStateException` lançada carrega status + operação; a `WebClientResponseException` segue
  como `cause` (a mensagem dela traz status e URL do endpoint de token, não o corpo — a task 2.1
  afirma isso em teste, não presume).
- `getValidToken` (linha 115) loga a classe da exceção em vez de `ex.getMessage()`: o `catch` é de
  `RuntimeException` e a mensagem não é controlada por este código.

**Custo assumido.** Perde-se o motivo textual que o Strava devolve (code reutilizado, client
inválido). Status + operação distingue os casos que importam operacionalmente (`400` na troca = code
inválido/reutilizado; `401` = credencial do app; `400`/`401` na renovação = refresh revogado). A
extração de campos por allowlist fica como questão aberta 1 do proposal.

## D3 — Rótulo de tenant só para falha de tenant

**Problema.** `GlobalExceptionHandler.handleIllegalState` trata toda `IllegalStateException` como
"contexto de tenant ausente". Há 48 `throw new IllegalStateException` em `src/main`, e só um é de
tenant (`TenantContext.getRequiredTenantId`).

**Decisão.**

- Nova `TenantContextMissingException extends IllegalStateException` (identificador novo nasce em
  inglês, ADR-0007), lançada por
  `TenantContext.getRequiredTenantId()` com a mesma mensagem de hoje.
- Handler dedicado para ela: **idêntico ao atual** — mesmo log `SECURITY: …`, mesmo `403`, mesmo corpo.
- `handleIllegalState` (genérico) mantém `403` e o corpo atual — **contrato intocado** — e troca só o
  rótulo do log: neutro, com a classe da exceção e `ex.getMessage()`.

`getMessage()` fica no genérico: removê-lo tiraria o diagnóstico de 47 origens e é o que o handoff
§5.4 deixa fora. O corpo de terceiro sai na origem (D2) — a única mensagem de `IllegalStateException`
em `src/main` que o embutia.

**Alternativas descartadas**

| Alternativa | Por que não |
|---|---|
| Exceção `StravaApiException` → `502` | muda o contrato do callback; conserta o rótulo só para o Strava e deixa as outras 46 origens mentindo |
| Handler decidir pelo texto da mensagem | acopla o handler a uma string |
| Mudar o genérico para `500` | correto em tese, mas é contrato de API em 47 pontos — change própria |

**Compatibilidade.** Subclasse: todo `catch (IllegalStateException)` e todo
`assertThrows(IllegalStateException.class, …)` existente continua passando. O Spring resolve o handler
mais específico.

## Plano de teste

Captura de log com `ListAppender` no logger raiz (padrão já usado em `StructuredLoggingFilterTest`),
para pegar qualquer classe e qualquer nível. Valores sintéticos, únicos por teste.

| Cenário | Onde | Tipo |
|---|---|---|
| `N1`, `N4` | `PublicEndpointRateLimitFilterTest` | unitário de filtro (`MockHttpServletRequest`) |
| `N2`, `N3`, `N7` | `StructuredLoggingFilterTest` | unitário de filtro |
| `N8` | `StructuredLoggingFilterTest` | parametrizado sobre `uriParaLog` + um caso por filtro |
| `N5`, `N6` | `StravaOAuthServiceImplTest` | unitário de serviço, `WebClientResponseException` com marcador no corpo |
| `N9` | `GlobalExceptionHandlerTenantTest` | os dois ramos: tenant e não-tenant |
| webhook com JWT sem tenant (task 1.7) | teste novo de `JwtTenantFilter` | unitário de filtro |
| rota sensível inexistente (task 1.9) | teste novo do handler de recurso inexistente | unitário, caminho com e sem barra inicial e com prefixo codificado |
| cadeia real (task 1.11) | teste novo com `MockMvc` e os filtros | integração |
| perfil `dev` (task 1.12) | teste novo com servidor embarcado e níveis de `dev` | integração: convite, query sensível, rota inexistente e prefixo codificado |
| `A5` | asserção de busca em todos os acima | helper de asserção local ao teste |
| `A7` | `./mvnw clean verify` | suíte |

Os testes de filtro unitários não executam o `DispatcherServlet` nem os handlers de erro, e podem
ficar verdes com vazamento na cadeia real. Por isso `N2`, `N3`, `N7` e a rota sensível inexistente
rodam **também** por `MockMvc` com a cadeia de filtros real e os níveis de log do perfil `cloud`,
inspecionando mensagem formatada, MDC e throwable de cada evento.

**Log `DEBUG` do framework em `dev` (decisão `D03`).** O requisito vale para todo perfil. A task 0.5
mede, pela cadeia real com os níveis de `dev`, quais loggers do framework emitem o caminho ou a query
das superfícies desta change. A solução autorizada (opção A) é uma linha em `application-dev.yml`:
`"[org.springframework.web]": info`. Ela cobre os três emissores apontados no DoR, todos sob esse
pacote: `DispatcherServlet` (caminho e query), o resolvedor de exceções (exceção de recurso
inexistente com o caminho) e o escritor de resposta (corpo do `404`, que ecoa o caminho).

**Medição da 0.5 (2026-12-10, servidor embarcado, raiz em `DEBUG`).** Emitem o caminho:
`DispatcherServlet`, `ResourceHttpRequestHandler`, `ExceptionHandlerExceptionResolver`,
`HttpEntityMethodProcessor` — cobertos pela linha autorizada — e
`org.apache.catalina.webresources.Cache` (`Increased cache size … at [/api/public/…/<token>/extra]`),
só para rota inexistente sob prefixo sensível. Este último está **fora** de `org.springframework.web`:
o critério de parada foi acionado, o impedimento foi apresentado e o fundador autorizou o segundo
logger (`"[org.apache.catalina]": info`), aplicado no mesmo arquivo.

**Critério de parada da 1.12.** Parar e apresentar se a 0.5 medir emissor fora de
`org.springframework.web`, ou se a correção exigir tocar `logback-spring.xml`,
`application-cloud.yml` ou mais de um logger em `application-dev.yml`.

**Como o teste prova.** O `MockMvc` usa um servlet de teste, com outra categoria de logger — não
serve para esta medição. A 0.5 e a 1.12 usam servidor embarcado (`RANDOM_PORT`) com o
`DispatcherServlet` real e os níveis de `dev` (raiz em `DEBUG`). Para que o teste valide o arquivo e
não uma cópia do valor, uma asserção separada lê `application-dev.yml` e confere o override.

## Rollback

Reverter o commit de squash. Sem migration e sem dado; a única configuração é a linha de `application-dev.yml`, que volta junto. O efeito do rollback é voltar
a logar os valores — nada a desfazer além disso.
