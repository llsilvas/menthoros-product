---
seq: 4
change: add-athlete-self-completion
gate: dor
kind: review
round: 2
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 8ca90c78016bd7c9c16cc2e6ccb0c9e9ef5604e5cf8385567230320b711d8d63
spec_files: proposal.md=b70a666805c2 design.md=b40f5aefec8c specs/athlete-self-completion/spec.md=14a2910b338b
commit: 63699c48
date: 2026-12-27
---
**NOT READY** — `add-athlete-self-completion`: 2 Major. Não li `reviews/`. Li os arquivos dos diretórios principais, sem conferir o SHA. Passei das 500 palavras por causa das lentes.

**Major 1: lesão pré-preenchida com "Não" leva a 422**
- **Spec:** D1 (`design.md:8-11`) manda mostrar os valores gravados e enviar só o que o atleta alterou. A origem exige a resposta sobre lesão (CA10, DEC-18).
- **Código:** o atleta novo já tem `temLesao=false` (`Atleta.java:171`, e o `POST` mínimo envia `false`). O chip mostraria "Não" marcado (`OnboardingSaudeStep.tsx:21`).
- **Cenário:** atleta sem lesão vê "Não", não toca, envia nulo e a conclusão responde 422 com a tela mostrando a pergunta respondida.
- **Correção:** dizer que lesão não vem de `current-data` nem é pré-marcada, e testar esse caminho.

**Major 2: rascunho antigo do treinador sobrescreve o cadastro**
- **Spec:** "como só o atleta escreve... não há controle de versão" (`design.md:10-11`).
- **Código:** o treinador grava rascunho hoje (`OnboardingController.java:48,64-66`, `preenchidoPorCoach`), e essas linhas continuam na tabela. A única proteção é a recusa por `updatedAt` (`OnboardingServiceImpl.java:296-303`), que a origem remove.
- **Cenário:** rascunho do treinador com objetivo e dias antigos, depois cadastro editado. O atleta antigo retoma e conclui. O front envia o rascunho inteiro (`useOnboarding.ts:37,54`), e os valores antigos vencem, viram "divergência do atleta" e violam CA4.
- **Correção:** decidir o destino dos rascunhos `RASCUNHO` com `preenchido_por_coach=true` (limpar na migration ou ignorar), com teste.

**Minor**
- `design.md:10`: explicitar que respostas de sessões anteriores são reenviadas. O `POST` substitui o rascunho (`OnboardingServiceImpl.java:228-244`), e a leitura literal de "só o que alterou" as apagaria.
- CA11: a conclusão grava os dias sem a limpeza do dia longo que o `PUT` faz (`AtletaServiceImpl.java:154-156`).
- CA5: comparar os dias como conjunto. O atleta guarda `List`.
- CA10: definir o cálculo da idade. `getIdade` usa só a diferença de anos (`Atleta.java:260`).
- O banner do atleta depende de `onboardingConcluido` do wizard do treinador (`AthleteHomePage.tsx:222`). A premissa é citada (`proposal.md:42`), mas nada decide o que fazer.
- O delta spec não tem cenários para CA7, CA10 nem `ack`.

**Lentes**
- **L1, aplica.**
  - L1.1: `salvarRascunho` e `concluirOnboarding` são `@Transactional` (`OnboardingServiceImpl.java:206,267`), assim como o delete (`AtletaServiceImpl.java:187`).
  - L1.2: `criarOuAtualizarProvaAlvo` e `montarContexto` são chamadas internas, na mesma transação.
  - L1.3: no delete, o ledger roda em `REQUIRES_NEW` (comentário em `AtletaServiceImpl.java:207`).
  - L1.4: não conferido.
- **L2, aplica.**
  - L2.1: gravam `Atleta`: `AtletaServiceImpl.java:109,165,203`, `AthleteInviteServiceImpl.java:262`, `InjuryClearanceServiceImpl.java:76,127`, `UsuarioSyncServiceImpl.java:166` e `OnboardingServiceImpl.java:322`. A busca se limitou a arquivos desses domínios, e os `@Modifying` não foram abertos um a um.
  - L2.2: `PUT` e delete travam (`:144,197`), a conclusão usa `lockRow` (`:285`) e salvar não trava. D3 cobre.
  - L2.3: há `refresh` na conclusão (`:286`).
  - L2.4: o rascunho é substituído inteiro (ver Major 2 e Minor).
  - L2.5: a conclusão única e a trava cobrem.
  - L2.6: a task 1.3 pede Postgres.
- **L3, aplica.**
  - L3.1: leem os dados o perfil do treinador, a carteira, `/me` e a geração.
  - L3.2: não conferido.
  - L3.3: `INATIVO` recebe 404.
  - L3.4: há um perfil por atleta.
  - L3.5: `PUT`, delete e liberação estão tratados.
  - L3.6: o convite é lido em lote.
  - L3.7: o objetivo do atleta chega ao prompt como hoje. A neutralização não foi conferida.
- **L4, aplica.**
  - L4.1: o delete é transacional e com trava.
  - L4.2: D6 limpa os campos de D2, e D3 impede regravar.
  - L4.3: o gate de consentimento LGPD para atleta não foi conferido.
- **L5, aplica.**
  - L5.1: 422, 409 e 404 estão definidos. O corpo não foi conferido.
  - L5.2: não conferido.
  - L5.3: os ids são `UUID`.
  - L5.4: a segunda conclusão recebe 409.
  - L5.5: os papéis estão definidos.
  - L5.6: a capability é nova.
  - L5.7: `useCurrentUser` captura o erro e o expõe (`useCurrentUser.ts:102-103`). D4 o trata, e o teste é o de rota (2.2).
- **L6, aplica.**
  - L6.1: o convite usa `clock` (`AthleteInviteServiceImpl.java:135`).
  - L6.2: os limites de expiração e idade não estão definidos.
  - L6.3: não conferido.
- **L7, aplica.**
  - L7.1: a falha de `/me` está coberta. Outra aba e offline não foram conferidos.
  - L7.2: o rascunho só é salvo ao avançar ou voltar (`AthleteOnboardingPage.tsx:118-137`).
  - L7.3: a página é importada de forma estática (`App.tsx:39`).
  - L7.4: não há premissa de biblioteca.
- **L8, aplica.**
  - L8.1: "respondido" e "alterado" não têm definição única.
  - L8.2: há gates e verify por task, sem fixture por critério.
  - L8.3 e L8.4: não conferidos.
  - L8.5: faltam o rascunho legado e a lesão não tocada.
  - L8.6: E2E com API simulada.
  - L8.7: coerentes, salvo os Major.
  - L8.8: V1 e V2 têm dono e prazo.
- **L9, aplica.**
  - L9.1: sete lentes além de L8 e L9. A divisão em duas changes já foi feita.
  - L9.2: a dependência ainda está em `changes/`, sequenciada.
  - L9.3: vi migrations até `V128`, e o número não é citado.
  - L9.4: não há limitação aceita a redimensionar.

**Decisões conferidas**
- **Sustentam:** D2 (normalização existe em `OnboardingService.ts:21`, formato dos enums não testado), D3, D4, D5 (o `PUT` trava) e D6 (`AthleteInvite` tem envio e expiração).
- **Não sustenta:** D1 (Major 1 e 2).
- **Não verificadas:** consentimento LGPD e a origem de `maiorTreinoRecenteKm` no DTO do perfil.

VEREDITO: NOT READY
