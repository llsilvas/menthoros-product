**Tamanho:** XS · **Trilha:** Fast
**Iniciativa:** nenhuma — correção de bug achado na validação em testes
**Gaps:** nenhum

# Perfil do atleta não quebra sem plano na semana

## Why

O backend omite `planoVigente` quando o atleta não tem plano na semana (`@JsonInclude(NON_NULL)` em
`AtletaPerfilCoachOutputDto`). O front comparava `plano !== null`, recebia `undefined` e a página de
perfil inteira caía em "Algo deu errado" (reproduzido em testes, 2027-01-01).

## What Changes

`useAthleteProfile` normaliza `planoVigente` ausente para `null`. Front, um arquivo e seu teste.

## Critérios de aceite

- Given um atleta sem plano na semana, When o treinador abre o perfil, Then a página carrega com
  "Nenhum plano gerado para esta semana".

## Métrica de sucesso

Nenhuma quebra de tela no perfil de atleta sem plano.

## Open Questions & Assumptions

- Premissa: a produção tem o mesmo erro (mesmo código em `main`); não reproduzido lá.
