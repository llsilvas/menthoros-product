# Design

## D1 — Onde a marca é gravada

Na coluna que já existe, `tb_perfil_onboarding_atleta.dispositivo_marca`. Coach, Confidence Scorer e card
já leem dali; coluna nova em `Atleta` criaria duas fontes. Sem migration.

Efeito: declarar a marca cria uma linha `RASCUNHO` para quem não tinha. Os consumidores aceitam:
`CadastroAtletaService` e o dashboard olham só `COMPLETO`; `SeasonPlanServiceImpl:418` ignora volume nulo;
o onboarding, se aberto depois, carrega a marca já preenchida.

## D2 — Endpoint próprio

`PUT /api/v1/atletas/{atletaId}/relogio`, corpo `{ "dispositivoMarca": "GARMIN" }` (obrigatório).
`hasRole('ATLETA')` + `@RequireTenant` + `validarPosse` (atleta só escreve o próprio), tenant do
`TenantContext`. Resposta: 204, sem corpo (o front já tem a marca; devolver o DTO do onboarding exigiria
inicializar `diasDisponiveis`, que é lazy). Concorrência com `POST /onboarding`: sem lock nem versão (ver Riscos).

Regras, na mesma transação:

- marca igual à gravada: não altera nada;
- marca diferente: grava a marca e zera `dispositivoModelo` (modelo é da marca antiga e o treinador o vê);
- `canalIntegracao` incompatível com a marca nova (`validarCanalPorMarca`): vira nulo;
- nenhum outro campo, nenhuma escrita em `Atleta` nem em `IntegracaoExterna`; `status` não muda.

`POST /onboarding` fica como está.

## D3 — Front

- `useAthleteWatchBrand` ganha `salvar(marca)`.
- A página é a única dona do hook e passa `marca` e `onChangeMarca` ao `ConnectionCard` (hoje o card
  chama o hook de novo; duas cópias divergiriam após salvar).
- `<ConnectionCard key={plataforma}>`: sem remontar, o status de um canal aparece sob o outro.
- Seletor com `DISPOSITIVO_MARCA_LABELS`, desabilitado enquanto salva.
- Card do Garmin desconectado: frase fixa "Se você usa o intervals.icu, conectar o Garmin o desliga e pausa
  o Strava". Sem consultar o status do outro canal.
- O alerta de retorno do OAuth não pode reaparecer ao remontar o card: `useConnectionCallbackResult` limpa a
  URL com `replaceState`, e o router continua com `?garmin=...`.
- `CoachWatchLine`: "informado pelo atleta, não confirmado".
- Erro ao ler a marca: o card não afirma "sem marca" e o seletor não aparece. Erro ao salvar: mensagem e
  o seletor volta ao valor gravado.

## D4 — Garmin conectado trava a marca (DEC-2)

Só com a flag ligada. Com conexão Garmin ativa, o card é `GARMIN`, qualquer que seja a marca gravada, e o
seletor fica desabilitado com "desconecte para trocar de relógio". Ao desconectar, o seletor libera na mesma
tela. Sem diálogo de confirmação.

A página passa a ler o status do Garmin além da marca. Enquanto carrega, não mostra o card; se a leitura
falhar, escolhe o card pela marca e mantém o seletor desabilitado.

A trava é só de tela: o backend aceita a troca, e a marca não altera a conexão.

## Rollback

Reverter os dois PRs. Linhas `RASCUNHO` criadas ficam; são inofensivas (D1). Ordem de deploy: backend antes.
