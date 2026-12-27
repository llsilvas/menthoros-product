# add-athlete-self-completion — RASCUNHO, não pronto para implementar

Separado de `add-athlete-minimum-registration` em 2026-12-27. **Depende dele.** O que abaixo trata de cadastro
pelo treinador (contrato do `POST`, banco, pendência na carteira, bloqueio de geração, diálogo) passou para a
change de origem e deve ser removido daqui no refinamento.

**Origem:** add-athlete-minimum-registration

## Pontos abertos do DoR (rodada 2), a resolver no refinamento

- Treinador e atleta compartilham o rascunho sem controle de concorrência.
- Base nova sobre respostas antigas permite desfazer edição do treinador sem conflito.
- Rollback só do front deixa o atleta mínimo preso no onboarding.
- A exclusão lógica não limpa os campos novos do rascunho.
- Peso, altura e nascimento sem validação no onboarding.
- Divergência não é limpa quando o treinador corrige pelo proxy.
- Métrica mistura conclusão do atleta com preenchimento do treinador.
- Forma JSON dos enums novos indefinida.

---

**Tamanho:** L · **Trilha:** Full
**Iniciativa:** nenhuma — pedido do fundador a partir de um caso real de cadastro
**Gaps:** nenhum
**Decisões:** DEC-1 a DEC-9, decisões do fundador de 2026-12-27 (ver "Decisões do fundador")
**Evidências:** handoffs `HND-cadastro-minimo-atleta-20261227`, `HND-revisao-cadastro-minimo-20261227` e
`HND-adendo-cadastro-minimo-premissas-20261227`,
`HND-adendo-cadastro-minimo-nivel-20261227` (`menthoros-brain/10-Product/Engineering Handoffs/sem-iniciativa/`); EV-20261227-540, EV-20261227-541; atende o GAP-192, não declarado acima porque nenhuma iniciativa do G5 o cobre

