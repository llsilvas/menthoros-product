**Tamanho:** XS · **Trilha:** Fast
**Iniciativa:** nenhuma — ajuste visual de uma entrada já entregue pela `add-injury-clearance-flow`
**Gaps:** nenhum
**Origem:** `add-injury-clearance-flow` (D12, entrada fixa do sinal de dor na Home)

# fix-athlete-home-pain-entry-row — entrada de dor vira linha do cartão de check-in

**Design:** `design/HomeEntradaDor.dc.html` (artboard "Atleta · Home com entrada de dor no cartão de
check-in (proposta)" do canvas https://claude.ai/artifact/5Y2fzou7t87vH7V9YQAyc5, versão
`1797780388-aba5`). Aprovado pelo fundador em 20/12.

## Why

A D12 pôs na Home a entrada fixa "Senti dor ou lesão nova" como um botão contornado em vermelho, de
largura total, entre a linha do check-in e o treino do dia. Na tela real ele lê como estado de erro:
é uma faixa vermelha parada todo dia acima do treino, disputando atenção com a ação principal
("Registrar treino"), para um gesto que o atleta usa raramente.

A entrada continua fixa e a um toque (o motivo da D12 não muda). Muda só a forma: ela passa a ser a
segunda linha do cartão do check-in, no mesmo padrão da linha de cima.

Para o treinador nada se perde: o reporte chega igual à fila de atenção. O ganho é a Home do atleta
deixar de parecer em alerta quando não há alerta.

## What Changes

Só front (`apps/menthoros-front`), sem contrato, rota nem texto novo além de "Avisar".

1. **`PainEntryRow`** deixa de ser `Button` contornado em vermelho e vira uma linha: ícone de alerta
   em vermelho, rótulo "Senti dor ou lesão nova" na cor normal do texto e, à direita, "Avisar" com
   seta. "Avisar" e a seta são decorativos (`aria-hidden`): o nome acessível do botão continua
   "Senti dor ou lesão nova". Duas variantes: `card` (padrão, com cartão próprio) e `embutida`
   (sem cartão, com divisor no topo).
2. **`CheckInStatusRow`** aceita `onAvisarDor` opcional e, quando recebe, mostra a entrada como
   segunda linha do mesmo cartão (check-in pendente e check-in feito).
3. **`AthleteHomePage`**: com a linha de estado, a entrada vai dentro do cartão dela; com o card
   inline aberto (sem linha de estado), a entrada segue logo abaixo, na variante `card`.
4. **`QuickCheckInModal`**: o rodapé usa o mesmo componente, então herda o novo visual. Sem mudança
   de comportamento.

Fora de escopo: a rota `/athlete/lesao/nova`, as pontes contextuais (`PainBridge`), o card com lesão
ativa, o texto do reporte e qualquer coisa de backend.

## Critérios de aceite

- **CA1** — **Dado** check-in pendente, **quando** o atleta abre a Home, **então** o cartão do
  check-in tem duas linhas ("Check-in de hoje" e "Senti dor ou lesão nova") e não existe botão
  contornado em vermelho fora dele.
- **CA2** — **Dado** check-in feito, **quando** o atleta abre a Home, **então** a segunda linha
  continua no cartão, abaixo de "Check-in de hoje feito".
- **CA3** — **Dado** qualquer um dos dois estados, **quando** o atleta toca a linha, **então** vai
  para `/athlete/lesao/nova` em um toque (CA28 da `add-injury-clearance-flow` continua valendo).
- **CA4** — **Dado** um leitor de tela, **quando** ele lê a linha, **então** o nome do botão é
  "Senti dor ou lesão nova" (sem "Avisar").
- **CA5** — **Dado** o card inline do check-in aberto, **quando** o atleta olha a Home, **então** a
  entrada aparece logo abaixo do card, com o mesmo visual de linha.
- **CA6** — **Dado** `CheckInStatusRow` sem `onAvisarDor`, **quando** renderiza, **então** não
  mostra a segunda linha.

## Métrica de sucesso

A entrada não pode ficar menos usada por estar mais discreta: o número de eventos `REPORTED` de
autor `ATHLETE` em `tb_injury_event` por atleta ativo, nas 4 semanas depois do deploy, não cai em
relação às 4 anteriores. Com N pequeno no piloto, reportar os casos um a um. Para o treinador, o
tempo entre o reporte e a primeira ação (métrica da `add-injury-clearance-flow`) não muda.

## Open Questions & Assumptions

- **Premissa:** a D12 pedia uma entrada fixa e não preenchida; "linha dentro do cartão do check-in"
  cumpre as duas coisas. O texto da D12 em `add-injury-clearance-flow/design.md` ainda descreve a
  linha "abaixo da linha de estado": não foi alterado por esta change.
- **Premissa:** com o card inline aberto a entrada fica fora do card (variante `card`), porque
  dentro dele já existe a ponte "Está doendo? Avise seu treinador".
- **Aberto:** o design só desenha o estado com check-in pendente. Check-in feito e card inline
  aberto seguem a mesma linha, sem artboard próprio.
