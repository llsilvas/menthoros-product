# Design

Um `OncePerRequestFilter`, ordem posterior ao `ForwardedHeaderFilter`. Desembrulha
`HttpServletRequestWrapper.getRequest()` até a requisição original e lê dali. Não reordena nem substitui o
filtro do Spring, não altera a requisição.

Precisa rodar antes do `PublicEndpointRateLimitFilter`, para registrar também requisições bloqueadas.

Token comparado em tempo constante (`MessageDigest.isEqual`).

Teste: integração com servidor real, porque o efeito só existe com a cadeia montada.

Rollback: remover a variável desliga sem deploy.