**Depende de:** `fix-athlete-update-preserves-fields`, mergeada em 2026-12-27 (backend #306, front #270). Referências
de linha abaixo são anteriores ao merge; o estado atual é backend `d041b35`, front `98b594f`.

## Why

O treinador só consegue cadastrar um atleta com nome, nascimento, sexo, peso, altura, objetivo, nível,
dias e dia do treino longo (`AtletaDialog.tsx:125-136@c9cdb30`). Parte disso só o atleta sabe. O
contrato já não exige peso, altura, nascimento, sexo, dia longo nem e-mail
(`AtletaInputDto.java:16-64@7ab7b6fa`), e não há lugar em que o atleta complete o que falta: o
onboarding não coleta os dados físicos e o perfil do atleta não os edita.

## What Changes

1. **Cadastro mínimo.** O treinador cria o atleta com nome e e-mail. O resto é opcional.
2. **Pendência visível.** Enquanto faltar objetivo ou dias, a carteira marca "cadastro pendente"
   e lista o que falta.
3. **O atleta completa.** Ao entrar, o atleta pendente é levado ao onboarding, que passa a mostrar o que
   o treinador já preencheu, deixa de perguntar o nível e passa a coletar peso, altura, nascimento, sexo e dia do treino longo.
4. **Sem sobrescrita silenciosa.** Edição do treinador durante o preenchimento é informada ao atleta.
5. **Nível é do treinador.** Começa como iniciante se ele não escolher; o atleta não o vê nem informa. O
   treinador recebe como apoio o maior treino recente informado pelo atleta.
6. **Sem valor inventado para objetivo e dias.** Geração de plano recusada com a lista do que falta.

## Decisões do fundador (2026-12-27)

- **DEC-1:** o treinador cadastra com o que tem e o atleta completa; nome e e-mail são os únicos
  obrigatórios no cadastro mínimo; o resto fica pendente e visível.
- **DEC-2:** não usar valor provisório para objetivo, nível ou dias, e manter a geração de plano
  bloqueada até o atleta completar.

Respostas do fundador às perguntas abertas, mesma data, na sessão de elaboração da spec:

- **DEC-3:** se o atleta informar diferente do treinador ao completar, no **nível** vale o do treinador;
  em **objetivo e dias**, o do atleta. O treinador vê o que divergiu.
- **DEC-4:** data de nascimento e dia do treino longo são obrigatórios para concluir; peso e altura,
  opcionais.
- **DEC-5:** a carteira mostra o estado do convite junto da pendência, nesta change.

Depois do adendo de premissas, mesma data:

- **DEC-6:** o nível do treinador prevalece **sempre**, inclusive quando o atleta conclui o onboarding de
  novo: o atleta não tem conhecimento suficiente e pode superestimar. Ele só preenche o nível vazio.
- **DEC-7:** o aviso de divergência só some quando o treinador muda objetivo, nível ou dias, ou confirma
  que viu. (Com a DEC-8 o nível não diverge: lê-se objetivo ou dias.)

Revisão do nível, mesma data (substitui o que DEC-2, DEC-3 e DEC-6 diziam sobre **nível**):

- **DEC-8:** o nível aparece só para o treinador; não informado, começa como `INICIANTE`.
- **DEC-9:** o maior treino recente informado no onboarding é mostrado ao treinador como apoio para
  definir o nível.

`temLesao` continua obrigatório na API: o formulário envia a resposta da caixa "Possui lesão"
(desmarcada = não), como hoje. É a guarda contra liberar lesão por omissão, não um dado novo.

Depois do DoR, mesma data:

- **DEC-10:** o atleta não refaz um onboarding concluído; depois de concluir, só o treinador edita. Substitui a
  parte "inclusive quando o atleta conclui de novo" da DEC-6.

## Fatos conferidos no HEAD (backend `7ab7b6fa`, front `c9cdb30`)

Reconferido para o adendo em backend `7ab7b6fa` e front `1a94eda` (o front só mudou em telas do
treinador): `PUT` de atleta é só `TECNICO`/`ADMIN` (`AtletaController.java:61-62`); o perfil do atleta não
edita dados (`AthleteProfilePage.tsx:21-50`); o único link para `/athlete/onboarding` é o banner que não
aparece; `salvarRascunho` e `concluirOnboarding` não travam por `status`
(`OnboardingServiceImpl.java:206-247,266-344`), então quem abrir a URL ainda salva e conclui de novo, com
cópia de objetivo, nível e dias (`:305-311`).

O handoff se sustenta nos fatos sobre modal, contrato, geração de plano, rotas e passos do onboarding.
Correções e achados que mudam o desenho:

| Fato | Evidência | Efeito |
|---|---|---|
| Em produção, `objetivo` e `nivel_experiencia` são `NOT NULL` sem default; as migrations (`V1:26`, `V45:25`) não reproduzem o schema real | `information_schema.columns`, leitura do CPO em 2026-12-27 (não reconferida aqui); `Atleta.java:59,63` | `DROP NOT NULL` em `objetivo` é necessário; o nível nunca fica nulo (DEC-8) |
| A conclusão do onboarding exige **só** a marca do relógio; objetivo, nível e dias são copiados mesmo nulos, por cima do atleta | `OnboardingServiceImpl.java:292-312` | Servidor passa a exigir objetivo e dias, não grava nulo e ignora o nível do atleta |
| O 409 de conflito compara `Atleta.updatedAt` com o **último** salvamento do rascunho, e o rascunho é salvo a cada passo: edição feita entre dois passos é sobrescrita sem aviso. Qualquer gravação em `Atleta` também dispara o 409 | `OnboardingServiceImpl.java:296-303`; `AthleteOnboardingPage.tsx:118-137` | A6 não está atendido hoje |
| A tela mostra o 409 como erro genérico | `AthleteOnboardingPage.tsx:139-147` | Tela de conflito |
| O banner "Complete seu perfil" depende de `Usuario.onboardingConcluido`, que é o wizard do treinador: nasce `true` e só o signup de coach grava `false`. O atleta convidado não o vê; não há redirecionamento | `AthleteHomePage.tsx:81,222`; `Usuario.java:127-129`; `CoachSignupServiceImpl.java:434`; `LoginPage.tsx:19` | A2 precisa de sinal próprio |
| Atleta sem nível quebraria o cálculo de carga (`switch` em enum nulo) se tiver atividade | `TsbDiaPersister.java:401,419` | Sem efeito com DEC-8 |
| A tela legada `/atletas` grava `INICIANTE` ao editar atleta sem nível | `useCrud.ts:77` | Coerente com DEC-8; o fallback sai junto com a mesclagem |
| O perfil do atleta não é só stub: tem conexão de relógio, privacidade e sair | `AthleteProfilePage.tsx:35-47` | Nenhum; dados pessoais seguem sem edição ali |

Quem é afetado: treinador (`TECNICO`/`ADMIN`) por `/coach/athletes` e `POST /api/v1/atletas`
(`AtletaController.java:42-43`); `ADMIN` também por `/atletas`, mesmo diálogo (`App.tsx:105-112`,
`AtletasList.tsx:520`); atleta (`ATLETA`) por `/athlete/*` (`App.tsx:142-165`).

## Critérios de aceite

- **CA1 (A1):** Dado um treinador, quando cria um atleta informando só nome e e-mail, enviando o formulário a caixa de
  lesão desmarcada (`temLesao=false`), então o cadastro é
  aceito, o atleta aparece na carteira marcado como "cadastro pendente" com objetivo e dias
  listados, nenhum desses dois campos é gravado e o nível fica `INICIANTE`.
- **CA2 (A2):** Dado um atleta pendente, quando o treinador envia o convite e o atleta aceita e entra,
  então ele é levado a completar o cadastro, e Hoje, Plano e Treino de hoje redirecionam para lá
  enquanto a pendência existir.
- **CA3 (A3):** Dado um atleta pendente, quando informa objetivo, dias, relógio, peso, altura,
  nascimento, sexo e dia do treino longo e conclui, então o perfil do atleta guarda cada valor.
  A tela não pergunta nem mostra o nível, e o nível gravado não muda.
  Sem nascimento ou dia do treino longo (entre os dias marcados), a conclusão é recusada (DEC-4).
- **CA4 (A4):** Dado um atleta sem objetivo ou dias, quando o treinador tenta gerar plano, então
  a geração é recusada com mensagem que lista **todos** os que faltam, e nenhum campo é preenchido.
- **CA5 (A5):** Dado um atleta pendente, quando os dois campos são preenchidos pelo treinador (edição) ou
  pelo atleta (conclusão), então a pendência some da carteira sem ação extra. O treinador continua
  editando os dados depois.
- **CA6 (A6):** Dado um rascunho iniciado, quando o treinador altera um dado que a conclusão gravaria,
  antes ou depois de outros passos salvos, e o atleta conclui, então nada é sobrescrito, o conflito é
  informado com o valor atual e o rascunho é mantido.
- **CA7 (A7):** Dado um atleta só com nome e e-mail, quando carteira, perfil (treinador), `/atletas`,
  Home, Plano e onboarding são abertos, então os dados vazios aparecem como "não informado" (ou "—") e
  nenhuma tela ou cálculo de carga falha. Home e Plano são conferidos com um atleta com objetivo e dias e
  sem dados físicos, porque o pendente é redirecionado (CA2).

- **CA8 (DEC-3, DEC-7):** Dado um atleta com objetivo ou dias já gravados pelo treinador, quando o próprio atleta conclui o
  onboarding pela primeira vez informando valores diferentes, então valem os do atleta e o perfil para o treinador mostra
  cada divergência. Ao alterar objetivo ou dias, o treinador remove só o aviso do campo alterado; ao
  confirmar que viu, remove todos.
- **CA11 (DEC-10):** Dado um atleta com onboarding concluído e sem pendência, quando ele abre
  `/athlete/onboarding` ou envia rascunho ou conclusão, então é levado à Home e a API responde 409
  `ONBOARDING_ALREADY_COMPLETED`, sem gravar nada. O treinador como proxy não é afetado.
- **CA10 (DEC-8, DEC-9):** Dado um atleta que informou o maior treino recente, quando o treinador abre o
  perfil, então vê a distância junto do nível; sem resposta, vê "não informado".
- **CA9 (DEC-5):** Dado um atleta pendente, quando o treinador abre a carteira, então vê um entre: não
  convidado, aguardando aceite, convite expirado ou aguardando preenchimento.

## Non-goals

- "Copiar convite para WhatsApp" e pendência na Inbox após 48h.
- Valores provisórios para objetivo e dias; fórmula de aderência; plano para cadastro incompleto.
- Edição de dados pessoais na tela de perfil do atleta; onboarding do treinador.
- Consertar o banner de onboarding para atleta que não está pendente.
- Segundo nível de pendência ("incompleto": peso, altura, nascimento, sexo) — aberto abaixo.

## Capabilities

- **Nova:** `athlete-minimum-registration`.

## Impact

- **Repos:** backend e front.
- **API:** o onboarding do atleta concluído passa a ser recusado; `POST /api/v1/atletas` passa a exigir e-mail e deixa de exigir objetivo, nível (padrão `INICIANTE`) e dias;
  a preservação no `PUT` vem da change de que esta depende; carteira ganha `pendingFields`;
  `/users/me` ganha `registrationPending`; onboarding ganha campos, um `GET` de dados atuais e um `code` no 409.
- **Schema:** `tb_atleta.objetivo` aceita nulo; `nivel_experiencia` segue obrigatório; colunas novas em
  `tb_perfil_onboarding_atleta` (incluindo as divergências) e duas de medição em `tb_atleta`.
- **Outras changes:** `import-atletas-csv` (ativa) reutiliza as validações de criação; quem implementar
  depois herda o contrato novo.

## Métrica de sucesso

- Fração dos atletas criados com cadastro mínimo que concluem o cadastro em 48h, também contada a partir
  do envio do convite. Sem linha de base.
- Tempo do treinador para cadastrar um atleta, cronometrado antes do deploy e depois.

Compass: Enabler — menos formulário para o treinador, dado de quem sabe, leitura fiel do planejável.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Atletas ficam pendentes e ninguém cobra (cobrança ficou fora) | Pendência na carteira; medir as 48h; change própria se preciso |
| Sem data de nascimento, as zonas de FC caem em FC máxima 180 (`Atleta.java:234-238`), valor não informado pelo atleta. Já é possível hoje pela API | Risco aceito nesta change (Q7, decisão adiada); disclosure de zona estimada é a change `fix-zone-estimated-disclosure` |
| Sem dia do treino longo, o prompt usa `SABADO` mesmo que não esteja nos dias (`PlanoTreinoPromptBuilder.java:470-471`) | Risco aceito nesta change (Q7, decisão adiada) |
| Plano degradado sem o treinador perceber: atleta pula os dados físicos e a pendência some | Q4 e Q7 |
| Experiente fica como iniciante porque o treinador não revisou o padrão: plano abaixo do nível | Campo já preenchido no diálogo, visível; maior treino recente no perfil; o treinador aprova o plano |
| E-mail é único entre todas as assessorias; duplicado vira 409 genérico | Fora de escopo; agora o e-mail é obrigatório, então aparece mais |

## Open Questions & Assumptions

Quem responde entre parênteses. A coluna "premissa" é o que o `design.md` assume até a resposta.

| # | Pergunta | Premissa de trabalho |
|---|---|---|
| Q3 | WhatsApp e Inbox 48h entram em change própria? (fundador) | Sim, fora desta |
| Q4 | A carteira mostra também o nível "incompleto" (físicos)? (fundador) | Só o que bloqueia o plano |
| Q5 | O cadastro mínimo vale na tela legada `/atletas`? (fundador) | Sim, mesmo componente e endpoint |
| Q6 | A documentação de peso e altura acompanha o contrato? (engenharia) | Sim, no mesmo PR |
| Q7 | Se o treinador preencher objetivo e dias, o atleta não é redirecionado e nascimento e dia longo podem nunca ser coletados. É esta change que cria a condição: hoje a tela exige os dois (fundador) | **Decisão adiada** (aceita pelo fundador em 2026-12-27): nesta change não redireciona; V4 conta esses atletas. A DEC-9 só tem dado para quem passa pelo onboarding: aqui o treinador vê "não informado", e na criação o valor ainda não existe |
| Q9 | Que taxa de conclusão em 48h abre a change de cobrança? (fundador) | Não definida |

**Premissas sobre as decisões:** o treinador preenchendo o onboarding como proxy continua vendo e
gravando o nível. O maior treino recente segue opcional para o atleta. A revisão de produto (veredito
Refine) originou as DEC-3 a DEC-5.

**Hipótese (do handoff, não verificada):** o cadastro completo de hoje vem da trava do modal, não de os
dados chegarem sozinhos. Aberto o cadastro mínimo, haverá pendentes.

**Contexto de produção (handoff, leitura de 2026-12-27, não reconferida):** 10 atletas ativos, todos com
os dados físicos, objetivo, nível e dias; 1 sem e-mail; 4 onboardings `COMPLETO`, 0 `RASCUNHO`.
