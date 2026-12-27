# Tasks — fix-athlete-update-preserves-fields

Backend antes do front. Gates: backend `./mvnw clean verify`; front `npm run lint && npm run build && npm run test:run`.

- [ ] 1.1 `PUT` preserva ausentes; obrigatoriedade só na criação; testes de CA1, CA3 e do `POST` inalterado
- [ ] 1.2 Limpar o dia longo fora dos dias (CA4)
- [ ] 2.1 Diálogo envia só o alterado; sem mescla nos dois chamadores; testes de CA2 e CA5

## Validação pós-deploy

- [ ] V1 Editar o nome de um atleta com lesão e conferir que e-mail, lesão e descrição permanecem — ambiente de testes
