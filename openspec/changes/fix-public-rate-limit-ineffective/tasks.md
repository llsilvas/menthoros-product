# Tasks

## 1. Diagnóstico

- [ ] 1.1 Registrar no `proposal.md` a causa a partir das medições de `add-client-ip-diagnostic` (Q1, Q3) e decidir o design
- [x] 1.2 Repetir a rajada em produção contra `/api/v1/waitlist` com corpo inválido — feito em 2027-01-02, autorizado pelo fundador: 13 POSTs, nenhum `429`
- [ ] 1.3 Contar no log de produção o pico por minuto do webhook do Garmin, contra o limite de 300

## 2. Backend

- [ ] 2.1 Resolver o IP do cliente no filtro (D2), com os testes de D3; remover o filtro de `add-client-ip-diagnostic`; corrigir o comentário de `application.yml` e o javadoc se não forem verdade
- [ ] 2.2 Casar a rota protegida como o roteamento casa (A5), com regressão para prefixo codificado
- [ ] 2.3 Validação: `./mvnw clean verify` (`clean test` não roda os testes de integração)

## Validação pós-deploy

- [ ] V1 (A1, A2, A4) · testes: rajada em `/api/v1/waitlist` com corpo inválido, com e sem cabeçalho forjado
- [ ] V2 (A3) · testes: com um cliente bloqueado, chamar de outra rede
- [ ] V3 (A1, A2) · produção: o mesmo de V1
- [ ] V4 · produção, 7 dias: nenhuma linha `Rate-limit excedido` para o webhook do Garmin
