# Tasks — add-athlete-self-completion

Depois de `add-athlete-minimum-registration`; produção junto. Gates: backend `./mvnw clean verify`; front
`npm run lint && npm run build && npm run test:run`.

## 1. Backend

- [ ] 1.1 Migration e rascunho com campos novos e limites (CA10)
  - verify: testes de controller e service
- [ ] 1.2 `current-data` com tenant e posse (CA2)
  - verify: testes de controller
- [ ] 1.3 Conclusão: validação do conjunto, gravação só do respondido, conclusão única, inativo (CA3, CA4, CA6, CA11)
  - verify: testes de service; corrida com a edição do treinador em Postgres
- [ ] 1.4 `registrationPending` em `/users/me` (CA1)
  - verify: testes do endpoint
- [ ] 1.5 Divergências, limpeza e `ack` (CA5)
  - verify: testes por caminho de limpeza e de tenant
- [ ] 1.6 Maior treino no perfil, estado do convite e exclusão (CA7, CA8, CA9)
  - verify: testes dos quatro estados e da exclusão

## 2. Frontend

- [ ] 2.1 Onboarding: valores atuais, campos novos, envio só do respondido, lista do 422 (CA2, CA3, CA10)
  - verify: testes da página, com salvar e retomar
- [ ] 2.2 Guarda de rota e tela concluída (CA1, CA6)
  - verify: testes de rota
- [ ] 2.3 Perfil do atleta (divergências, maior treino) e estado do convite na carteira (CA5, CA7, CA8)
  - verify: testes das telas
- [ ] 2.4 E2E com API simulada: primeiro acesso até concluir; atualizar `onboarding-marca.spec.ts` e
      `onboarding-fluxo.spec.ts`
  - verify: `npx playwright test tests/e2e/athlete`

## Validação pós-deploy

- [ ] V1 (fundador, até 7 dias após o deploy) Convidar atleta de teste, preencher, concluir e gerar o plano — ambiente de testes
- [ ] V2 (fundador, 14 dias após o deploy) Fração dos atletas novos que concluíram em 48 h — produção, banco
