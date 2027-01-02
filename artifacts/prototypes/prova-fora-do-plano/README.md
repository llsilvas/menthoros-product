# Protótipo: prova fora do plano

Sete telas estáticas (HTML + CSS inline, sem build, abrem direto no navegador) para aprovação visual. Comece por `index.html`.
Base visual: tokens de `apps/menthoros-front` (canvas `#0A1628`, card `#131F35`, lime `#BDDE5A`, zonas `workoutZone`, Inter e JetBrains Mono com fallback de sistema). Sem Tailwind e sem JS de terceiros. O JS inline só faz os alternadores de estado e o cálculo do aviso de divergência.

| Tela | Arquivo |
|---|---|
| 1 Coach, semana com avulsa | `01-coach-semana-avulsa.html` |
| 2 Coach, dialog "Essa atividade é uma prova?" | `02-coach-dialog-prova.html` |
| 3 Coach, semana com prova confirmada | `03-coach-semana-confirmada.html` |
| 4 Atleta, entrada para o detalhe | `04-atleta-entrada-detalhe.html` |
| 5 Atleta, detalhe da atividade | `05-atleta-detalhe-atividade.html` |
| 6 Atleta, Minhas provas | `06-atleta-minhas-provas.html` |
| 7 Coach, perfil: Treinos recentes | `07-coach-perfil-recentes.html` |

A barra preta no topo de cada tela é do protótipo (navegação e alternadores de estado). Não faz parte do produto.

## Decisões de UX

**Treinador**
- A avulsa fica na linha do próprio dia (31/12), com borda tracejada âmbar e chip "Não planejado". Tracejado e texto carregam o sentido, a cor só reforça.
- O volume da semana entra como barra segmentada: 7,0 km dos planejados e 15,4 km da avulsa, com marca fixa do planejado (11,2). O excesso aparece em âmbar hachurado e a nota diz de onde ele vem. Depois de confirmar, o mesmo trecho vira lime (tipo `PROVA`, já usado na agenda) e a nota vira neutra: excesso explicado deixa de ser alerta.
- "É uma prova?" é a única ação primária da linha (lime). "Ver análise" é link secundário.
- O dialog traz a atividade como contexto somente leitura e os três campos editáveis. A distância começa com a do relógio. O aviso de divergência é **não bloqueante**: o treinador pode confirmar mesmo assim, porque a distância oficial quase nunca bate com o GPS.
- O texto "O que acontece ao confirmar" diz as três consequências: cria a prova já fechada com a atividade, não reabre a revisão, volume não muda.
- Depois de confirmar: chips "Prova" e "Realizada", tempo, distância, pace, "Ver análise", aviso de que a revisão não foi reaberta e toast de confirmação. Some a pergunta pendente.
- O seletor de atletas mostra um ponto âmbar em quem tem avulsa pendente (Carla e Leandro). É só indício visual, ver propostas abaixo.
- Tela 7, "É uma prova?" em "Treinos recentes": segunda entrada da ação, para quando a semana já virou. O item avulso ganha a mesma borda tracejada e o mesmo par de ações da semana ("É uma prova?" primária, "Ver análise" secundária); item vinculado fica com "Dentro do plano" e só "Ver análise".
- **Proposta a decidir:** a ação só aparece com 5 km ou mais, para não perguntar "É uma prova?" em corrida de 1,6 km de aquecimento (Carla em 27/12 e 3,0 km em 28/12). O limite de 5 km é o mesmo da métrica de uso e do piso da inferência de limiar. Na tela 7 o item de 27/12 aparece sem a ação, marcado como proposta.

**Atleta**
- Duas entradas para o detalhe: o card "Treino feito" (botão "Ver detalhes da atividade", 48 px) e o item da lista de recentes (linha inteira clicável, chevron, 76 px). Alternador no topo mostra "Hoje, 02/01" e "Noite de 31/12".
- O detalhe segue a ordem: topo (tipo, data, distância, fonte), resumo em grade 2x3, parciais, zonas, trajeto, análise. Números em mono, rótulos em texto. Alvos de toque de 44 a 48 px, uma coluna, cabeçalho fixo com voltar.
- Parciais e zonas sempre trazem número ao lado da barra ou cor. Zonas usam a rampa `workoutZone` com o rótulo de cada zona.
- Estados: normal, carregando (esqueleto), erro de página (com "Tentar novamente") e parcial (sem trajeto, sem parciais, sem zonas). Cada seção vazia explica por que está vazia e o resto da tela continua útil.
- "Minhas provas" reaproveita o card de histórico da tela real e adiciona o resultado em destaque (tempo, distância, pace) e o botão "Ver atividade". Estados de vazio, carregando e erro também estão lá.
- Microcopy direto, sem travessões, sem tom de assistente.

