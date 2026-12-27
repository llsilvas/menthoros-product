# Tasks — add-athlete-minimum-registration

`fix-athlete-update-preserves-fields` já mergeada. Ordem: backend antes do front.
Validação de cada bloco: backend `./mvnw clean verify`; frontend `npm run lint && npm run build && npm run test:run`.

## 1. Backend — nulos e schema (D3, D4)

- [ ] 1.1 Migration: `DROP NOT NULL` em `tb_atleta.objetivo`; entidade sem `nullable = false` em `objetivo`
- [ ] 1.2 Varrer os consumidores de objetivo, dias e dados físicos com teste de atleta mínimo (carteira, perfil do coach, fila de atenção, `GET /atletas`, prompt do plano sem idade `null`, carga do `TsbDiaPersister` com atividade)
- [ ] 1.3 `AtletaOutputDto.idade` como `Integer`

## 2. Backend — contrato e pendência (D1, D2)

- [ ] 2.1 `POST` mínimo, nível padrão `INICIANTE` (CA1) ; Swagger atualizado
- [ ] 2.2 Função de pendência; `pendingFields` na carteira (sem N+1); `registrationPending` em `/users/me`
- [ ] 2.3 Geração recusa com a lista completa (CA4)
- [ ] 2.4 `created_pending` e `registration_completed_at` (migration e gravação), com teste da transição pelo `PUT` e pela conclusão
- [ ] 2.5 Estado do convite na carteira: `hasAccess`, `inviteSentAt`, `inviteExpiresAt`, em lote (CA9), incluindo envio falho

## 3. Backend — onboarding (D5, D6)

- [ ] 3.1 Migration e rascunho com nascimento, sexo, peso, altura, dia longo e `athlete_base` (D6: gravada no primeiro salvamento, limpa na conclusão), com a linha do atleta travada
- [ ] 3.2 `GET .../onboarding/current-data`, com testes de tenant e posse
- [ ] 3.3 Conclusão exige obrigatórios e não sobrescreve com nulo (CA3)
- [ ] 3.4 Conflito por `version` com `code REGISTRATION_CHANGED` e `seenVersion` nos dois corpos, lesão incluída e rascunho de proxy (CA6)
- [ ] 3.7 409 `ONBOARDING_ALREADY_COMPLETED` para o atleta com onboarding concluído; proxy inalterado (CA11)
- [ ] 3.5 Precedência e `coach_divergences`; perfil do coach devolve; `PUT` limpa só a divergência do campo que mudou e `ack` limpa todas (CA8)
- [ ] 3.6 Conclusão e rascunho do atleta sem nível; perfil do coach devolve o maior treino recente (CA10)

## 4. Frontend — treinador (D7)

- [ ] 4.1 Portar o contrato novo para `src/api` (curado à mão; não sobrescrever com o gerador)
- [ ] 4.2 `AtletaDialog` mínimo; `useCrud` sem fallbacks
- [ ] 4.3 Chip "Cadastro pendente" com o que falta na carteira (CA1, CA5)
- [ ] 4.4 Perfil do atleta e `/atletas` com dados ausentes (CA7)
- [ ] 4.5 Estado do convite junto do chip de pendência (CA9)
- [ ] 4.6 Divergências no perfil do atleta, com botão "Vi" (CA8)
- [ ] 4.7 Nível pré-selecionado no diálogo; maior treino recente junto do nível no perfil (CA10)

## 5. Frontend — atleta (D5, D6)

- [ ] 5.1 Onboarding: preenchimento com dados atuais e campos novos; sem a pergunta e a linha de nível para o atleta
- [ ] 5.2 Guarda de rota para atleta pendente, com estado de erro do `/me` (CA2)
- [ ] 5.3 Tela de conflito (CA6) e resumo da conclusão sem nível
- [ ] 5.6 Atleta com onboarding concluído que abre `/athlete/onboarding` vai para a Home (CA11)
- [ ] 5.4 Telas do atleta com cadastro mínimo, em 390px e desktop (CA7)
- [ ] 5.5 E2E da guarda de rota, conclusão e conflito; atualizar `tests/e2e/athlete/onboarding-marca.spec.ts`, que escolhe nível

## Validação pós-deploy

- [ ] V1 (antes do deploy em produção) Cronometrar o cadastro atual de um atleta pelo treinador — produção, front
- [ ] V2 CA2: criar atleta mínimo, convidar com e-mail de teste, aceitar, ser levado ao onboarding — ambiente de testes, front + backend
- [ ] V3 Cronometrar o cadastro mínimo depois do deploy — produção, front
- [ ] V4 Fração dos atletas criados após o deploy, pendentes na criação, que concluíram em 48h (`created_pending` e `registration_completed_at`, contando desde a criação e desde o primeiro envio do convite; contar também os que saíram da pendência sem nascimento ou dia longo, Q7, e quantos têm `maior_treino_recente_km` preenchido, DEC-9) — produção, banco, 14 dias após o deploy
- [ ] V5 (antes do deploy em produção) Conferir que não há onboarding em `RASCUNHO` (D6) — produção, banco
