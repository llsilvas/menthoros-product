# Tasks — add-athlete-minimum-registration

Ordem: backend antes do front; a tarefa 1 antes da 2 (contrato relaxado sem tratar nulo quebra o TSB).
Validação de cada bloco: backend `./mvnw clean verify`; frontend `npm run lint && npm run build`.

## 1. Backend — nulos e schema (D3, D4) — PR próprio, mergeado antes do bloco 2

- [ ] 1.1 Migration: `DROP NOT NULL` em `tb_atleta.nivel_experiencia` e `objetivo`; entidade sem `nullable = false`
- [ ] 1.2 `TsbDiaPersister`: nível nulo usa a constante padrão; teste com atividade e nível nulo
- [ ] 1.3 Varrer os demais consumidores de nível, objetivo e dias com teste de atleta mínimo (carteira, perfil do coach, fila de atenção, `GET /atletas`)
- [ ] 1.4 Projeção de prova recusa atleta sem nível com a lista do que falta
- [ ] 1.5 `AtletaOutputDto.idade` como `Integer`

## 2. Backend — contrato e pendência (D1, D2)

- [ ] 2.1 `POST` mínimo (CA1) e `PUT` que preserva nulos e limpa o dia longo fora dos dias; Swagger atualizado
- [ ] 2.2 Função de pendência; `pendingFields` na carteira (sem N+1); `registrationPending` em `/users/me`
- [ ] 2.3 Geração recusa com a lista completa (CA4)
- [ ] 2.4 `created_pending` e `registration_completed_at` (migration e gravação)
- [ ] 2.5 Estado do convite na carteira: `hasAccess`, `inviteSentAt`, `inviteExpiresAt`, em lote (CA9)

## 3. Backend — onboarding (D5, D6)

- [ ] 3.1 Migration e rascunho com nascimento, sexo, peso, altura, dia longo e `athlete_version` (a base é a enviada pela tela)
- [ ] 3.2 `GET .../onboarding/current-data`, com testes de tenant e posse
- [ ] 3.3 Conclusão exige obrigatórios e não sobrescreve com nulo (CA3)
- [ ] 3.4 Conflito por `version` com `code REGISTRATION_CHANGED` e `seenVersion`, lesão incluída (CA6)
- [ ] 3.5 Precedência e `coach_divergences`; perfil do coach devolve; `PUT` que muda os três campos e `ack` limpam (CA8)

## 4. Frontend — treinador (D7)

- [ ] 4.1 `npm run generate:api` contra o backend da branch
- [ ] 4.2 `AtletaDialog` mínimo; `PUT` só com campos alterados; sem mesclar em `CoachAthletesPage` e `useCrud`; `useCrud` sem fallbacks
- [ ] 4.3 Chip "Cadastro pendente" com o que falta na carteira (CA1, CA5)
- [ ] 4.4 Perfil do atleta e `/atletas` com dados ausentes (CA7)
- [ ] 4.5 Estado do convite junto do chip de pendência (CA9)
- [ ] 4.6 Divergências no perfil do atleta, com botão "Vi" (CA8)

## 5. Frontend — atleta (D5, D6)

- [ ] 5.1 Onboarding: preenchimento com dados atuais e campos novos
- [ ] 5.2 Guarda de rota para atleta pendente, com estado de erro do `/me` (CA2)
- [ ] 5.3 Tela de conflito (CA6) e resumo da conclusão com o nível que vale (CA8)
- [ ] 5.4 Telas do atleta com cadastro mínimo, em 390px e desktop (CA7)

## Validação pós-deploy

- [ ] V1 (antes do deploy em produção) Cronometrar o cadastro atual de um atleta pelo treinador — produção, front
- [ ] V2 CA2: criar atleta mínimo, convidar com e-mail de teste, aceitar, ser levado ao onboarding — ambiente de testes, front + backend
- [ ] V3 Cronometrar o cadastro mínimo depois do deploy — produção, front
- [ ] V4 Fração dos atletas criados após o deploy, pendentes na criação, que concluíram em 48h (`created_pending` e `registration_completed_at`, contando desde a criação e desde o envio do convite; contar também os que saíram da pendência sem nascimento ou dia longo, Q7) — produção, banco, 14 dias após o deploy
