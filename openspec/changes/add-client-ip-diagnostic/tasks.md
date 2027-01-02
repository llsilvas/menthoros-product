# Tasks

## 1. Backend

- [ ] 1.1 Filtro de diagnóstico com teste de integração: token certo registra o `X-Forwarded-For` original; sem token, token errado e variável ausente não registram (A1–A3)
- [ ] 1.2 Validação: `./mvnw clean verify`

## Validação pós-deploy

- [ ] V1 · testes: definir o token e chamar pelos dois caminhos e pelos domínios `*.up.railway.app` que existirem, com e sem `Forwarded`/`X-Forwarded-For` forjados; registrar as linhas no `proposal.md`
- [ ] V2 · produção: o mesmo, depois da promoção a `main`
- [ ] V3 · testes e produção: remover a variável do token
