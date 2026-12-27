# Tasks — add-athlete-minimum-registration

Backend antes do front. Gates: backend `./mvnw clean verify`; front `npm run lint && npm run build && npm run test:run`.

## 1. Backend

- [ ] 1.1 Migration `DROP NOT NULL` em `objetivo` e entidade (D3)
  - verify: teste de integração grava atleta sem objetivo
- [ ] 1.2 `POST` mínimo, e-mail obrigatório só na criação, nível `INICIANTE`, `idade` `Integer`, Swagger (CA1, CA2)
  - verify: testes de controller e service, incluindo `PUT` sem e-mail aceito
- [ ] 1.3 Pendência: função, `pendingFields` na carteira sem N+1, geração lista tudo (CA3, CA4)
  - verify: testes de service; contagem de consultas da carteira
- [ ] 1.4 Consumidores com atleta mínimo: carteira, perfil, fila de atenção, `GET /atletas`, prompt sem idade `null`, carga (CA5, CA6)
  - verify: um teste por consumidor, com Postgres no de carga
- [ ] 1.5 Conclusão do onboarding não grava vazio (CA7)
  - verify: teste de service

## 2. Frontend

- [ ] 2.1 Tipos e cliente com campos opcionais; diálogo mínimo; payload sem vazios (CA1, CA8)
  - verify: testes do diálogo nos dois modos, com o corpo enviado
- [ ] 2.2 Marca "Cadastro pendente" na carteira (CA3)
  - verify: teste de `CoachAthletesPage`
- [ ] 2.3 Perfil, `/atletas` e Home do treinador com vazios (CA5)
  - verify: testes das telas com atleta mínimo
- [ ] 2.4 E2E: cadastrar só com nome e e-mail e ver a pendência
  - verify: spec Playwright em `tests/e2e/coach`

## Validação pós-deploy

- [ ] V1 (fundador, antes do deploy em produção) Cronometrar o cadastro atual de um atleta
- [ ] V2 (fundador, até 7 dias após o deploy) Cadastrar só com nome e e-mail, cronometrar, completar e gerar o plano — ambiente de testes
- [ ] V3 (fundador, 14 dias após o deploy) Contar atletas criados desde o deploy ainda sem objetivo ou dias — produção, banco
