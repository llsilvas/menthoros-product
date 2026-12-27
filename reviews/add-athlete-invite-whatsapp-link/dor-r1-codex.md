---
seq: 3
change: add-athlete-invite-whatsapp-link
gate: dor
kind: review
round: 1
reviewer: codex
verdict: NOT READY
spec_hash: 955a2e30092e13c19c39582bb688c3f1560f12bc376431c13a9062aa28adc6c0
spec_files: proposal.md=84dcc42a568d design.md=df25009bc13b specs/athlete-invite-link/spec.md=fdf6e609de91
commit: 254c6fea
date: 2026-12-27
---
Revisão da spec contra `origin/develop`: backend `d041b35`, frontend `98b594f` e realm versionado. Nenhum arquivo alterado; `menthoros-product/reviews/` não foi acessado.

- **Critical — Verificação não protege a identidade convidada.** O aceite permite substituir o e-mail e vincula a conta ao atleta pelo token ([service:213](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AthleteInviteServiceImpl.java:213)). Um terceiro com o link pode verificar sua própria caixa e acessar o atleta original. Isso contradiz o risco aceito no proposal. Definir autorização para troca de e-mail e aplicá-la no backend.

- **Major — Conta não verificada já bloqueia novos convites.** O vínculo e `acceptedAt` são persistidos antes da confirmação do e-mail ([service:245](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AthleteInviteServiceImpl.java:245)); novas emissões passam a receber 409. Mesmo sem trocar o endereço, terceiro pode consumir o convite e escolher a senha. Falta recuperação explícita para esse estado.

- **Major — Invalidar não interrompe aceite em andamento.** `findOpenByAtletaId` inclui convites com `claimedAt`; o aceite posteriormente vincula o usuário sem revalidar a invalidação ([repository:28](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/repository/AthleteInviteRepository.java:28), [service:258](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AthleteInviteServiceImpl.java:258)). Gerar outro link não garante revogação do anterior. Especificar exclusão mútua entre emissão e aceite.

- **Major — Compensação não garante convite recuperável.** O proposal trata reabertura como garantida, mas falhas ao remover usuário ou liberar claim são apenas registradas ([service:293](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/AthleteInviteServiceImpl.java:293)). Pode restar conta órfã causando 409 ou claim preso causando 410. Exigir cenário de falha da compensação e procedimento de reconciliação.

- **Major — Rollback possui janela insegura.** O SQL de invalidação roda enquanto o backend novo ainda aceita emissões ([design:29](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-athlete-invite-whatsapp-link/design.md:29)). Uma aba antiga ou chamada direta pode gerar link depois da limpeza, posteriormente aceito como e-mail verificado pelo backend antigo. Bloquear emissões e drenar requisições antes da limpeza.

- **Major — Validação insuficiente para mudança de autenticação.** [Tasks:3](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-athlete-invite-whatsapp-link/tasks.md:3) não inclui E2E; o teste existente cobre e-mail trocado com API simulada. Incluir geração, compartilhamento, HashRouter, aceite com e-mail inalterado e comprovação de bloqueio do login antes da verificação. O smoke pós-deploy não substitui esse gate.

- **Minor — Aviso de invalidação é unilateral.** Reenviar por e-mail também invalida o link do WhatsApp, mas o diálogo atual só informa novo envio ([carteira:830](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/features/coach/pages/CoachAthletesPage.tsx:830)). Atualizar ambos os avisos.

- **Minor — Resposta perdida não tem recuperação definida.** Como apenas o hash é persistido, timeout após emissão deixa o treinador sem o link; repetir gera outro e invalida o anterior. D4 precisa definir mensagem e retry explícito para resultado desconhecido.

- **Minor — Contrato novo contraria convenção do módulo.** `expiraEm` e `verificacaoDeEmailPendente` são identificadores novos em português. As instruções dos módulos exigem inglês para novos campos de DTO; corrigir antes de estabilizar o contrato.

- **Minor — Métrica não distingue canal com segurança.** `sentAt == null` também identifica falha SMTP. V2 precisa definir registro manual da emissão por link e marco inicial das 48 horas; inferir o canal apenas desse campo distorce a contagem.

VEREDITO: NOT READY
