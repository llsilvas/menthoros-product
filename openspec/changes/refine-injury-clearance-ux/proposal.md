**Tamanho:** M · **Trilha:** Full

> **Origem:** `add-injury-clearance-flow` (fatia B, separada em 16/12 na revisão Full + grilling com
> o fundador). Entra na fila **só depois** que o piloto da fatia A mostrar uso. Card já criado no
> Kanban (brain, commit `ac5df7e`, ainda sem push). Falta design, product review, pre-mortem e DoR:
> os dois últimos rodam depois da A, não agora.

# refine-injury-clearance-ux — telas e leituras do atleta depois do piloto

**Design:** o canvas "Liberação de lesão — sinal do atleta, aprovação do coach" (versão
`1797378618-ad97`) já cobre a tela de liberação, a escala de 4 níveis e a tela de espera; esta
fatia segue o canvas, com as divergências registradas na fatia A.

## Why

A fatia A colocou o fluxo de pé no lado seguro: o atleta reporta a lesão e sinaliza melhora, o
treinador decide, a fila de atenção e a trilha de eventos existem. O que ficou de fora é o que o
atleta lê e o que o treinador usa para decidir com calma. Sem isso:

- o atleta não vê o que respondeu nem a decisão do treinador (a observação fica só em
  `tb_injury_event`);
- a dor do dia continua no controle 0–10, e o check-in inline colapsa a dor em 3 níveis;
- o treinador decide no card do Inbox, sem o histórico de dor por semana nem a confirmação em
  dois passos;
- o perfil do atleta não mostra a lesão em formato de leitura.

Estrela-guia: o atleta entende em uma tela o que avisou e o que foi decidido; o treinador decide
olhando o histórico de dor das últimas 4 semanas, sem sair do Inbox.

## What Changes

1. **Escala de dor em 4 níveis com carinhas (D10) e preservação da dor no check-in.** Com lesão
   ativa, o check-in troca o controle 0–10 por quatro botões (Sem dor, Leve, Moderada, Forte) que
   gravam 0 / 2 / 5 / 8 em `doresMusculares`; sem campo, enum nem validação nova no backend. Cada
   botão leva rosto em contorno (SVG inline, `aria-hidden`) e cor do verde ao vermelho (Sem dor
   `#10B981`, Leve `#E8C547`, Moderada `#F59E0B`, Forte `#EF4444`), com rótulo em texto e estado
   em `aria-pressed`. A regra do inline da Home (não reenviar campo não editado) é estendida para
   os quatro níveis: o campo que o atleta não tocou vai com o valor já salvo.
2. **Tela de espera em 3 passos** (design "Atleta · aguardando o coach"): o que o atleta avisou
   (tipo e data do sinal), a revisão do histórico de dor como "aguardando" e a liberação da volta
   aos treinos; abaixo, "Nada muda no seu plano até o treinador confirmar" e o botão vermelho
   "A dor voltou". O estado vem do item 4.
3. **Resultado da decisão no check-in**: "o treinador manteve a recuperação" / "o treinador
   liberou" e a observação do treinador no bloco do check-in, texto neutro e sem conselho
   clínico. Fechado em 16/12: o aviso fica visível só até o próximo check-in que o atleta
   salvar; a leitura durável é o bloco do perfil (item 7).
4. **`GET /api/v1/atletas/me/lesao`** (`ATLETA`): `temLesao`, `descricaoLesao` e o último
   `CLEARANCE_REQUESTED` (tipo, `status`, data do pedido, data e observação da decisão). A
   observação vem do primeiro `CLEARED` ou `CLEARANCE_DECLINED` posterior ao pedido; `CANCELLED`
   não tem observação. É o que as telas dos itens 2 e 3 leem.
5. **Canal da observação de decisão sem pedido.** A fatia A grava a observação do `CLEARED` mesmo
   quando o treinador liberou sem pedido do atleta, mas o atleta não tem onde lê-la. Esta fatia
   define o canal (campo/rota no `GET /me/lesao` e o bloco no check-in), incluindo o caso de
   decisão sem pedido.
