# Design — fix-athlete-update-preserves-fields

## D1. Ausente preserva

`updateEntity` passa a ignorar nulos
(`@BeanMapping(nullValuePropertyMappingStrategy = NullValuePropertyMappingStrategy.IGNORE)`).
Valor vazio explícito (`""`) continua sendo gravado como hoje.

A obrigatoriedade de `objetivo`, `nivelExperiencia`, `diasDisponiveis` e `temLesao` em `AtletaInputDto`
passa a valer só na criação (grupo de validação). No `PUT`, quando presentes, mantêm as demais validações;
conjunto de dias vazio e `objetivo` em branco continuam recusados (o `@NotBlank` vira, no `PUT`, uma
validação que aceita ausência e recusa branco). Sai a guarda `temLesao == null` de `updateAtleta`: a ausência
preserva, que é o que a guarda protegia.

`InjuryClearanceRule` (`:43-52`) limpa a descrição de atleta sem lesão ativa. `updateAtleta` passa a
chamá-la só quando o payload traz `temLesao` ou `descricaoLesao`; sem os dois, nada de lesão muda.

## D2. Dia longo

Depois do mapeamento, se o `PUT` trouxe `diasDisponiveis` e o dia longo resultante está fora deles, ele é
limpo.

## D3. Front

Na edição, o diálogo compara com o estado inicial do formulário (`getInitialFormData`), com os dias como
conjunto, e envia só o alterado, mais `nome`. O tipo do cliente (`AtletasService.ts:38`) passa a aceitar
payload parcial. `temLesao` só
vai se a caixa mudou; marcar lesão envia também a descrição. `CoachAthletesPage.tsx:278` e
`useCrud.ts:66-81` deixam de mesclar com o atleta carregado. A criação não muda.
