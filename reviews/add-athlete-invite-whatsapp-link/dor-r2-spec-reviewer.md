---
seq: 4
change: add-athlete-invite-whatsapp-link
gate: dor
kind: review
round: 2
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 75caf1b09592f6e6f9035233cff36e5295fe8e47bffba4d8c689f54353fdbbc7
spec_files: proposal.md=18bf94df28f0 design.md=5861521ce850 specs/athlete-invite-link/spec.md=011c74c2cf42
commit: 12f23c3d
date: 2026-12-27
---
**DoR: add-athlete-invite-whatsapp-link. NOT READY** (3 Major). Não li `reviews/`. Abreviações: `Svc` = `apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AthleteInviteServiceImpl.java`; spec na pasta da change.

## Lacunas

**M1 (Major): e-mail errado ou não entregue vira beco sem saída.**
- O aceite cria a conta e vincula o atleta antes de ele provar posse da caixa (`design.md:9-13`, `Svc:245-264`).
- Com e-mail digitado errado, a conta fica presa a ele, e um estranho dono da caixa pode criar a senha.
- O reconvite dá 409 (`Svc:121-124`). Não achei caminho que desfaça o vínculo (nenhum `setUsuario(null)`).
- `proposal.md:58-59` ("o atleta conclui pelo próprio e-mail") descreve o risco abaixo do real. `proposal.md:11` ("inclusive quando o e-mail não chega") não se cumpre, pois a senha depende de e-mail.
- Correção: decidir a recuperação (ou aceitá-la como manual, com procedimento) e ajustar o Why.

**M2 (Major): qual e-mail vale?**
- `proposal.md:17` e `spec.md:12-13` dizem "do cadastro". `design.md:9` diz "do convite", que é um snapshot (`Svc:149`, `AthleteInvite.java:52`).
- Se o treinador corrigir o cadastro, o link antigo continua criando conta no e-mail velho.
- Correção: escolher a regra (por exemplo, recusar o aceite se divergirem) e criar o CA.

**M3 (Major): "relê o convite" não garante `spec.md:24`.**
- Sem trava, a emissão pode invalidar entre a releitura e o commit.
- O `save(convite)` destacado (`Svc:263-264`) regrava `invalidated_at = null`: vincula por convite invalidado e deixa o novo aberto.
- A guarda dos 5 minutos é leitura seguida de `save` inteiro (`Svc:136-138`). O `save` de `sentAt` (`Svc:163-164`) também pode apagar `claimed_at` ou `invalidated_at`.
- Correção: UPDATEs condicionais (aceite só se não invalidado, com rowcount; invalidação só sem claim recente; `sentAt` dirigido) e teste intercalado em Postgres.

**Minor**
- `criarUsuario` sempre envia a credencial, e `Map.of` rejeita senha nula (`KeycloakOrganizationGatewayImpl.java:143-156`): mandar omitir.
- Fixar 400 para convite por e-mail sem senha (CA5).
- O realm não define a validade do link de ações; presumo o padrão de 12 h (não verificado).
- Quem consome o link escolhe o `nome` da conta.
- CA2 não fixa o status de outra assessoria; o 409 do CA7 não tem `code` nem mensagem própria.

## Lentes
**L1 aplica**
1. L1.1: emissão sem transação (`Svc:111`); aceite com `TransactionTemplate` (`Svc:245`).
2. L1.2: `claim` e `liberarClaim` são `@Transactional` (`AthleteInviteRepository.java:44,57`), sem transação externa.
3. L1.3: Keycloak, SMTP e claim ficam fora; há compensação (`Svc:293`).
4. L1.4: uma conexão por vez, pela leitura do código.

**L2 aplica**
1. L2.1: `Svc:138,145,164,264`; `claim`, `liberarClaim`; SQL de rollback.
2. L2.2: só `claim` é condicional (M3).
3. L2.3: convite destacado (M3).
4. L2.4: sim (M3).
5. L2.5: insuficiente (M3).
6. L2.6: não especificado.

**L3 aplica**
1. L3.1: `sentAt` passa a decidir o canal; lookup e aceite.
2. L3.2: não; `findOpen` inclui `sentAt` nulo.
3. L3.3: falha de SMTP cai como "por link", o lado restritivo.
4. L3.4: um convite aberto por atleta.
5. L3.5: edição de e-mail (M2); exclusão do atleta não verificada.
6. L3.6: não há consulta em lista.
7. L3.7: nome livre; chegada a prompt não verificada.

**L4 aplica**
1. L4.1: não há exclusão nova.
2. L4.2: conta órfã (M1).
3. L4.3: não verificado.

**L5 aplica**
1. L5.1: parcial (Minor).
2. L5.2: o 404 atual ecoa o id (`Svc:116`).
3. L5.3: UUID tipado; não verifiquei o erro.
4. L5.4: cada chamada invalida o link anterior.
5. L5.5: guardas iguais às de `AtletaController.java:159-161`.
6. L5.6: delta só ADDED; diretório canônico não conferido.
7. L5.7: a página trata o erro (`CoachAthletesPage.tsx:257`); testar ali.

**L6 aplica**
1. L6.1: `Clock` da aplicação.
2. L6.2: "menos de 5 minutos", limite exclusivo.
3. L6.3: `expiresAt` conferido antes de agir (`Svc:282`).

**L7 aplica**
1. L7.1: aba antiga ignora `passwordByEmail`.
2. L7.2: não verificado.
3. L7.3: não verificado.
4. L7.4: `execute-actions-email` e "esqueci a senha" sem senha não foram medidos; só V1.

**L8 aplica**
1. L8.1: "e-mail" ambíguo (M2).
2. L8.2: níveis e comandos presentes.
3. L8.3: teste de gateway não prova o envio; V1 prova.
4. L8.4: não verificado.
5. L8.5: falta a intercalação (M3).
6. L8.6: API simulada; porta não verificada.
7. L8.7: divergem (M2).
8. L8.8: V1 e V2 têm dono e prazo.

**L9 aplica**
1. L9.1: trilha Full; divisão não discutida, e não vejo necessidade.
2. L9.2: `add-athlete-minimum-registration` não está implementada; a ordem está declarada (`tasks.md:3`).
3. L9.3: sem migration.
4. L9.4: subdimensionado (M1).

## Decisões conferidas
- D1: sustenta.
- D2, canal por `sentAt`: sustenta.
- D2, segurança e recuperação: não sustenta (M1, M2).
- D2b: não sustenta (M3).
- D3 e D4: sustentam.
- Rollback: sustenta.
- Não conferido: comportamento do Keycloak.

VEREDITO: NOT READY