6. **Tela "Liberação de lesão" (treinador)** e **`GET /api/v1/atletas/{id}/lesao/liberacao`**
   (`TECNICO`/`ADMIN`, sem `@RequireTenant`): pedido pendente (ou nulo), `descricaoLesao`, "desde
   quando" (data do primeiro `REPORTED` do episódio), os três números da evidência e `semanas`:
   as 4 semanas de segunda a domingo que terminam na semana atual, cada uma com início, número de
   check-ins, número de check-ins com dor e maior dor (`SEM_DOR`/`LEVE`/`MODERADA`/`FORTE`; nulo
   sem check-in). A tela traz "Sinal do atleta", "Histórico de dor · últimas 4 semanas" e "Sua
   decisão" (efeito de liberar em texto fixo, "Ajustar temporada", observação, "Manter restrição",
   "Liberar…" com confirmação em dois passos). Sem volume/longão editáveis e sem reancorar. Sem
   lesão ativa → `409 SEM_LESAO_ATIVA`.
7. **Bloco de lesão no perfil do atleta** (decidido 16/12: é o perfil no app dele,
   `/athlete/profile`): um bloco de leitura na página de perfil, não uma aba (a página é
   placeholder "Em construção" e o app do atleta não tem shell de abas); o gesto de reportar
   continua no check-in. O bloco lê o `GET /me/lesao` e mostra lesão ativa, desde quando, o pedido
   pendente ou a última decisão com a observação. É a leitura durável do episódio: o aviso do
   check-in (item 3) some no próximo check-in salvo sem perder a informação.
7b. **Brief de conteúdo do Perfil do atleta** (16/12): o perfil passa a ter seções de leitura
   (identidade, lesão, o que eu contei, relógio, privacidade e dados, conta). O conteúdo, a fonte
   de cada bloco e os estados estão na seção "Brief de conteúdo do Perfil do atleta" abaixo; o
   prompt para o design está em `design/prompt-perfil-atleta.md`. Decidido em 16/12: o perfil só
   mostra o que é declaração do atleta; volume e longão do plano, fase, FC e derivados são do
   treinador e ficam fora.

Fora de escopo: reabrir a semana atual; reancorar a temporada; ler o texto do atleta com LLM;
notificação push; edição de dados do perfil (nome e e-mail vêm do Keycloak, o resto edita pelo
onboarding); mensalidade e preferências de notificação.

## Capabilities

### Modified Capabilities

- `athlete-injury-clearance`: leituras do atleta e telas de espera e resultado; escala de 4
  níveis; dois passos da confirmação.
- `coach-injury-attention`: tela "Liberação de lesão" e a leitura `GET /{id}/lesao/liberacao`.

(A conferir na spec delta desta fatia; nenhuma capability nova está prevista.)

## Critérios de aceite

- **CA18** — **Dado** o cenário do CA6 mais 3 check-ins na semana de 02/11, todos com dor (maior
  `doresMusculares` 5), e 3 na de 09/11, 2 com dor (maior 3), **quando** o treinador chama
  `GET /{id}/lesao/liberacao` em 28/11, **então** `semanas` traz 4 linhas (02/11, 09/11, 16/11,
  23/11) com `checkins` 3, 3, 4, 6, `comDor` 3, 2, 1, 0 e `maiorDor` `MODERADA`, `LEVE`, `LEVE`,
  `SEM_DOR`, e os três números são os mesmos da evidência da fila.
- **CA19** — **Dado** atleta com lesão ativa, **quando** ele marca "Moderada" no check-in,
  **então** o check-in é salvo com `doresMusculares = 5` (Sem dor 0, Leve 2, Forte 8) e nenhum
  campo novo é enviado. **Dado** atleta sem lesão, o check-in mostra o controle 0–10 de hoje.
- **CA20** — **Dado** pedido `PENDING` de tipo `LIBERADO_MEDICO`, **quando** o atleta chama
  `GET /me/lesao`, **então** recebe `temLesao = true` e o pedido com tipo, `PENDING` e data, e o
  front mostra a tela de espera com "liberado pelo médico" no passo 1 e "aguardando" no passo 2.
  Depois do CA9, a mesma chamada devolve `DECLINED` e "mais uma semana".
- **CA21** — **Dado** atleta sem lesão ativa, **quando** o treinador chama
  `GET /{id}/lesao/liberacao`, **então** `409 SEM_LESAO_ATIVA`.
- **CA22** — **Dado** a tela "Liberação de lesão" aberta, **quando** o treinador clica "Liberar…",
  **então** nenhuma chamada é feita e aparece o passo de confirmação; "Voltar" desfaz, e só
  "Confirmar liberação" chama `POST /{id}/lesao/liberacao`.
