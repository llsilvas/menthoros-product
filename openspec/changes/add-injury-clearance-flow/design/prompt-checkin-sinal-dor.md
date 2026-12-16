# Prompt — Claude Design · check-in do atleta com sinal de dor

Prompt para redesenhar a tela de check-in do atleta e a entrada do sinal de dor. Substitui o
`Main.dc.html` atual ("Atleta · check-in com sinal"), que não é o check-in do app: o card real tem
os cinco sinais de prontidão e o canvas os omitiu.

Você está desenhando telas do app do atleta do Menthoros (treino de corrida, assessoria). O app é
dark-first, mobile, PT-BR, React 19 + MUI 7 (não use Tailwind). Todo texto é PT-BR; use
"treinador", nunca "coach".

Tarefa: redesenhar a tela de check-in do app do atleta e a entrada do sinal de dor. Hoje o
check-in vive na Home como uma linha compacta: "Check-in de hoje" com o botão "Fazer check-in";
depois de feito, vira "Check-in de hoje feito" com "Editar". O card expandido tem cinco sinais em
grade (Sono, Humor, Dores, Energia, Estresse), cada um cicla três níveis (ruim / ok / bom), e um
link "Mais detalhes" que abre o modal com sliders 1–10 e um campo de observação. O atleta sente
dor fora desse momento também, então o sinal precisa de uma porta de entrada fixa.

Formato: página de 390 x 844 px, com a barra inferior do app (Hoje, Plano, Progresso, Treinador,
Perfil), Hoje ativo. Sem abas internas e sem item novo na barra inferior.

Entregue sete artboards:

