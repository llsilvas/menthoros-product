# ADR 0016 - Trava de linha em toda escrita da lesão, e sem texto livre em historicoLesoes

## Status
Aceito (revisado em 2026-12-16, quinta rodada do DoR de `add-injury-clearance-flow`)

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

Na quarta rodada do DoR, a varredura de `atletaRepository.save` em `src/main/java` achou mais dois
escritores fora da trava: o aceite de convite (`AthleteInviteServiceImpl`, faz `setUsuario` e `save`)
e o vínculo de usuário no primeiro acesso (`UsuarioSyncServiceImpl`, mesmo padrão). Como `Atleta` não
tem `@DynamicUpdate`, os dois regravam a linha inteira, e um reporte entre a leitura e o `save` seria
sobrescrito com o `temLesao` antigo. Também ficou explícito que a anonimização do ledger de LLM
(`LlmCallLedgerWriter.anonimizarRespostasDoAtleta`) roda em `REQUIRES_NEW`, então o `@Transactional`
do `deleteAtleta` não a cobre.

Na quinta rodada, dois ajustes: (a) travar o vínculo de usuário em toda requisição de `ATLETA`
seria regressão do incidente de pool de 2026-09-04 (o `SELECT` ali é sem lock de propósito,
`UsuarioSyncServiceImpl:124-127`), então a trava do vínculo fica restrita ao primeiro acesso, quando
`atleta.getUsuario() == null`, com releitura travada e reconferência; (b) `LlmCallLedger` nunca
lança (captura toda exceção, loga e ignora) e o writer é `REQUIRES_NEW`, então falha no ledger não
reverte o `deleteAtleta` — ela é logada e ignorada, e o atleta fica `INATIVO` com `response_json`
possivelmente não anulado até uma nova chamada.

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

Os outros escritores de `tb_atleta` regravam a linha inteira e precisam de proteção: o aceite de
convite trava na releitura, por `findByIdAndTenantIdForUpdate`, dentro do `transactionTemplate` que
já tem — depois do claim e das chamadas ao Keycloak; o vínculo de usuário no primeiro acesso lê sem
trava (roda em toda requisição de `ATLETA`; travar ali prenderia conexão) e só faz
trava a linha (`lockRow`) e relê com `refresh`, nessa ordem, conferindo que o usuário ainda é nulo, quando o atleta não tem usuário (a entidade já está no contexto; consulta com lock devolveria a instância velha, e o `refresh` com `PESSIMISTIC_WRITE` leria antes de travar, ver a correção no fim). Atleta já vinculado não toma lock. A varredura fecha em seis chamadas de
`atletaRepository.save`: `createAtleta` (insert), `updateAtleta`, `deleteAtleta` (só `ativo`),
`concluirOnboarding`, o aceite e o vínculo. As duas atualizações em massa de `ativo` escrevem só
`ativo` e ficam fora. `@DynamicUpdate` segue fora porque mudaria todo `save` de `Atleta`.

Retenção: opção 2. `historicoLesoes` guarda só tipo e data. O texto livre fica em `tb_injury_event`,
que tem retenção e anonimização definidas; `deleteAtleta` (com `@Transactional`, que hoje falta)
anonimiza também `descricaoLesao` e `historicoLesoes` de `tb_atleta` e do rascunho
`tb_perfil_onboarding_atleta`. Essa garantia cobre as três tabelas; a anonimização do ledger
(`LlmCallLedgerWriter.anonimizarRespostasDoAtleta`, `REQUIRES_NEW`) fica fora dela, roda por último,
nunca lança (captura, loga e ignora) e é idempotente dos dois lados (`responseJson is not null`, e
`deleteAtleta` pode rodar de novo): uma falha no ledger fica no log e não desfaz as três escritas nem
o encerramento do contrato; o atleta fica `INATIVO` com `response_json` possivelmente não anulado, e
a chamada seguinte conclui o que faltou. Retry automático fica para outra change. A ordem no
`deleteAtleta` é escritas → contrato (`AthleteContractService.end` é `REQUIRED` e junta a transação)
→ ledger por último.

## Consequências

### Positivas
- Um reporte não se perde sob liberação concorrente, nem sob conclusão de onboarding, nem sob edição
  de cadastro com diálogo velho, nem sob aceite de convite ou vínculo de usuário no primeiro acesso.
- Há uma única cópia do texto livre com uma única regra de retenção; o rascunho também é limpo.

### Negativas / Trade-offs
- A trava serializa as escritas do mesmo atleta; o volume previsto é baixo.
- O histórico do atleta perde o texto livre; o treinador lê o texto no evento.
- `POST /{id}/lesao/liberacao` deixa de liberar depois de uma recusa do mesmo episódio; o treinador
  que quiser liberar usa o `PUT` do cadastro ou espera um novo pedido.
- `concluirOnboarding` não pode mais sobrescrever uma lesão ativa que o rascunho não conhece.
- A anonimização do ledger não é atômica com o `deleteAtleta`, porque o writer usa `REQUIRES_NEW` e
  nunca lança; a falha fica no log (log-only nesta change, retry em outra) e a idempotência dos dois
  lados cobre a repetição.

## Plano de revisão

A varredura de escritores de `tb_atleta` foi refeita na quarta rodada do DoR e ajustada na quinta
(seis chamadas de `save`: as do episódio, `updateAtleta` e `concluirOnboarding` na trava; o aceite
travando na releitura; o vínculo travando só no primeiro acesso; `deleteAtleta` e as atualizações em
massa escrevendo só `ativo`). Reavaliar se surgir um escritor novo, caso em que `@Version` passa a
valer a pena.

## Referências
- `openspec/changes/add-injury-clearance-flow/design.md` (D3, D5, D6, D7, D8).
- ADR-0015 (liberação assimétrica).

## Correção de 16/12/2026 (implementação, task 2.5)

Onde este ADR e o design dizem `entityManager.refresh(atleta, PESSIMISTIC_WRITE)`, o mecanismo correto é
`AtletaRepository.lockRow(id, tenantId)` (`SELECT id ... FOR NO KEY UPDATE`, sem carregar nada) seguido de
`entityManager.refresh(atleta)`. No `Atleta` o Hibernate, ao receber um modo de lock no refresh, lê primeiro
a entidade com JOIN e trava depois em outro SELECT (follow-on locking, aviso `HHH000444`): o commit
concorrente que a trava esperou não aparecia no estado relido, e o `save` apagava o reporte. O teste de duas
transações com a segunda bloqueada (`InjuryClearanceConcurrencyIT.vinculoDeUsuario`) reproduziu o defeito.
A decisão (trava de linha, sem `@Version`, sem `@DynamicUpdate`) não muda; só o jeito de relê-la.