- **CA24** — **Dado** atleta com lesão ativa, sem pedido, **quando** o treinador libera com a
  observação "retorno gradual", **então** o atleta lê a decisão e a observação pelo canal desta
  fatia.
- **CA25** — **Dado** atleta com lesão ativa e pedido pendente, **quando** ele abre o perfil no
  app dele, **então** vê o bloco de lesão com estado, desde quando e o pedido; **dado** um
  treinador que liberou com observação, o mesmo bloco mostra a decisão e a observação; **dado**
  atleta sem lesão ativa, o bloco não aparece.

- **CA26** — **Dado** atleta com onboarding concluído, **quando** abre o perfil no app dele,
  **então** vê identidade (nome, e-mail, assessoria), "O que eu contei" (objetivo, nível,
  modalidade, dias, tempo por treino, próxima prova) e o aceite de privacidade com versão e data;
  **não** vê volume semanal declarado, maior treino recente, percepção de condicionamento,
  restrições nem histórico de lesões, e **não** vê volume nem longão do plano, fase, FC, pace ou
  limiar; **dado** onboarding em rascunho, "O que eu contei" mostra o disponível e o link
  "Completar meu perfil"; **dado** atleta sem lesão ativa, o bloco de lesão não aparece.

## Brief de conteúdo do Perfil do atleta

Decidido em 16/12: `athlete/profile` no app do atleta, seções de leitura (não aba). O gesto de
reportar e pedir liberação continua no check-in; o perfil é só leitura. Insumo do desenho, prompt
em `design/prompt-perfil-atleta.md`.

Ordem na tela: Identidade, Lesão em acompanhamento (só com lesão ativa), O que eu contei,
Relógio e integração, Privacidade e dados, Conta.

Só entra aqui o que o atleta declarou (onboarding, 5 passos: Perfil, Objetivo, Disponibilidade,
Saúde, Prova alvo) ou o dado da conta. Volume e longão do plano, fase, FC, pace, limiar, VO2max,
CTL/ATL e volume executado são do treinador e não aparecem no perfil.

1. **Identidade.** Avatar, nome, e-mail e assessoria (nome e logo). Fonte: `GET /api/v1/users/me`
   (`avatarUrl`, `nome`, `email`, `assessoria.nome`, `assessoria.logoUrl`). Sem edição aqui: nome e
   e-mail vêm do Keycloak. "Membro desde" fica fora: não há `createdAt` no DTO.
2. **Lesão em acompanhamento.** Fonte: `GET /api/v1/atletas/me/lesao` (item 4 e 5). Estados:
   - lesão ativa sem pedido: "Lesão em acompanhamento", desde quando, descrição e a fase de volta
     aos treinos com data-fim;
   - reporte sem decisão: "Reportado em dd/mm" e "aguardando seu treinador";
   - pedido pendente: "Pedido de liberação em dd/mm" e "aguardando seu treinador";
   - liberado: "Treinador liberou em dd/mm" e a observação, quando houver;
   - mantido: "Treinador manteve a restrição em dd/mm" e a observação, quando houver.
   Contrato em aberto (ver Open Questions): o `GET /me/lesao` precisa devolver a última decisão
   do episódio haja ou não pedido, a fase de volta aos treinos (hoje `plannerPhase` não sai em
   DTO) e "desde quando" (primeiro evento do episódio aberto; lesão marcada pelo treinador não
   tem evento, então a linha não aparece).
