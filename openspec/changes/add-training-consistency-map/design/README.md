# Protótipos: mapa de consistência de treinos

Cópia dos artboards do canvas "Consistência de treinos — antes × depois"
(<https://claude.ai/artifact/HthrnwSXLk2wjeQDGHpe21>), em 2027-01-02. Abra qualquer arquivo direto no
navegador: `support.js`, ao lado, é o que faz os HTMLs funcionarem. As fontes vêm do Google Fonts.

| Arquivo | Tela | Tamanho |
|---|---|---|
| `AtletaProgresso.dc.html` | Atleta, Progresso no celular, 12 semanas de histórico | 390×844 |
| `AtletaNovo.dc.html` | Atleta, Progresso no celular, 2 semanas de histórico | 390×844 |
| `Main.dc.html` | Atleta, antes × depois | 980×774 |
| `PerfilConsistencia.dc.html` | Treinador, card do perfil, antes × depois | 960×1338 |
| `Coach.dc.html` | Treinador, lista de atletas e 12 meses | 1280×1068 |

`canvas.json` guarda a posição dos artboards. Não é código de produção: serve de referência visual.

## Onde o protótipo diverge da spec, vale a spec

| No protótipo | Na spec |
|---|---|
| "Parcial conta meio treino" e a soma 33,5 | O parcial vale a fração gravada; 0,5 só quando ela falta (D4) |
| Barras semanais do perfil em verde ≥ 80, âmbar ≥ 50 | Escala canônica 90 / 70 / 40 (D9) |
| Minutos do perfil convertidos do TSS | Minutos do realizado (D5) |
| Dias com atividade fora do plano não aparecem | Aviso no dia (DP2) |
| Ana Beatriz Rocha com números diferentes entre telas | Exemplo: cada tela tem a própria série |
| "Hoje" é quarta em quatro telas e sábado em `Coach` | Uma data só: hoje no fuso do atleta (D3) |
