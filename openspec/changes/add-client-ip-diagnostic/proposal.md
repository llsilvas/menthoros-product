# Diagnóstico temporário do IP do cliente visto pelo backend

**Tamanho:** XS · **Trilha:** Full
**Iniciativa:** nenhuma — pré-requisito de `fix-public-rate-limit-ineffective`
**Gaps:** nenhum
**Decisões:** fundador, 2027-01-02: separar o diagnóstico da correção

Trilha Full: lê cabeçalhos de rede e endereço IP (segurança e dado pessoal).

## Why

O rate-limit público não dispara e a correção depende de saber o que chega ao backend. Há dois caminhos de
entrada: `api.<ambiente>` e o proxy `/api/` do front (`apps/menthoros-front/docker/nginx.conf.template:56-66`,
`BACKEND_URL` na rede privada do Railway em produção).

## Premissas conferidas (backend `ccbfe82`)

- `server.forward-headers-strategy=framework` (`application.yml:9`).
- Os wrappers do `ForwardedHeaderFilter` estendem `HttpServletRequestWrapper` (`spring-web` 6.2.18, a versão do projeto, `javap`):
  um filtro posterior alcança a requisição original por `getRequest()`.

## What Changes

- Filtro temporário no backend que registra o endereço e os cabeçalhos originais, só de requisições que
  tragam um cabeçalho `X-Diag-Probe` igual ao valor de `APP_DIAG_PROBE_TOKEN`. Variável ausente, vazia ou em branco:
  não faz nada.

## Critérios de aceite

- **A1** — GIVEN a variável definida, WHEN chega uma requisição com o token certo, THEN uma linha registra método,
  caminho, o `remoteAddr` original, o `remoteAddr` efetivo (o que o rate-limit usa) e **todas as ocorrências**, na
  ordem, de `Host`, `Forwarded`, `X-Forwarded-For`, `X-Forwarded-Host`, `X-Forwarded-Proto`, `X-Forwarded-Prefix`,
  `X-Real-IP`, `CF-Connecting-IP` e `X-Envoy-External-Address`.
- **A2** — GIVEN token errado ou ausente, ou variável ausente, vazia ou em branco (mesmo com cabeçalho vazio), THEN
  nada é registrado.
- **A3** — GIVEN valores enviados pelo cliente, THEN a linha é única, sem quebra, com cada valor limitado a 500 caracteres preservando o **fim** (onde o proxy acrescenta), e o token não aparece.

## Não-objetivos

Corrigir o rate-limit; mudar o nginx; registrar dados de requisições de terceiros; manter o filtro depois da medição.

## Métrica de sucesso

Os cabeçalhos dos dois caminhos registrados em testes e em produção. Sem efeito na rotina do treinador.

## Open Questions & Assumptions

- Os IPs saem **sem máscara**: só requisições nossas, marcadas pelo token, são registradas, e mascarar esconderia a variação que se quer medir.
- Premissa: produção pode ser medida promovendo `develop` → `main`; a promoção leva o que mais estiver em `develop`.

## Riscos e mitigações

- Token vazado exporia os cabeçalhos de quem o usasse, no log: o filtro fica ligado só durante a medição.
- Filtro esquecido no código: a remoção é task de `fix-public-rate-limit-ineffective`.
