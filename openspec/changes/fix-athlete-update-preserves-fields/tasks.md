# Tasks — fix-athlete-update-preserves-fields

Backend antes do front. Gates: backend `./mvnw clean verify`; front `npm run lint && npm run build && npm run test:run`.

## 1. Backend

- [x] 1.1 `PUT` preserva ausentes; obrigatoriedade só na criação (o `POST` aciona o grupo no controller); regra de lesão só com `temLesao` ou `descricaoLesao` no payload (CA1, CA3, CA6, CA7). Atualizar `AtletaServiceImplTest`, `AtletaPorIdContratoTest` e `AtletaMapperTest`, que descrevem o comportamento antigo (autorizado pelo fundador em 2026-12-27)
  - verify: testes de CA1, CA3, CA6, CA7 e do `POST` inalterado; `./mvnw clean test`
- [x] 1.2 Limpar o dia longo fora dos dias enviados (CA4)
  - verify: teste no service
- [x] 1.3 E-mail vazio repetido viola a coluna única (defeito anterior, fora do escopo): registrar no PR, sem corrigir
  - verify: nota no corpo do PR

## 2. Frontend

- [x] 2.1 Diálogo de edição envia só o alterado; `descricaoLesao` só com a caixa marcada; sem mescla nem GET prévio em `CoachAthletesPage` e `useCrud`; atualizar `CoachAthletesPage.test.tsx` e `useCrud.test.ts` (CA2, CA5)
  - verify: testes com o diálogo real, incluindo marcar, digitar e desmarcar, e o corpo do `PUT` nos dois chamadores
- [x] 2.2 E2E da edição: o corpo do `PUT` leva só o campo alterado
  - verify: spec Playwright em `tests/e2e`

## Validação pós-deploy

- [ ] V1 (fundador, até 7 dias após o deploy) Editar o nome de um atleta com lesão e conferir que e-mail, lesão e descrição permanecem — ambiente de testes