3. **O que eu contei.** Só o que o atleta declarou no onboarding, e só o que ele consegue
   responder ao entrar na assessoria: objetivo, nível de experiência, modalidade (quando
   declarada), dias disponíveis, tempo por treino e o resumo da próxima prova (nome, data,
   distância; fonte `GET /api/v1/atletas/me/provas`, que a tela de provas já usa, então aqui é
   resumo e link, sem duplicar a lista). Relógio (marca, modelo, canal Garmin/Intervals) vai para
   o bloco 4. Fonte: `GET /api/v1/atletas/{atletaId}/onboarding`
   (o `ATLETA` pode ler o próprio id), que devolve todos os campos declarados inclusive em
   rascunho, mais o `Atleta` para os campos que o treinador edita no AtletaDialog (objetivo,
   nível, dias). Na conclusão o onboarding copia para o `Atleta` só objetivo, nível, dias, volume
   máximo, lesão e histórico (`OnboardingServiceImpl:260-271`); duração, restrições, modalidade,
   marca e modelo ficam só no onboarding. Editar é abrir o onboarding de 5 passos: não há edição
   campo a campo.
   Fica fora do perfil, porque é do treinador ou derivado: volume e longão do plano,
   `distanciaMaximaLongo` (não tem writer no backend), dia preferido do longão, FC, limiar, pace,
   VO2max, CTL/ATL, fase do plano e percepção de condicionamento (insumo do treinador).
   Fica fora também, decidido em 16/12, o que o atleta declarou no onboarding mas não sabe
   responder enquanto iniciante: volume semanal máximo (no onboarding é obrigatório, ver Open
   Questions), maior treino recente e percepção de condicionamento. "Restrições" não tem campo no
   onboarding do atleta e "histórico de lesões" é texto clínico do onboarding: os dois ficam fora
   (a lesão atual é o bloco 2).
4. **Relógio e integração.** O `IntervalsIcuConnectionCard` já está na página e fica, com a
   marca, o modelo e o canal declarados no onboarding ao lado do estado da conexão. Não repetir no
   item 3.
5. **Privacidade e dados.** O `TrajectoryPrivacyCard` já está na página e fica. Aceite e
   vigência: `lgpdConsentGranted`, `lgpdAcceptedPolicyVersion`, `lgpdConsentedAt` e
   `lgpdCurrentPolicyVersion` (de `GET /users/me`); com `lgpdConsentGranted = false`, aviso de
   política nova e o caminho para aceitar (mesmo componente do coach). Exportar ou apagar dados
   não existe para o atleta: fica fora.
6. **Conta.** Sair, que já está na página.

Estados a desenhar: perfil incompleto (onboarding em rascunho), sem lesão, lesão ativa sem
sinal, pedido pendente, decisão recente (liberado ou mantido), relógio desconectado.

## Open Questions & Assumptions

- **Iniciativa:** a confirmar com o fundador (ID não informado; não adivinhar).
- **Fila:** só entra depois que o piloto da A mostrar uso.
- **Decidido (16/12):** o aviso de decisão no check-in some no próximo check-in que o atleta
  salvar; a leitura durável é o bloco do perfil (item 7).
- **Perfil do atleta:** decidido em 16/12: bloco na página de perfil do app do atleta, não aba
  (página placeholder, sem shell de abas no app do atleta).
- **Perfil, fonte de "O que eu contei":** o atleta lê o próprio onboarding
  (`GET /api/v1/atletas/{atletaId}/onboarding`, que já permite o próprio id e devolve rascunho),
  mas objetivo, nível e dias também são editáveis pelo treinador no `AtletaDialog`.
  `GET /atletas/{id}` é `TECNICO`/`ADMIN` hoje. Opções: (a) criar
  `GET /api/v1/atletas/me/perfil` com os campos do `Atleta` (objetivo, nível, dias, volume máximo)
  e completar com duração, restrições, modalidade, marca e modelo do onboarding; (b) ler só o
  onboarding e aceitar que uma edição do treinador no `AtletaDialog` não aparece no perfil.
  Recomendado (a), porque apresenta a informação atual. Decidir antes da spec delta.
- **Perfil, contrato do `GET /me/lesao`:** precisa devolver a última decisão do episódio mesmo
  sem pedido (CA24) e a fase de volta aos treinos (`plannerPhase` não sai em DTO hoje). Ver
  pontos 5 e 7 da revisão do design de 16/12; ajustar o item 4 na spec delta.
- **Onboarding pede dado que o iniciante não sabe (fora do escopo desta fatia):** o passo
  Disponibilidade exige `volumeSemanalMax` para avançar
  (`AthleteOnboardingPage.tsx`, `isValid` da etapa) e ainda pergunta `maiorTreinoRecenteKm` e
  `percepcaoCondicionamento`; o perfil deixou de mostrar esses três. O onboarding precisa de
  change própria para não obrigar o iniciante a inventar um volume (ex.: "não sei, quero que o
  treinador defina" ou derivar do histórico). Não muda nesta fatia.
- **Rebaes:** `add-pain-attention-signal`, `add-attention-reason-sem-sincronizacao`,
  `add-aviso-mensalidade`, `add-retention-radar-lite` (mesmos pontos da A).
