# Tasks — add-athlete-self-completion

Depois de `add-athlete-minimum-registration`; produção junto. Gates: backend `./mvnw clean verify`; front
`npm run lint && npm run build && npm run test:run`.

## 1. Backend

- [ ] 1.1 Migration e rascunho com campos novos, limites e `version` (CA6, CA11)
  - verify: testes com Postgres para o 409 de versão
- [ ] 1.2 `current-data` com tenant e posse (CA2)
  - verify: testes de controller
- [ ] 1.3 Conclusão: validação do conjunto, gravação só do respondido, anular espelhados (CA3, CA4)
  - verify: testes de service
- [ ] 1.4 Conclusão única e `registrationPending` em `/users/me` (CA1, CA7)
  - verify: testes de atleta e de proxy
- [ ] 1.5 Divergências, limpeza e `ack` (CA5)
  - verify: testes por caminho de limpeza e de tenant
- [ ] 1.6 Nível fora do caminho do atleta; maior treino no perfil (CA8)
  - verify: testes de service
- [ ] 1.7 Estado do convite, `registration_completed_at` e exclusão (CA9, CA10)
  - verify: testes dos quatro estados e da exclusão

## 2. Frontend

- [ ] 2.1 Onboarding: valores atuais, campos novos, envio só do respondido, `DRAFT_CHANGED` (CA2, CA6)
  - verify: testes da página, com salvar e retomar
- [ ] 2.2 Guarda de rota e tela concluída (CA1, CA7)
  - verify: testes de rota
- [ ] 2.3 Perfil do atleta (divergências, maior treino) e estado do convite na carteira (CA5, CA8, CA9)
  - verify: testes das telas
- [ ] 2.4 E2E com API simulada: primeiro acesso até concluir; atualizar `onboarding-marca.spec.ts`
  - verify: spec Playwright em `tests/e2e/athlete`

## Validação pós-deploy

- [ ] V1 (fundador, até 7 dias após o deploy) Convidar atleta de teste, preencher, concluir e gerar o plano — ambiente de testes
- [ ] V2 (fundador, 14 dias após o deploy) Fração dos atletas novos que concluíram sozinhos em 48 h — produção, banco
