---
seq: 18
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 9
reviewer: spec-reviewer
verdict: READY
spec_hash: 1d9e001c96b94a7d342e87daceacfc5958e772d56d2d5940d446cb6cab7d04a9
spec_files: proposal.md=7eda9d15fc3f design.md=ec2d022c3182 specs/athlete-minimum-registration/spec.md=bf97d8c80347
commit: 8636f457
date: 2026-12-27
---
**DoR `add-athlete-minimum-registration`: READY.** Nenhuma lacuna Critical ou Major. Não li `reviews/`. Li os arquivos dos diretórios principais, sem confirmar que o checkout está em `d041b35`/`98b594f`. Passei um pouco das 500 palavras por causa das lentes obrigatórias.

**Lacunas Minor**
1. `design.md` D2 diz que `true` "sempre grava a lesão", mas o pendente com campo faltando recebe 422 sem gravar. Deixar a exceção junto do "sempre".
2. A liberação com `true` sobre lesão ativa descarta a descrição anterior sem `InjuryEvent`. Se ela veio do `PUT` ou do onboarding, não sobra histórico.
3. Nesta change sozinha, uma segunda conclusão ignora a resposta de lesão (`OnboardingServiceImpl.java:315-316`). O 409 só chega com a dependente, então a promoção conjunta é obrigatória.
4. D3 põe a pendência antes de `validarEstadoAtleta`: um pendente inativo recebe "cadastro pendente" em vez de "inativo".
5. O cabeçalho de decisões do `proposal.md` omite DEC-20 e DEC-21.

**Lentes** (caminhos sob `.../backend/`, salvo indicação)

**L1, aplica**
- L1.1: `PUT` (`AtletaServiceImpl:133`) e conclusão (`OnboardingServiceImpl:267`) são transacionais. A liberação é nova, e D1 exige transação e trava.
- L1.2: `registrarLiberacaoPeloCadastro` é `MANDATORY` (`InjuryClearanceServiceImpl:167`). `montarContexto` e a prova alvo são auto-invocação, na mesma transação.
- L1.3: nada novo fora da transação.
- L1.4: uma conexão nos caminhos novos.

**L2, aplica**
- L2.1: escritores de `Atleta`, todos cobertos:
  - criação: `AtletaServiceImpl:109`
  - `PUT` e exclusão: `:165` e `:203`, travados em `:144` e `:197`
  - lesão: `InjuryClearanceServiceImpl:76,127`, com trava
  - conclusão: `OnboardingServiceImpl:322`, trava em `:285`
  - convite: `AthleteInviteServiceImpl:262`, trava em `:258`
  - vínculo de usuário: `UsuarioSyncServiceImpl:166`, trava em `:160`
- L2.2: trava de linha do atleta, sem ordem múltipla nova.
- L2.3: conclusão e vínculo já fazem `refresh`.
- L2.4: como todos travam, o save inteiro não reverte `registration_completed_at`.
- L2.5: DEC-16 é unidirecional.
- L2.6: corrida em Postgres na task 1.5.

**L3, aplica**
- L3.1: carteira, geração, perfil e prompt.
- L3.2: nenhum filtro que esconda o pendente foi identificado; a consulta da carteira não foi aberta.
- L3.3: atleta anterior à regra tratado (D1).
- L3.4: não se aplica.
- L3.5: exclusão, `PUT` e lesão tratados.
- L3.6: task 1.3 conta consultas.
- L3.7: neutralização de `descricaoLesao` no prompt não verificada.

**L4, aplica**
- L4.1: exclusão lógica e transacional (`AtletaServiceImpl:186-209`).
- L4.2: textos de lesão seguem anonimizados (`InjuryClearanceServiceImpl:179-188`).
- L4.3: nenhum gate legal novo identificado.

**L5, aplica**
- L5.1: 422 com `status/error/message`, sem `code` (`GlobalExceptionHandler:430`).
- L5.2: a mensagem lista nomes de campos.
- L5.3: formato dos ids não verificado.
- L5.4: repetir a liberação é seguro.
- L5.5: 403 para outro tenant e 404 para inativo, declarados.
- L5.6: capability nova.
- L5.7: o motivo do lote chega à tela (`planosDialog.tsx:208-214`); o erro da liberação na carteira fica para a task 2.2.

**L6, aplica pouco**
- L6.1: um timestamp por linha.
- L6.2 e L6.3: sem janela nem prazo.

**L7, aplica**
- L7.1: front antigo na janela de deploy está descrito (D7).
- L7.2: erro e entrada não salva não verificados.
- L7.3: módulos lazy não verificados; nada depende deles.
- L7.4: nenhuma decisão depende de biblioteca.

**L8, aplica**
- L8.1: "pendente" tem definição única.
- L8.2: tasks têm nível de teste e comando.
- L8.3: CA4 verifica ausência de plano.
- L8.4: contraprova no baseline não descrita.
- L8.5: corrida e repetição cobertas em parte.
- L8.6: E2E com API simulada.
- L8.7: coerentes, salvo a Minor 1.
- L8.8: V1 a V3 têm dono e prazo.

**L9, aplica**
- L9.1: sete lentes, trilha Full, já dividida em duas changes.
- L9.2: a dependência é a dependente, sequenciada por DEC-11.
- L9.3: "próximo número livre", número real não conferido.
- L9.4: limitações descritas.

**Decisões conferidas no código**
- Sustentam:
  - lock antes de encerrar a pendência
  - recusa antes do modelo e tratamento próprio no lote (`BatchPlanProcessor:182`)
  - recusa por `updatedAt` existe (`OnboardingServiceImpl:296`)
  - papéis do onboarding (`OnboardingController:48,90`)
  - `PUT` envia só o alterado (`AtletaDialog.tsx:100-110`)
  - nenhum outro nascimento de `PlanoSemanal` por `builder` ou `new`
  - cálculo de carga tolera atleta sem nascimento (`Atleta.java:234-254`)
- Não conferidas: `objetivo NOT NULL` em produção; unicidade global de e-mail no banco.

VEREDITO: READY
