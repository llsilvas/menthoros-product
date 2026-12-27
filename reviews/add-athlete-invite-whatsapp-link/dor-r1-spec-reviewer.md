---
seq: 1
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
**NOT READY.** Não li `reviews/`. Abreviações: `ASI` = `apps/menthoros-backend/.../services/impl/AthleteInviteServiceImpl.java`; `P`, `D` = proposal.md, design.md da change.

## Gaps

**C1 (Critical): quem recebe o link encaminhado toma a conta do atleta.**
- A spec afirma que, sem a caixa de e-mail do atleta, o terceiro não conclui o primeiro login (P:52), e apresenta D2 como mitigação (D:23).
- É falso. O e-mail do aceite é livre (`AthleteInviteAcceptInputDto.java:29-33`, `ASI:213-214`) e a verificação vai para o e-mail escolhido (`ASI:240-241`).
- Cenário: o terceiro abre o link, digita o próprio e-mail, verifica e fica vinculado ao atleta (`ASI:261`), com acesso a dados de saúde.
- Correção: convite sem `sentAt` recusa e-mail diferente no backend, e a página trava o campo. Incluir CA, cenário e teste. Alternativa é uma decisão explícita que preserve a prova de posse.

**M1 (Major): o risco aceito está subdimensionado (P:52).**
- Mesmo com o e-mail sugerido, o terceiro cria a conta com a senha dele. O convite é consumido e o atleta fica vinculado antes da verificação (`ASI:261-264`).
- O treinador não consegue reemitir (409, `ASI:121-123`).
- Se o atleta clicar no e-mail de verificação, valida a conta com a senha do terceiro. "Esqueci a senha" existe (realm:10), mas não revoga isso sozinho.
- Correção: descrever o risco real e definir a recuperação, ou mudar o fluxo (por exemplo, o atleta definir a senha pela caixa de e-mail).

**Minor**
- Falta E2E, obrigatório no front para fluxos de Keycloak e contrato (tasks 2.x).
- `invite` faz `save` da entidade antiga após o SMTP (`ASI:163-164`). Um link gerado nesse intervalo causa violação da UNIQUE parcial (V91:31-33) e erro depois de o e-mail ter saído.
- "Não chegou a ninguém" (D:9) não é garantido em timeout de SMTP. O efeito cai no lado seguro.
- A métrica não tem meta nem linha de base.
- Nenhum critério testa "link não vai para log" (D:7).

## Lentes

**L1, aplica**
- L1.1: `invite` e `gerarConvite` sem `@Transactional` (`ASI:111`, `AtletaServiceImpl.java:324-333`). No aceite, `TransactionTemplate` (`ASI:245`).
- L1.2: `save` abre transação própria; `claim` e `liberarClaim` têm `@Transactional` (repo:44,57).
- L1.3: invalidação, insert, claim e Keycloak ficam fora; o aceite tem compensação (`ASI:293-305`).
- L1.4: pico de uma conexão no caminho lido; filtros não conferidos.

**L2, aplica**
- L2.1: writers: `ASI:138`, `145`, `164`, `224`, `264`, `303`. O novo método reusa 138 e 145.
- L2.2: sem lock no convite; há claim atômico e UNIQUE parcial. `Atleta` é travado em `ASI:258`.
- L2.3: `Atleta` é relido com lock na transação do aceite.
- L2.4: sim, 164 e 264 podem sobrescrever `invalidatedAt` e `claimedAt`; a UNIQUE barra a ressurreição.
- L2.5: não há versão.
- L2.6: a spec não pede teste de lock.

**L3, aplica**
- L3.1: `sentAt` passa a ser lido pelo aceite e pelo lookup.
- L3.2: `findOpen` inclui convites sem `sentAt` (repo:28-33).
- L3.3: convite com falha de SMTP, tratado em D2.
- L3.4: um aberto por atleta.
- L3.5: reemissão tratada; troca de e-mail usa o snapshot.
- L3.6: não há lista.
- L3.7: não há prompt de IA.

**L4, aplica**
- L4.1: cascade no delete do atleta (V91:13).
- L4.2: anonimização não conferida.
- L4.3: ver C1.

**L5, aplica**
- L5.1: 409, 422, 404, 403 no controller (`AtletaController.java:163-170`).
- L5.2: o 404 ecoa o UUID (`ASI:116`).
- L5.3: UUID tipado.
- L5.4: repetir invalida o link anterior.
- L5.5: `TECNICO`/`ADMIN` com `@RequireTenant`; resposta para outro tenant não conferida.
- L5.6: capability nova, `ADDED` é correto.
- L5.7: a página trata o erro (`CoachAthletesPage.tsx:259-267`); teste em `CoachAthletesPage.test.tsx`.

**L6, aplica**
- L6.1: `Clock` da aplicação.
- L6.2: `expiresAt` exclusivo, `OffsetDateTime`.
- L6.3: expiração absoluta (`AthleteInvite.java:90`).

**L7, aplica**
- L7.1: rota pública; outras abas e offline não conferidos.
- L7.2: montagem na tela de erro não conferida.
- L7.3: módulos lazy não conferidos.
- L7.4: `wa.me` e o bloqueio de popup/clipboard não foram medidos.

**L8, aplica**
- L8.1: termos claros.
- L8.2: nível indicado; comandos só por gate.
- L8.3: CA3 deve verificar `emailVerificado=false` e a chamada ao Keycloak.
- L8.4: contraprova possível: sem `sentAt`, o baseline marca verificado.
- L8.5: e-mail trocado em convite por link não é coberto.
- L8.6: E2E ausente.
- L8.7: documentos coerentes, exceto pelo risco.
- L8.8: V1 e V2 têm dono e prazo.

**L9, aplica**
- L9.1: sete lentes além de L8 e L9; trilha Full. A divisão não foi discutida.
- L9.2: a base `add-athlete-invite-token-link` está arquivada e no código.
- L9.3: sem migration.
- L9.4: não (M1).

## Decisões conferidas
- D1: sustenta.
- D2, canal por `sentAt`: sustenta. Como mitigação de link encaminhado, não sustenta.
- D3 e D4: o código comporta; o comportamento de navegador em D4 não foi conferido.
- Rollback SQL: sustenta.
- Falha no envio da verificação reabre o convite (P:53): sustenta.
- Realm com `verifyEmail: true`: sustenta.

VEREDITO: NOT READY