1. HomeCheckinPendente — topo da Home: data ("sáb, 28 nov", o número em mono), saudação ("Bom dia,
   Marina"), a linha "Check-in de hoje" com "Fazer check-in" e, logo abaixo, a linha de entrada fixa
   "Senti dor ou lesão nova", com ícone pequeno de alerta, um toque para a tela de descrição. A
   linha é secundária (texto/botão contornado, não o botão vermelho preenchido), porque a Home já
   tem a ação primária do check-in e o treino do dia.

2. HomeCheckinFeito — mesma Home com a linha "Check-in de hoje feito" e "Editar". A linha "Senti
   dor ou lesão nova" continua no mesmo lugar, visível e ativa.

3. CheckinAberto — card do check-in expandido: título "Como você acordou?" com "toque para mudar",
   os cinco sinais em grade de cinco colunas (Sono, Humor, Dores, Energia, Estresse), cada um com
   os três rótulos do nível atual, rodapé "0 de 5" à esquerda e "Mais detalhes" à direita, e a
   linha "Senti dor ou lesão nova" no rodapé do card, separada por um divisor.

4. CheckinDoresFortes — o mesmo card com Dores no pior nível ("fortes", vermelho) e a ponte
   contextual logo abaixo da grade: "Está doendo? Avise seu treinador." com o link "Senti dor ou
   lesão nova →". A ponte aparece só quando Dores está no pior nível; some nos outros níveis.

5. CheckinLesaoAtiva — o card com o bloco "Lesão em acompanhamento" no topo, antes da grade:
   selo "MODO SEGURO", [descrição da lesão] e a linha "Nada muda no seu plano até o treinador
   decidir. O ajuste de carga é dele.". Abaixo, a grade dos cinco sinais (como no artboard 3);
   depois o bloco "Acha que já pode voltar?" com "Avise seu treinador. Seu plano só muda depois que
   ele confirmar.", o item "Estou sem dor — avisar meu treinador" e o item "Fui liberado pelo
   médico"; no rodapé, o botão vermelho preenchido "Senti dor ou lesão nova" com a legenda "Vale na
   hora: o treinador é avisado e os próximos treinos saem em modo seguro.".

6. FeedbackComDor — o card de feedback pós-treino ("Treino feito", "Como foi?"): percepção de
   esforço 1–10 em círculos, sensações em chips (com "Dor" marcado), frase opcional e o botão
   "Salvar". Com "Dor" marcado, aparece a ponte: "Quer explicar para seu treinador?" com o link
   "Senti dor ou lesão nova →".

7. CheckinObservacaoModal — o modal "Como você está hoje?" (sliders de sono, humor, dores 0–10,
   energia, estresse e campo "Algo a registrar? (opcional)"), com a linha "Senti dor ou lesão nova"
   no rodapé, acima de "Pular" e "Registrar", no mesmo estilo secundário da Home. Existe para a
   escala 0–10 não esconder o sinal de dor.

Regras de copy: "treinador", nunca "coach"; nada de conselho clínico, diagnóstico ou promessa (na
dúvida, descreva o estado e a data); nada em inglês nem jargão técnico (não aparecem CLEARED,
PENDING, doresMusculares nem nome de tabela); datas em dd/mm; números em fonte mono. O "modo seguro"
é aviso apenas: o plano não muda, o ajuste de carga é do treinador. Não escreva "Plano reduzido" nem
"o plano entra em modo seguro": os próximos treinos gerados saem em modo seguro, e a semana atual só
muda se o treinador ajustar. A tela de espera em 3 passos, a escala de 4 níveis com carinhas e o
resultado da decisão no check-in são de outra fatia; não os desenhe aqui.

Regras de posicionamento: a entrada fixa ("Senti dor ou lesão nova") aparece na Home nos dois estados
do check-in e em um toque abre a tela de descrição em página cheia (já desenhada em
AtletaLesaoNova.dc.html, com seta de voltar, texto de até 500 caracteres, "O que acontece ao enviar"
e o botão "Enviar ao treinador"); o botão vermelho preenchido só existe no card com lesão ativa e na
tela de descrição, nunca na Home. Com lesão ativa, a linha fixa da Home continua visível.

Dados (não invente endpoint): a Home já recebe no próprio payload se há lesão ativa e a descrição
(`temLesao` e `descricaoLesao` em `GET /api/v1/atletas/me/home`); é isso que faz o bloco "Lesão em
acompanhamento" aparecer no check-in e persistir depois de recarregar. Sem lesão ativa, o bloco não
existe. O toque na entrada fixa abre a tela de descrição em página cheia na rota `/athlete/lesao/nova`,
fora da barra inferior; a seta de voltar retorna à Home. Não há leitura de estado do pedido nesta fatia:
depois de enviar, a confirmação é na própria tela de descrição (a tela de espera em 3 passos é da outra
fatia) e um segundo envio com pedido pendente recebe erro; não desenhe histórico nem status de pedido.

Tokens (os mesmos do canvas): fundo #0A1628, card #131F35, borda #1E293B, texto #F8FAFC, secundário
#CBD5E1, apoio #94A3B8, atenção #F59E0B, verde #10B981, vermelho #EF4444. Inter no corpo, Space
Grotesk nos títulos, JetBrains Mono em números e datas. Raio 8, padding da tela 28 20 24, respiro
entre blocos 20. Ícones em contorno, aria-hidden quando decorativos.

Entrega: os sete `.dc.html` e as entradas no `canvas.json` (títulos em PT-BR), substituindo
`Main.dc.html`; a linha "Senti dor ou lesão nova" precisa caber no rodapé do card sem empurrar a
barra inferior.

Critérios de aceite do design: a Home mostra a entrada fixa com o check-in pendente e com o check-in
feito; o card expandido mantém os cinco sinais; a ponte de dor aparece só com Dores em "fortes" e some
nos outros níveis; o card com lesão ativa traz o bloco, os dois sinais e o botão vermelho; o feedback
com "Dor" marcado traz a ponte; o bloco de lesão só aparece quando a Home informa lesão ativa; nenhum texto promete alteração de plano nem usa termo clínico; em
todo o conjunto aparece "treinador".
