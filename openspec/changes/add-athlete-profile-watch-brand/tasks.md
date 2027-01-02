# Tasks

## 1. Backend

- [ ] 1.1 Serviço que grava só a marca (regras de D2), com testes: sem perfil cria `RASCUNHO`; perfil `COMPLETO` preserva todos os outros campos e o status; marca igual não altera; troca zera modelo e canal incompatível; atleta de outro id ou tenant é recusado
- [ ] 1.2 `PUT /api/v1/atletas/{atletaId}/relogio` com validação e OpenAPI; teste de controller (400 sem marca, 403 para `TECNICO`/`ADMIN` e outro atleta) e de que nenhuma linha de integração muda (A4)
- [ ] 1.3 Validação: `./mvnw clean test`

## 2. Frontend

- [ ] 2.1 Client do `PUT` e `salvar` em `useAthleteWatchBrand`, com testes de sucesso e erro
- [ ] 2.2 Seletor no card de conexão (D3), aviso do card Garmin, callback sem reaparecer (D3), testes A1, A2, A5, A6, A7, A8; texto "informado pelo atleta" em `CoachWatchLine`; ajustar o texto do guia sem marca e os testes de `ConnectionCard`/`WatchConnectionGuide`/`AthleteProfilePage`
- [ ] 2.3 Garmin conectado trava a marca (D4, DEC-2), testes: card Garmin e seletor desabilitado; libera ao desconectar; falha na leitura do status; flag desligada não muda nada
- [ ] 2.4 Validação: `npm run lint && npm run test && npm run build`

## Validação pós-deploy

- [ ] A2/A8 — produção, front + backend: conta sem onboarding e com intervals.icu desconectado declara Garmin, conecta com `activityExport` autorizado, volta pelo callback e o treinador vê ao menos uma atividade
- [ ] A3 — produção: sair e voltar; marca mantida e cadastro inalterado
- [ ] Métrica — produção, banco (leitura): atletas ativos com marca declarada e com Garmin ativo, contra a base de 4 de 11; conferir o caso de origem
