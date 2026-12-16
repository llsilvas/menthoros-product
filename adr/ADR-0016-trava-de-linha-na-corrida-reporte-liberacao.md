# ADR 0016 - Trava de linha em toda escrita da lesão, e sem texto livre em historicoLesoes

## Status
Aceito (revisado em 2026-12-16, segunda rodada do DoR de `add-injury-clearance-flow`)

## Data
2026-12-16

## Decisores
Founder (Leandro), no grilling da revisão Full de `add-injury-clearance-flow`

## Contexto

O reporte do atleta e a liberação do treinador escrevem o mesmo atleta. O `AtletaServiceImpl` lê, altera e
salva sem `@Version`, então um reporte gravado no mesmo instante de uma liberação pode ser sobrescrito, e o
atleta fica liberado sem o treinador saber. O design chegou a aceitar a corrida como atalho a revisar no
piloto. Como é dado de saúde, o custo de errar não compensa esperar o piloto.

Na revisão seguinte, três caminhos ficaram de fora da trava inicial:

- o sinal de liberação, a recusa e a ciência decidem sobre o mesmo pedido `PENDING`, e um pedido
  concorrente com a confirmação podia gravar `PENDING` depois do `CLEARED`;
- `updateAtleta` grava `temLesao` do DTO inteiro em toda edição, então um diálogo aberto antes do
  reporte também sobrescreve a lesão;
- `concluirOnboarding` copia `temLesao`, `descricaoLesao`, `dataUltimaLesao` e `historicoLesoes` do
  rascunho (`OnboardingServiceImpl`, leitura sem trava na linha 267), e a conclusão concorrente com
  um reporte apagava a lesão reportada.

Na mesma revisão apareceu uma segunda cópia do texto da lesão: `AtletaServiceImpl` copia a descrição
para `historicoLesoes`, e o `deleteAtleta` só inativa o atleta, então o texto identificável sobrevive
à anonimização de `tb_injury_event`. O rascunho `tb_perfil_onboarding_atleta` também guarda
`descricaoLesao` e `historicoLesoes`, e o `OnboardingMapper` devolve os dois na leitura.

## Opções consideradas

Para a corrida:
1. Aceitar o atalho e revisar no piloto.
2. `@Version` em `tb_atleta`, com repetição em conflito.
3. Trava de linha (`SELECT ... FOR UPDATE`) nos caminhos de reporte e de liberação.
4. Trava de linha em toda escrita que lê ou grava o estado da lesão: as cinco escritas do episódio
   (reporte, sinal, liberação, recusa, ciência), `updateAtleta` e `concluirOnboarding`.

Para a retenção do texto:
1. Anonimizar também `historicoLesoes` e o rascunho de onboarding.
2. Parar de copiar o texto livre para `historicoLesoes`.
3. Manter e registrar como dívida de LGPD.

## Decisão

Corrida: opção 4. A trava não afeta os demais escritores de `tb_atleta` (o que o `@Version` faria) e
cobre todos os caminhos que decidem sobre o mesmo estado: sem ela, a corrida só tinha sido fechada
para reporte x liberação e continuava aberta para sinal x liberação, `updateAtleta` com diálogo velho
e `concluirOnboarding`. `updateAtleta` lê com a trava em toda edição, não só na transição, porque o
payload traz `temLesao` inteiro. Na primeira conclusão do onboarding, o rascunho nunca vira
`temLesao` de `true` para `false`. A decisão de liberação sem pedido continua válida quando não há
`CLEARANCE_REQUESTED` no episódio; depois de uma recusa, o `POST /{id}/lesao/liberacao` responde
`409 SEM_PEDIDO_PENDENTE` (a decisão do card ficou velha) e o `PUT` do cadastro segue liberando.
Testes de concorrência cobrem os quatro pares: reporte x liberação, sinal x liberação, recusa x
liberação e `concluirOnboarding` x reporte.

Retenção: opção 2. `historicoLesoes` guarda só tipo e data. O texto livre fica em `tb_injury_event`,
que tem retenção e anonimização definidas; `deleteAtleta` (com `@Transactional`, que hoje falta)
anonimiza também `descricaoLesao` e `historicoLesoes` de `tb_atleta` e do rascunho
`tb_perfil_onboarding_atleta`.

## Consequências

### Positivas
- Um reporte não se perde sob liberação concorrente, nem sob conclusão de onboarding, nem sob edição
  de cadastro com diálogo velho.
- Há uma única cópia do texto livre com uma única regra de retenção; o rascunho também é limpo.

### Negativas / Trade-offs
- A trava serializa as escritas do mesmo atleta; o volume previsto é baixo.
- O histórico do atleta perde o texto livre; o treinador lê o texto no evento.
- `POST /{id}/lesao/liberacao` deixa de liberar depois de uma recusa do mesmo episódio; o treinador
  que quiser liberar usa o `PUT` do cadastro ou espera um novo pedido.
- `concluirOnboarding` não pode mais sobrescrever uma lesão ativa que o rascunho não conhece.

## Plano de revisão

Reavaliar se surgir outro escritor de `tb_atleta` que precise da mesma garantia, caso em que `@Version`
passa a valer a pena.

## Referências
- `openspec/changes/add-injury-clearance-flow/design.md` (D3, D5, D6, D7, D8).
- ADR-0015 (liberação assimétrica).
