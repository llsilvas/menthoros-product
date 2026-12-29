# Tasks — add-athlete-minimum-registration

Backend antes do front. Produção junto com `add-athlete-self-completion`. Gates: backend `./mvnw clean verify`;
front `npm run lint && npm run build && npm run test:run`.

## 1. Backend

- [x] 1.1 Migration (`objetivo` anulável, duas colunas) e entidade (D1, D7)
  - verify: teste com Postgres que torna a coluna `NOT NULL` antes da migration e grava atleta sem objetivo; insert sem `requires_onboarding` nasce pendente;
    apaga só o rascunho do treinador não concluído (CA19)
- [x] 1.2 `POST` mínimo, e-mail na criação, nível `INICIANTE`, `idade` `Integer`, Swagger (CA1, CA2)
  - verify: testes de controller e service, incluindo `PUT` sem e-mail
- [x] 1.3 Faltantes, encerramento da pendência, `pendingFields` e bloqueio na geração (CA3, CA4, CA7, CA8, CA12)
  - verify: testes de service por caminho e ordem; `pendingFields` para pendente, anterior à regra e concluído
    (CA18); recusa sem chamada ao modelo; contagem de consultas da carteira
- [x] 1.4 Motivo no lote sem contar para o corte (CA5)
  - verify: teste do `BatchPlanProcessor` com lote misto
- [x] 1.5 Liberação (CA6, CA9)
  - verify: testes de service e controller, incluindo tenant, inativo, lesão ativa, atleta já não pendente (CA15) e corrida com a conclusão em Postgres
- [x] 1.6 Onboarding só do atleta, lesão obrigatória, sem apagar com vazio, sem gravar nível; sem recusa por `updatedAt` (CA10, CA11, CA16, CA17)
  - verify: testes de papel e de conclusão
- [x] 1.7 Consumidores com atleta mínimo (CA13)
  - verify: um teste por consumidor (carteira, perfil, fila de atenção, `GET /atletas`, prompt); carga com Postgres

## 2. Frontend

- [x] 2.1 Tipos, cliente, diálogo mínimo e payload sem vazios (CA1, CA14)
  - verify: testes do diálogo nos dois modos, com o corpo enviado
- [x] 2.2 Marcas e "Liberar para treino" na carteira; motivo do lote visível (CA3, CA4, CA6, CA12)
  - verify: testes de `CoachAthletesPage` e do resultado do lote
- [x] 2.3 Perfil, `/atletas` e Home do treinador com vazios; remover botão e rota de onboarding do treinador (CA11, CA13)
  - verify: testes das telas e de rota
- [x] 2.4 "Saúde" obrigatória, sem a pergunta de nível (CA10, CA16, CA17)
  - verify: teste da página; atualizar `onboarding-fluxo.spec.ts` e `onboarding-marca.spec.ts`
- [x] 2.5 E2E com API simulada: cadastro mínimo, pendência, recusa e liberação
  - verify: `npx playwright test tests/e2e/coach`

- [x] 2.9 Correções do QA pedidas pelo fundador (2026-12-29): na primeira conclusão o histórico de lesão
  informado pelo atleta soma ao gravado (não substitui), e `temLesao` sem descrição responde 422.
  Acrescentado depois do READY, sem nova revisão de spec. verify: `OnboardingServiceTest`

## Notas do DoR (rodada 9)

- 2.1: peso e altura vazios viram `0` no diálogo atual; omitir pelo campo vazio, não por `NaN`.
- 1.5: a liberação com lesão substitui a descrição ativa; registrar em log que houve substituição, sem o texto.
- 1.6: nesta change sozinha o atleta ainda pode concluir de novo; o 409 chega com `add-athlete-self-completion`.
- 1.6: usuário com papéis de atleta e treinador grava o rascunho como atleta (`preenchido_por_coach=false`).

## Validação pós-deploy

- [ ] V1 (fundador, antes do deploy em produção) Cronometrar o cadastro atual de um atleta
- [ ] V2 (fundador, até 7 dias após o deploy) Cadastrar só com nome e e-mail, ver a recusa, completar, liberar e gerar — ambiente de testes
- [ ] V3 (fundador, 14 dias após o deploy) Contar atletas novos ainda pendentes — produção, banco
