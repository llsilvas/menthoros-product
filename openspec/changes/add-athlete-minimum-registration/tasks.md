# Tasks — add-athlete-minimum-registration

Backend antes do front. Produção junto com `add-athlete-self-completion`. Gates: backend `./mvnw clean verify`;
front `npm run lint && npm run build && npm run test:run`.

## 1. Backend

- [ ] 1.1 Migration (`objetivo` anulável, `requires_onboarding`) e entidade (D2, D5)
  - verify: teste com Postgres que torna a coluna `NOT NULL` antes da migration e grava atleta sem objetivo
- [ ] 1.2 `POST` mínimo, e-mail na criação, nível `INICIANTE`, `idade` `Integer`, Swagger (CA1, CA2)
  - verify: testes de controller e service, incluindo `PUT` sem e-mail
- [ ] 1.3 Pendência, `pendingFields` e `registrationBlocked` na carteira, bloqueio na geração (CA3, CA4, CA6)
  - verify: testes de service; contagem de consultas da carteira
- [ ] 1.4 Motivo no lote sem contar para o corte (CA5)
  - verify: teste do `BatchPlanProcessor` com lote misto
- [ ] 1.5 Consumidores com atleta mínimo (CA7)
  - verify: um teste por consumidor; carga com Postgres
- [ ] 1.6 Conclusão do onboarding não grava vazio (CA8)
  - verify: teste de service

## 2. Frontend

- [ ] 2.1 Tipos, cliente, diálogo mínimo e payload sem vazios (CA1, CA9)
  - verify: testes do diálogo nos dois modos, com o corpo enviado
- [ ] 2.2 Marcas na carteira e motivo do lote visível (CA3, CA4, CA6)
  - verify: testes de `CoachAthletesPage` e do resultado do lote
- [ ] 2.3 Perfil, `/atletas` e Home do treinador com vazios (CA7)
  - verify: testes das telas
- [ ] 2.4 E2E com API simulada: cadastro mínimo, pendência, edição e recusa da geração
  - verify: spec Playwright em `tests/e2e/coach`

## Validação pós-deploy

- [ ] V1 (fundador, antes do deploy em produção) Cronometrar o cadastro atual de um atleta
- [ ] V2 (fundador, até 7 dias após o deploy) Cadastrar só com nome e e-mail, ver a recusa, completar, concluir o onboarding e gerar — ambiente de testes
- [ ] V3 (fundador, 14 dias após o deploy) Contar atletas novos ainda pendentes — produção, banco
