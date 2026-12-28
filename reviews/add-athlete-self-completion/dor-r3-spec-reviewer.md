---
seq: 5
change: add-athlete-self-completion
gate: dor
kind: review
round: 3
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 2c0ee5020c74d5bb04e0fe8358d6589f842eacc94bf6c55d8d57d296f8cb0124
spec_files: proposal.md=07c2c723f549 design.md=4ce1d28b3355 specs/athlete-self-completion/spec.md=6522e14b0fb7
commit: e44ebbae
date: 2026-12-27
---
**NOT READY**, por uma única lacuna Major, de uma linha. Passei das 500 palavras por causa das respostas obrigatórias às lentes. Não li `menthoros-product/reviews/`. Li o checkout principal dos dois repos e não confirmei os SHAs `d041b35`/`98b594f`.

Prefixos: change em `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-athlete-self-completion/`; código em `/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/`.

## Major
**M1. O `ack` escreve o perfil fora da regra de trava.** `design.md:28` trava só salvar e concluir. `design.md:43` cria o `ack` sem trava. `PerfilOnboardingAtleta.java:45-50` não tem `@Version` nem `@DynamicUpdate`.
- Cenário: o `ack` lê o perfil, a exclusão anula nascimento e medidas e comita, o `ack` salva a entidade inteira e os dados voltam, contra o CA9. A janela é estreita.
- Correção: `ack` (e a limpeza pelo `PUT`, já travado em `AtletaServiceImpl.java:144`) trava a linha do atleta antes de ler o perfil.

## Minor
- `proposal.md:21` fala em divergência de "o que o atleta mudar"; D5 só cobre objetivo e dias.
- Explicitar `lockRow` + `refresh` em salvar, porque a posse já carregou o atleta (`OnboardingServiceImpl.java:281-286`).
- Testar o 422 pelo caminho real: hoje a página engole o erro num toast genérico (`AthleteOnboardingPage.tsx:144`) e o teste mocka o hook.
- O guard precisa enxergar o `/me` relido (`useCurrentUser` é estado local), senão volta ao onboarding depois de concluir.
- Rollback: quem concluir no backend antigo fica pendente com perfil `COMPLETO` (409 e redirecionamento) até o treinador completar os campos.
- A exclusão mantém `restricoes`, objetivo e dias no rascunho.
- A métrica precisa da fonte do horário de conclusão; `registration_completed_at` inclui liberação pelo treinador.
- Faltam o número da migration e os cenários de 422 e dos estados do convite no spec delta.

## Lentes
**L1 aplica**
- L1.1: `@Transactional` em `OnboardingServiceImpl.java:206,267`.
- L1.2: `montarContexto` e a prova são auto-invocação, na mesma transação.
- L1.3: nada fora da transação no que li.
- L1.4: uma conexão esperada; não medido.

**L2 aplica**
- L2.1, perfil: salvar `:246` e concluir `:325` (cobertos); anonimização `InjuryClearanceServiceImpl.java:183-186` (sob a trava da exclusão); `PUT` (travado); `ack` (**M1**).
- L2.1, atleta: `AtletaServiceImpl.java:165,203` e `report` de lesão travados; demais escritores não verificados.
- L2.2: trava pessimista na linha do atleta, sem versão.
- L2.3: sim, ver Minor.
- L2.4: sim, ver M1.
- L2.5: o status `COMPLETO` sob trava resolve.
- L2.6: Postgres só na corrida concluir × edição (task 1.3).

**L3 aplica**
- L3.1: perfil do treinador, carteira, `/me`, motor de plano.
- L3.2: nenhum filtro que esconda o estado, no que li.
- L3.3: atleta anterior à regra, coberto pelo CA11.
- L3.4: um perfil por atleta.
- L3.5: exclusão e `PUT` tratados.
- L3.6: convite em lote.
- L3.7: objetivo já vai ao atleta (`:305`), com limite de 500; tratamento no prompt não verificado.

**L4 aplica**
- L4.1: exclusão transacional (`AtletaServiceImpl.java:186-209`).
- L4.2: ver M1 e Minor.
- L4.3: gate de consentimento não verificado.

**L5 aplica**
- L5.1: 422, 409 com `code`, 404.
- L5.2: não verificado.
- L5.3: UUID no path.
- L5.4: salvar e concluir repetidos dão 409; `ack` não declarado.
- L5.5: tenant e posse declarados.
- L5.6: capability nova.
- L5.7: ver Minor do 422.

**L6 aplica**
- L6.1: horário do servidor.
- L6.2: idade de 5 a 100; fuso não dito.
- L6.3: expiração absoluta (`AthleteInvite.java:90`).

**L7 aplica**
- L7.1: falha do `/me` tratada; outra aba e offline não verificados.
- L7.2: ver Minor do guard.
- L7.3: não verificado.
- L7.4: sem decisão nova sobre biblioteca.

**L8**
- L8.1: termos definidos na origem.
- L8.2: tasks têm nível e comando; fixtures pouco detalhadas.
- L8.3: os CA testam efeito.
- L8.4: não verificado.
- L8.5: retomada e repetição cobertas.
- L8.6: Playwright com API simulada.
- L8.7: ver Minor da divergência.
- L8.8: V1 e V2 têm dono e prazo.

**L9**
- L9.1: sete lentes; a divisão em duas changes já foi feita.
- L9.2: a origem não está no código, está sequenciada.
- L9.3: número não informado.
- L9.4: sem limitação aceita subdimensionada.

## Decisões conferidas
- **Sustentam:** rascunho substituído inteiro e aceita nulos (`:228-244`); só a marca é exigida (`:292`); limites de peso e altura (`AtletaInputDto.java:23-32`); exclusão só limpa textos de lesão e não há checagem de `INATIVO` no onboarding; link guiado por `onboardingConcluido` (`UsuarioMeOutputDto.java:62-65`); o formulário já coleta o maior treino (`OnboardingRotinaStep.tsx:58`); estados do convite derivam de `sentAt`/`expiresAt`.
- **Não sustenta:** nenhuma premissa sobre o código. A lacuna M1 é de cobertura da trava.
- **Não conferidas:** o que depende da change de origem, ainda não implementada.

VEREDITO: NOT READY
