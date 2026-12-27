---
seq: 2
change: add-athlete-invite-whatsapp-link
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 955a2e30092e13c19c39582bb688c3f1560f12bc376431c13a9062aa28adc6c0
spec_files: proposal.md=84dcc42a568d design.md=df25009bc13b specs/athlete-invite-link/spec.md=fdf6e609de91
commit: 254c6fea
date: 2026-12-27
---
**DoR `add-athlete-invite-whatsapp-link`: NOT READY** (1 Critical). Não li `reviews/`.

## Gaps

**C1 (Critical): quem recebe o link pode tomar a conta do atleta trocando o e-mail.**
- A spec diz que, sem acesso à caixa de e-mail, o terceiro não conclui o login (`proposal.md:52`) e que "e-mail nasce não verificado" mitiga o link encaminhado (`design.md:23`). Isso é falso.
- O campo de e-mail é editável (`AceiteConviteAtleta.tsx:126-133`) e o backend aceita qualquer endereço (`AthleteInviteServiceImpl.java:213-217`).
- A verificação vai para o e-mail escolhido (`:240-241`), e a conta é vinculada ao atleta (`:261`).
- Cenário: o treinador manda o link no contato errado. O terceiro informa o próprio e-mail, verifica e entra como o atleta, com acesso a dados de saúde. O atleta real passa a receber recusa.
- Correção: em convite sem `sentAt`, o backend deve recusar e-mail diferente de `emailEnviado` (definir status e `code`) e a página deve travar o campo. Ajustar CA3, D2, D3, o spec delta e as tasks, com teste da recusa.
- Declarar também o resíduo: o terceiro define a senha com o e-mail do atleta, e se o atleta clicar na verificação não solicitada, ativa essa conta.

**Minor**
- `tasks.md:3`: falta E2E, que o `CLAUDE.md` do front exige para fluxo que cruza contrato de API e Keycloak.
- CA6 não define o texto da mensagem.
- `design.md:9` diz que o token de um envio falho não chegou a ninguém. Um timeout após a aceitação pelo SMTP pode tê-lo entregue (não verificado); o efeito é o lado seguro.
- Corridas preexistentes com o novo emissor (L2.1) não estão declaradas.

## Lentes
Aplicam: L1-L9.

- **L1.1** `invite` e `aceitar` não têm transação global; só a escrita final (`:245-265`), `claim` e `liberarClaim` (`Repository:44,57`).
- **L1.2** Os `save` fora do template abrem transação própria.
- **L1.3** E-mail, Keycloak e claim ficam fora; há compensação (`:293-305`).
- **L1.4** Não medido.
- **L2.1** Escritores: `:138`, `:145`, `:164`, `:224`, `:264`, `:303`. A spec não define lock. Gerar link durante um envio de e-mail faz `:164` regravar a cópia antiga (o índice parcial barra). Gerar durante um aceite faz `:264` apagar a invalidação.
- **L2.2** Só claim atômico e índice parcial, sem versão.
- **L2.3** Releitura com trava apenas do atleta (`:258`).
- **L2.4** Sim, ver L2.1.
- **L2.5** Não há checagem de versão.
- **L2.6** Não exigido na spec.
- **L3.1** `lookup`, `aceitar` e a página de aceite.
- **L3.2** Não; `findOpen` inclui convites sem `sentAt`.
- **L3.3** O envio SMTP falho também fica "pendente".
- **L3.4** Um convite aberto por atleta (`V91:31-33`).
- **L3.5** Exclusão em cascata (`V91:13`); troca de e-mail não verificada.
- **L3.6** Não há.
- **L3.7** Não se aplica a IA.
- **L4.1** Cascata no banco.
- **L4.2** Conta no Keycloak após exclusão: não verificado.
- **L4.3** O gate de posse do e-mail falha (C1).
- **L5.1** 409 e 422 conferidos (`:121-126`).
- **L5.2** A mensagem de 404 ecoa o `atletaId` (`:116`).
- **L5.3** UUID tipado.
- **L5.4** Repetir gera link novo.
- **L5.5** Anotações em `AtletaController.java:160-161`; resposta a outro tenant não verificada.
- **L5.6** Capability nova (ADDED).
- **L5.7** Propagação do campo novo até a tela não verificada.
- **L6.1** `Clock` da aplicação.
- **L6.2** Validade exclusiva (`AthleteInvite.java:90`).
- **L6.3** Expiração absoluta.
- **L7.1** Aba, offline: não verificado.
- **L7.2** Não verificado.
- **L7.3** Não verificado.
- **L7.4** Bloqueio de popup e clipboard e `verifyEmail` no login não foram medidos.
- **L8.1** Termos suficientes.
- **L8.2** Comandos e nível presentes; fixture pouco detalhada.
- **L8.3** CA3 pode ser provado pelos argumentos ao Keycloak.
- **L8.4** Falta contraprova do e-mail trocado.
- **L8.5** Corridas não cobertas.
- **L8.6** E2E não definido.
- **L8.7** Documentos consistentes entre si.
- **L8.8** V1 e V2 têm dono e prazo.
- **L9.1** Sete lentes além de L8 e L9; trilha Full, divisão não discutida (S é coeso).
- **L9.2** Sem dependência.
- **L9.3** Sem migration.
- **L9.4** O risco aceito está subdimensionado (C1).

## Decisões conferidas
- D1: sustenta.
- D2 (canal por `sentAt`): sustenta para o e-mail sugerido; **não sustenta** como proteção contra link encaminhado.
- D3: sustenta.
- D4: front atual compatível; comportamento do navegador não verificado.
- Rollback: sustenta (`V91:18-20`).
- Falha na verificação reabre o convite: sustenta (`KeycloakOrganizationGatewayImpl.java:289-301`, `:269-271`).

Arquivos em `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-athlete-invite-whatsapp-link/`.

VEREDITO: NOT READY
