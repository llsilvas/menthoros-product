---
seq: 22
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 1
reviewer: clean-code-reviewer
verdict: não informado
commit: 96df55b
date: 2026-12-28
---
# Design e manutenibilidade: backend, add-athlete-minimum-registration (d041b35...HEAD)

Raiz: `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-athlete-minimum-registration`
Java em `src/main/java/br/com/menthoros/backend/`. Revisão estática; testes não executados; código não alterado.

**Critical: nenhum.** O desenho geral está adequado: a regra de pendência concentrada em um componente, sem camada nova, e `CadastroPendenteException` distinta no batch se justifica.

## Important

### I1. O contrato de `OnboardingService.concluirOnboarding` descreve o comportamento que o diff removeu
`services/onboarding/OnboardingService.java:117-143` (também `:78`)
Princípio: comentário explica o porquê e não pode mentir; contrato de erro correto.
- `:117-122` e `:143`: prometem `DomainConflictException` (409) se o atleta foi editado depois do rascunho. A checagem saiu; a edição direta agora é mesclada campo a campo.
- `:124-132`: "débito conhecido" de check-then-act sem lock. A implementação já usa `lockRow` + `refresh`.
- `:137`: "7 campos migrados"; o nível deixou de ser migrado.
- `:78`: "coach-como-proxy" pode salvar rascunho; o controller agora só aceita ATLETA.
- Não documenta o novo erro: atleta pendente sem `temLesao` gera `DomainRuleViolationException` (422).

Cenário de custo: quem for mexer no fluxo confia na interface, conclui que edições do treinador são protegidas por 409 e sobrescreve dados, ou recria a checagem.

Refatoração: apagar os dois parágrafos e o `@throws DomainConflictException`; registrar em 3 linhas a regra atual ("resposta do atleta prevalece; não respondido não apaga; nível não é alterado; pendente exige temLesao").

### I2. `chamadorEhCoach` na escrita do onboarding virou parâmetro morto que desliga a checagem de posse
`controller/OnboardingController.java:64-65, 108-109`; `services/onboarding/OnboardingService.java:90, 147`; `services/onboarding/impl/OnboardingServiceImpl.java:208-213, 274-279`; `mapper/OnboardingMapper.java:20`
Princípio: código morto; argumento booleano; fail fast.
Os únicos chamadores de produção passam `false` literal em `salvarRascunho`, `concluirOnboarding` e `toDraftInput`. O ramo `true` continua vivo e pula `validarPosseOuCoach` (`OnboardingServiceImpl.java:400-403`): um chamador futuro que passe `true` reabre a escrita pelo treinador que esta change fechou. Os testes ainda exercitam as escritas com `true` (`OnboardingServiceTest.java:492, 511, 546, 565, 594-616, 750`), ou seja, um caminho que a produção não tem.

Refatoração: remover o parâmetro de `salvarRascunho` e `concluirOnboarding` e validar a posse sempre; remover o parâmetro de `toDraftInput` (passar `false` dentro do mapper, ou retirar o campo de `OnboardingDraftInput`). Manter o parâmetro nas leituras, onde o coach ainda existe, e manter a coluna `preenchido_por_coach`, que linhas concluídas ainda usam no score. Nos testes, mockar `resolverAtletaIdAtual`.

## Minor

### M1. Campos faltantes como strings repetidas em duas listas
`services/helper/CadastroAtletaService.java:27-38, 62-74, 82, 91`; `dto/output/CoachAtletaResumoDto.java:61`
Princípio: magic strings; DRY onde a divergência causa bug.
Os identificadores são escritos em `camposFaltantes` e de novo como chaves de `ROTULOS`, preenchido em bloco `static`. Um campo novo (ou erro de digitação) sem rótulo produz "Cadastro pendente: falta null." para o treinador, sem erro de compilação.
Refatoração: `enum CampoCadastro { OBJETIVO("objetivo", "objetivo"), ... }` com `chave` e `rotulo`; `camposFaltantes` devolve `List<CampoCadastro>`, o DTO recebe as `chave`s (contrato JSON inalterado) e a formatação das duas mensagens vira um método só.

### M2. Invariante "dia do treino longo pertence aos dias disponíveis" em três lugares
`services/impl/AtletaServiceImpl.java:161-164`; `services/onboarding/impl/OnboardingServiceImpl.java:312-315`; `services/helper/CadastroAtletaService.java:71`
Princípio: feature envy; DRY de invariante de entidade. O diff criou a segunda cópia da limpeza.
Refatoração: `Atleta.descartarDiaLongoForaDaDisponibilidade()` chamado pelos dois services; sem classe nova.

### M3. Regra de "registrar lesão pelo treinador" montada no `AtletaServiceImpl`
`services/impl/AtletaServiceImpl.java:191-198`; `services/InjuryClearanceService.java:65-70`
Princípio: coesão. O `AtletaServiceImpl` decide quando cancelar o pedido de liberação e muta os campos de lesão; a mesma transição ("lesão de novo cancela o pedido aberto") já existe dentro de `InjuryClearanceServiceImpl.report`. O método novo na interface só existe para expor esse passo.
Refatoração: trocar `cancelarPedidoDeLiberacao` por `registrarLesaoPeloTreinador(atleta, descricao)` (cancela o pedido se já lesionado e grava `temLesao`/descrição), `MANDATORY` como hoje. Pode esperar o próximo toque no fluxo de lesão.

## Avaliado e não apontado
- `encerrarSePronto(atleta, boolean)` e os três pontos que precisam chamá-lo: com três chamadores, todos cobertos, evento de domínio ou listener JPA seria indireção a mais.
- Métodos estáticos e de instância misturados em `CadastroAtletaService`: os estáticos são puros e testáveis.
- As checagens de dias e objetivo mantidas em `PlanGenerationContextLoader` continuam necessárias para atletas anteriores à regra.
