---
seq: 5
change: add-athlete-invite-whatsapp-link
gate: dor
kind: review
round: 2
reviewer: codex
verdict: NOT READY
spec_hash: 75caf1b09592f6e6f9035233cff36e5295fe8e47bffba4d8c689f54353fdbbc7
spec_files: proposal.md=18bf94df28f0 design.md=5861521ce850 specs/athlete-invite-link/spec.md=011c74c2cf42
commit: 12f23c3d
date: 2026-12-27
---
Revisão estática contra `origin/develop`: backend `d041b35`, front `98b594f`. Considerei cadastro mínimo → autocompletar, com promoção conjunta. Nenhum arquivo alterado; `reviews/` não foi acessado.

- **Critical — Rollback abre janela de tomada de conta.** [Design:39](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-athlete-invite-whatsapp-link/design.md:39) permite emissão entre a primeira invalidação e a troca do backend. O código antigo aceita senha escolhida pelo portador e marca o e-mail como verificado (`AthleteInviteServiceImpl.java:213–233`). A segunda invalidação exclui convites já aceitos. Exigir suspensão e drenagem de emissões/aceites antes da troca.

- **Major — CA7 não tem garantia de atomicidade.** Checar claim e reler invalidação não basta: emissão pode invalidar depois da releitura, antes do vínculo. Hoje emissão faz leitura/save separados, e `AthleteInvite` não tem versionamento. [Design:17](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-athlete-invite-whatsapp-link/design.md:17) precisa definir serialização compartilhada e testes realmente concorrentes.

- **Major — `sentAt` não identifica canal de maneira estável.** O [serviço:161](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AthleteInviteServiceImpl.java:161) entrega o e-mail antes de persistir `sentAt`. Queda nesse intervalo transforma convite entregue por e-mail em convite “por link”, contrariando CA5. Persistência atrasada também permite lookup esconder senha e aceite posteriormente exigi-la. Definir canal imutável.

- **Major — “E-mail do cadastro” diverge do snapshot.** O aceite usa `emailEnviado`; [updateAtleta:153](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AtletaServiceImpl.java:153) permite corrigir o cadastro sem invalidar convites. O link pode continuar criando acesso para o endereço errado. Especificar revogação/reemissão quando o treinador altera o e-mail.

- **Major — Exclusão não revoga o convite.** [deleteAtleta:193](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AtletaServiceImpl.java:193) apenas inativa; lookup e aceite não verificam esse estado. Compartilhar um link continua permitindo provisionar conta para atleta excluído. Definir revogação e revalidação na transação final, incluindo exclusão concorrente.

- **Major — Carteira classificará link gerado como “não convidado”.** [Self-completion D7:45](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-athlete-self-completion/design.md:45) usa `inviteSentAt` e prioriza “sem convite enviado”; WhatsApp mantém esse campo nulo. As entregas conjuntas não resolvem essa incompatibilidade. Ajustar contrato e estados para emissão por link.

- **Major — Recuperação após consumo fica contraditória.** Com resposta perdida ou aceite por terceiro, reabrir mostra [“peça um novo”:401](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/pages/cadastro/CadastroPage.tsx:401), mas nova emissão retorna `ATLETA_JA_VINCULADO`; o atleta ainda não tem senha. A recuperação aceita no proposal precisa aparecer na interface e ser testada com e-mail de ações perdido/expirado.

- **Major — Validação real não bloqueia produção.** [Tasks:21–26](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-athlete-invite-whatsapp-link/tasks.md:21) prevê API simulada e ensaio real até sete dias após deploy. Isso não comprova previamente criação sem credencial, ações do Keycloak e bloqueio de login. Tornar esse ensaio requisito anterior à promoção.

- **Minor — Cliente antigo promete uma senha que será descartada.** [AceiteConviteAtleta:63](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/pages/cadastro/AceiteConviteAtleta.tsx:63) envia senha e depois orienta login. Abas antigas ignoram `passwordByEmail`. Definir comportamento durante convivência de versões e rollback do front.

- **Minor — Novo 409 não tem recuperação definida.** D2b introduz “aceite em andamento”, mas [CoachAthletesPage:259](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/features/coach/pages/CoachAthletesPage.tsx:259) só distingue atleta vinculado; demais conflitos viram erro genérico. Definir código próprio e orientação para aguardar antes de tentar novamente.

VEREDITO: NOT READY
