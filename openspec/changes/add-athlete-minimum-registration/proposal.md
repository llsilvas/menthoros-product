**Tamanho:** M · **Trilha:** Full
**Iniciativa:** nenhuma — pedido do fundador a partir de um caso real de cadastro
**Gaps:** nenhum
**Decisões:** DEC-1, DEC-2, DEC-8, DEC-11, DEC-12, DEC-14 a DEC-19 (2026-12-27)

## Why

O treinador só consegue cadastrar um atleta preenchendo nome, nascimento, sexo, peso, altura, objetivo, nível,
dias e dia do treino longo (`AtletaDialog.tsx`, `validateForm`, front `98b594f`), e nada garante que o cadastro
está completo antes de o atleta receber treino.

## What Changes

1. **Cadastro mínimo.** O treinador cria o atleta com nome e e-mail.
2. **Cadastro pendente.** Atleta novo só recebe treino depois de completar o cadastro uma vez.
3. **Liberar para treino.** O treinador, com o cadastro completo, libera o atleta respondendo sobre lesão.
4. **Onboarding só do atleta.** O treinador deixa de preencher o onboarding.
5. **Visibilidade.** A carteira lista o que falta; a geração, inclusive em lote, diz o que falta.
6. **Atletas atuais** recebem só o aviso, sem bloqueio.

## Decisões do fundador

- **DEC-1:** o treinador cadastra com o que tem; nome e e-mail bastam, e o e-mail é obrigatório.
- **DEC-2:** sem valor provisório para objetivo ou dias.
- **DEC-8:** nível é só do treinador; não informado, começa como `INICIANTE`.
- **DEC-11:** o preenchimento pelo atleta é a change `add-athlete-self-completion`; as duas vão para produção na
  mesma promoção.
- **DEC-12:** atleta com cadastro pendente não recebe treino. Completo = objetivo, dias, nascimento, sexo, peso,
  altura, dia do treino longo entre os dias marcados, e onboarding concluído pelo atleta **ou** liberação pelo
  treinador.
- **DEC-14:** a regra vale para atletas criados depois do deploy; os atuais só são avisados.
- **DEC-15:** atleta sem relógio marca "Outro" no onboarding; a liberação pelo treinador não pergunta relógio.
- **DEC-16:** completou uma vez, nunca mais volta a ficar pendente.
- **DEC-17:** sem rascunho compartilhado: o onboarding é só do atleta; o treinador age pelo cadastro e por
  "Liberar para treino". Substitui o preenchimento do onboarding pelo treinador.
- **DEC-18:** a resposta sobre lesão é obrigatória no onboarding e na liberação.
- **DEC-19:** o convite pelo WhatsApp está estacionado.
- **DEC-21:** os onboardings começados pelo treinador e não concluídos são descartados no deploy.
- **DEC-20:** em objetivo e dias, a resposta do atleta prevalece sobre o que o treinador preencheu.

## Premissas conferidas (backend `d041b35`, front `98b594f`)

- `AtletaInputDto`: objetivo, nível, dias e `temLesao` são obrigatórios só no grupo `OnCreate`, acionado pelo
  `POST`; e-mail é opcional; `objetivo` tem `@Pattern` que recusa texto em branco.
- `createAtleta` é o único lugar que cria atleta a partir de entrada do usuário.
- Nos caminhos alcançáveis, `PlanoSemanal` novo só nasce em `PlanGenerationPersister`
  (`TreinoServiceImpl.gravarTreino` não tem chamador); inclusão manual, prova e ações do atleta atuam sobre
  plano existente. Com DEC-16, atleta pendente nunca teve plano.
- A geração vai pelo lote, inclusive para um atleta; `BatchPlanProcessor` troca a mensagem de regra por uma
  genérica e conta a recusa para o corte de três falhas seguidas.
- A temporada (`SeasonPlanServiceImpl.generate`) não cria treino.
- `Atleta.objetivo` é `nullable = false` na entidade; `V1` cria a coluna anulável, e a leitura do CPO diz que em
  produção ela é `NOT NULL` (não reconferida).
- `AtletaOutputDto.idade` é `int`.
- A conclusão do onboarding copia objetivo, nível, dias, volume e, na primeira vez sem lesão ativa, os campos de
  lesão, mesmo nulos; exige só a marca do relógio. A etapa "Saúde" é pulável.
