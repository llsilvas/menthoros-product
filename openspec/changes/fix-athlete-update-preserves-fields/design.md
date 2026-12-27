# Design — fix-athlete-update-preserves-fields

## D1. Ausente preserva

`updateEntity` passa a ignorar nulos
(`@BeanMapping(nullValuePropertyMappingStrategy = NullValuePropertyMappingStrategy.IGNORE)`).
Valor vazio explícito (`""`) continua sendo gravado como hoje.

A obrigatoriedade de `objetivo`, `nivelExperiencia`, `diasDisponiveis` e `temLesao` em `AtletaInputDto`
passa a valer só na criação (grupo de validação). No `PUT`, quando presentes, mantêm as demais validações;
conjunto de dias vazio continua recusado. Sai a guarda `temLesao == null` de `updateAtleta`: a ausência
preserva, que é o que a guarda protegia.

## D2. Dia longo

Depois do mapeamento, se o `PUT` trouxe `diasDisponiveis` e o dia longo resultante está fora deles, ele é
limpo.

## D3. Front

Na edição, o diálogo compara com os valores carregados e envia só o alterado, mais `nome`. `temLesao` só
vai se a caixa mudou; marcar lesão envia também a descrição. `CoachAthletesPage.tsx:278` e
`useCrud.ts:66-81` deixam de mesclar com o atleta carregado. A criação não muda.
