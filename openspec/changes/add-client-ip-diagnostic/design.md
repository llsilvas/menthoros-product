# Design

Um `OncePerRequestFilter`, ordem posterior ao `ForwardedHeaderFilter`. Desembrulha
`HttpServletRequestWrapper.getRequest()` até a requisição original e lê dali. Não reordena nem substitui o
filtro do Spring, não altera a requisição. O `remoteAddr` efetivo é o da requisição recebida pelo filtro; o
original, o da desembrulhada. Cabeçalhos por `getHeaders` (todas as ocorrências).

Fica no pacote `security`, em `INFO`: é o logger que o perfil `cloud` deixa passar (`logback-spring.xml:66`,
`application-cloud.yml:107` põe o root em `warn`).

Precisa rodar antes do `PublicEndpointRateLimitFilter`, para registrar também requisições bloqueadas.

Token comparado em tempo constante (`MessageDigest.isEqual`).

Teste: integração com servidor real, porque o efeito só existe com a cadeia montada.

Rollback: remover a variável desliga, com redeploy do serviço e sem mudança de código.
