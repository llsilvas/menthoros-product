# Tasks — add-athlete-invite-whatsapp-link

Depois de `add-athlete-minimum-registration`. Gates: backend `./mvnw clean verify`; front
`npm run lint && npm run build && npm run test:run`.

## 1. Backend

- [ ] 1.1 `POST /{id}/convite/link` com as guardas do `/convite`, sem e-mail (CA1, CA2)
  - verify: testes de service e controller, incluindo tenant alheio e papel ATLETA; link fora do log
- [ ] 1.2 Aceite por link: e-mail travado, sem senha, ações por e-mail; `passwordByEmail` na consulta (CA3–CA5)
  - verify: testes de service e do gateway
- [ ] 1.3 Emissão contra aceite (CA7)
  - verify: testes das duas ordens

## 2. Frontend

- [ ] 2.1 Ação na carteira, diálogo, copiar e WhatsApp, avisos nas duas confirmações (CA6)
  - verify: testes de `CoachAthletesPage`
- [ ] 2.2 Página de aceite para convite por link (CA3)
  - verify: teste de `AceiteConviteAtleta`
- [ ] 2.3 E2E com API simulada: gerar link, abrir e aceitar
  - verify: spec Playwright

## Validação pós-deploy

- [ ] V1 (fundador, até 7 dias após o deploy) Gerar link no ambiente de testes, enviar pelo WhatsApp, aceitar, criar a senha pelo e-mail e entrar; antes, conferir que o login falha
- [ ] V2 (fundador, 30 dias) Contar convidados por link que criaram conta em até 48 h