## O que é dado real e o que é placeholder

**Real (brief, produção de 31/12/2026):** Carla com 15,452 km, 2:04:40, pace 8:04/km, FC 156/178, +402 m, RPE 2, Garmin Forerunner 970. Semana 28/12 a 03/01 aprovada, 11,2 km planejados, 7 km exibidos hoje, objetivo "retomar corrida com segurança", pubalgia. Leandro com 15,418 km, 2:04:41, FC 133/161, +294 m, RPE 4, semana de 10,5 km. Executado real da semana de ~22,4 km (Carla), ~200% do planejado.

**Placeholder (marcado na tela com etiqueta tracejada):**
- Divisão por dia dos treinos planejados (ter 4,0 e qua 3,2 planejados; 4,0 e 3,0 realizados; sáb 4,0 planejado). Só os totais 11,2 e 7,0 são reais.
- Os 16 parciais por km (soma fecha 2:04:40), o tempo em zonas (soma fecha 2:04:40), o traço do mapa e o texto da análise.
- Os treinos de 29 e 30/12 na lista de recentes do atleta.
- Nome "São Silvestre 2026" e tipo "Rua".

## Pontos para decidir (achados ao desenhar)

1. **Arredondamento.** O brief usa 15,4 km para 15,452 km e 22,4 para 22,452. Arredondar normalmente dá 15,5 e 22,5. Os protótipos seguem o brief. Definir se o padrão é truncar ou arredondar, e usar a mesma regra no plano do treinador e no detalhe do atleta.
2. **Aviso de 3%.** Medido sobre a distância da prova informada. Se o treinador digitar 15 km (oficial) contra 15,452 do relógio, a divergência é 3,01% e o aviso aparece. O botão "Distância oficial (15)" da tela 2 mostra esse caso.
3. **Parciais "por km".** O brief fala em 32 splits em `tb_etapa_realizada`, o que não é 1 por km (15,4 km / 32 ≈ 0,48 km). A tela mostra km a km como placeholder. Falta decidir: agrupar em km no front ou mostrar as 32 voltas como vêm.
4. **Carga em retorno de lesão.** Carla volta de pubalgia e correu 200% do plano. A tela 3 torna o excesso neutro depois de confirmar a prova. Vale o treinador decidir se quer um alerta próprio para esse caso, que não está no escopo.
5. **"Ver análise" do treinador.** No protótipo aponta para a tela do atleta só para navegação. No produto deve abrir a análise que o treinador já tem (`VerRealizadoAcao`).

## Propostas de contrato novo (não existem hoje)

Tudo abaixo está marcado como "proposta" no protótipo. Nada foi assumido como existente além do que o brief lista.

| Proposta | Onde aparece | Observação |
|---|---|---|
| Ação para confirmar a atividade como prova retroativa (data, tipo, distância, nome) criando `tb_prova` já fechada e vinculada ao treino realizado, sem reabrir a revisão da semana | Tela 2 | Endpoint e payload a definir. A regra do aviso de 3% pode ficar só no front. |
| Ação "Não é prova" que dispensa a pergunta para aquela atividade | Tela 2 | Precisa persistir para a pergunta não voltar. |
| Campo `nome` da prova sugerido ("São Silvestre 2026") | Tela 2 e 6 | Confirmar se o cadastro de prova exige nome. |
| Soma de volume realizado da semana incluir treinos com `treino_planejado_id` nulo (`NAO_PLANEJADO`), separando "planejados" de "avulsa/prova" | Telas 1 e 3 | Hoje o plano só exibe planejados (7 de 11,2). |
| Lista de atividades avulsas da semana por atleta, com indicador de pendente de confirmação | Tela 1 (ponto âmbar) | Ilustrativo. Pode sair do escopo. |
| Detalhe de treino do atleta consumindo `/me/realizados/{id}/analise` e `/trajeto` a partir de um `id` de realizado | Telas 4 e 5 | Os endpoints existem. Falta garantir que a lista de recentes traga o `id` do realizado. |
| Origem da prova ("registrada pelo treinador a partir de atividade") e link prova para atividade no retorno de "Minhas provas" | Tela 6 | Campos novos no DTO da prova. |

## Fora do escopo

Prova cadastrada pelo atleta a partir da atividade, notificação ao atleta quando o treinador confirma, e alerta de carga.
