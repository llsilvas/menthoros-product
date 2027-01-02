# Tasks

## 1. Backend

- [x] 1.1 Filtro de diagnóstico no pacote `security`, com teste de integração `*IT` em servidor real: token certo registra
  os dois `remoteAddr` e todos os cabeçalhos, inclusive duas linhas de `X-Forwarded-For`; sem token, token errado e
  variável ausente ou vazia não registram; valor longo mantém o fim; o token não aparece (A1–A3)
  - Minors da DoR r2: caminho por `StructuredLoggingFilter.uriParaLog` (pode conter token); ordem antes de
    `PublicRequestSizeLimitFilter` e do rate-limit, com teste de requisição bloqueada (`429`) que ainda gera linha;
    testar variável em branco, método e caminho, e quebra de linha (unitário); limitar ocorrências por cabeçalho
    preservando as últimas
  - verify: o `*IT` e o unitário passam
- [x] 1.2 Validação: `./mvnw clean verify`
  - verify: build verde — 2027-01-02, 16.170 unitários e 543 de integração, 0 falhas

## Validação pós-deploy

**Estado:** VALIDATION_PENDING — PR llsilvas/menthoros-backend#313 mergeado em 2027-01-02 (`7e7b407`); V1 depende da variável no ambiente de testes.

- [ ] V1 · testes (Claude Code, no dia do deploy): conferir que `FORWARD_HEADERS_STRATEGY` não está definida no serviço; definir o token e chamar pelos dois caminhos e pelos domínios `*.up.railway.app` que existirem, com e sem `Forwarded`/`X-Forwarded-For` forjados; registrar no `proposal.md` o resultado com os IPs redigidos; forjar só `Forwarded` sintaticamente válido
- [ ] V2 · produção (Claude Code, no dia da promoção): o mesmo, depois da promoção a `main`
- [ ] V3 · testes e produção (Claude Code, no fim da medição): remover a variável do token