- O único acesso do treinador ao onboarding é o botão do perfil (`CoachAthleteProfilePage.tsx:208`) e a rota
  `athletes/:atletaId/onboarding` (`App.tsx:131`); `POST .../onboarding` e `.../concluir` aceitam `ATLETA`,
  `TECNICO` e `ADMIN`.
- `Atleta.email` é único entre todas as assessorias, e a exclusão só inativa.

## Critérios de aceite

- **CA1:** criar só com nome e e-mail (`temLesao=false` no corpo) é aceito; objetivo e dias ficam vazios e o
  nível fica `INICIANTE`.
- **CA2:** `POST` sem e-mail responde 400; a edição não passa a exigir e-mail.
- **CA3:** a carteira mostra "Cadastro pendente" com o que falta.
- **CA4:** pendente não ganha plano semanal: a geração individual e em lote recusa listando o que falta, sem
  gravar plano nem treino.
- **CA5:** num lote com três ou mais pendentes e outros completos, os completos são gerados.
- **CA6:** com os sete campos preenchidos, o treinador libera respondendo sobre lesão e o atleta deixa de ser
  pendente; com campo faltando, a liberação responde 422 listando o que falta.
- **CA7:** com os sete campos preenchidos, a conclusão do onboarding pelo atleta o deixa de ser pendente; se os
  campos forem preenchidos depois da conclusão, a edição que completa o conjunto tem o mesmo efeito.
- **CA8:** quem deixou de ser pendente não volta a ser, mesmo que um campo seja apagado pela regra do dia longo.
- **CA9:** a liberação nunca remove uma lesão ativa.
- **CA10:** a conclusão de atleta pendente sem resposta sobre lesão responde 422; a tela não deixa pular
  "Saúde". A conclusão não apaga objetivo, dias, volume nem dados de lesão gravados.
- **CA15:** uma lesão informada na liberação é gravada mesmo que o atleta tenha deixado de ser pendente nesse
  meio-tempo.
- **CA16:** a conclusão do onboarding não altera o nível, e a tela do atleta não o pergunta.
- **CA17:** o treinador muda objetivo ou dias com o onboarding pela metade; o atleta conclui sem erro e a resposta
  dele é gravada.
- **CA19:** rascunho não concluído preenchido pelo treinador deixa de existir na migration; rascunho do atleta e
  onboarding concluído permanecem.
- **CA18:** a carteira não lista `onboarding` como faltante para atleta anterior à regra, e não mostra aviso para
  quem já completou.
- **CA11:** `TECNICO` e `ADMIN` recebem 403 ao salvar ou concluir onboarding.
- **CA12:** atleta anterior ao deploy com cadastro incompleto gera plano como hoje e aparece com aviso.
- **CA13:** carteira, perfil, `/atletas` e Home do treinador abrem com atleta mínimo; vazios aparecem como "—",
  idade não aparece como 0 e o cálculo de carga termina.
- **CA14:** o treinador salva um único campo de um atleta mínimo, e o `PUT` leva só esse campo e o nome.

## Non-goals

- Atleta preencher os dados físicos e ser levado ao onboarding (`add-athlete-self-completion`).
- Convite pelo WhatsApp; bloqueio da temporada; importação por CSV; limpar valor já preenchido.
- Substituto para o que só o onboarding do treinador coletava (volume semanal máximo, maior treino, restrições).

## Capabilities

- **Nova:** `athlete-minimum-registration`.

## Impact

Backend e front. Schema: `tb_atleta.objetivo` anulável, `requires_onboarding` e `registration_completed_at`. API:
`POST` de atleta, `pendingFields` na carteira, `POST /api/v1/atletas/{id}/release`, onboarding restrito ao atleta
na escrita, `idade` anulável.

## Métrica de sucesso

Tempo do treinador para cadastrar um atleta, antes e depois; atletas novos ainda pendentes 14 dias após o deploy.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Atleta novo fica sem treino esperando | Lista do que falta; o treinador completa e libera |
| Entre as duas entregas o atleta não preenche dados físicos | Sobem juntas (DEC-11) |
| Liberado pelo treinador não tem marca de relógio nem volume informado | Aceito: atletas atuais sem onboarding já geram plano |
| Temporada de atleta sem histórico fica sem base de volume informada pelo treinador | Aceito nesta change |
| E-mail já usado em outra assessoria impede o cadastro (409) | Aceito; change própria se ocorrer |
| Atletas atuais sem nascimento seguem com FC máxima estimada | Aceito; aviso na carteira |
