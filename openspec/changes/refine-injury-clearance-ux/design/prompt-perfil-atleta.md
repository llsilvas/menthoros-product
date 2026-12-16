# Prompt do design — Perfil do atleta

Insumo da tarefa 0.2 da `refine-injury-clearance-ux`. Cola o texto abaixo no Claude (canvas) junto
com o canvas existente em `openspec/changes/add-injury-clearance-flow/design/` como referência de
formato e de tokens. O conteúdo vem do "Brief de conteúdo do Perfil do atleta" do proposal.

---

Você está desenhando telas do app do atleta do Menthoros, um app de treino de corrida em que o
atleta recebe plano semanal de um treinador de assessoria. O app é dark-first, mobile, em PT-BR,
e usa React 19 + MUI 7 (não use Tailwind).

## Tarefa

Desenhe a tela **Perfil** do app do atleta (`/athlete/profile`), que hoje é um placeholder
("Em construção") com um card de conexão do relógio e o botão Sair. A tela passa a ser um
**perfil de leitura**: o atleta lê seus dados, sua lesão e seu aceite de privacidade. Nada aqui
edita dado ou reporta lesão: o reporte e o pedido de liberação continuam no check-in da Home.

Formato: uma página rolável de 390 x 844 px, com a barra inferior do app (Hoje, Plano,
Progresso, Coach, Perfil), com **Perfil** ativo. Não desenhe abas internas nem menu novo.

## Blocos, nesta ordem

O bloco **Lesão em acompanhamento** só existe quando há lesão ativa; sem lesão, ele desaparece e a
tela começa em Identidade. Os demais blocos sempre aparecem.

### 1. Identidade

Avatar (iniciais quando não há foto), nome, e-mail e a assessoria (nome e logo). Exemplo de
conteúdo: "Marina Alves", "marina.alves@email.com", "Assessoria Corridas Serra".
Sem botão de editar. Nome e e-mail vêm do Keycloak.

### 2. Lesão em acompanhamento (só com lesão ativa)

Cabeçalho do bloco com o rótulo "Lesão em acompanhamento" e um selo curto de estado quando fizer
sentido ("MODO SEGURO" é o termo que o app já usa no check-in). Descrição entre colchetes, ex.:
`[fascite plantar no pé direito]`. Linha de contexto data em dd/mm.

Os cinco estados (um artboard cada):

- **Lesão ativa sem pedido**: "Lesão em acompanhamento", "desde 20/11" (quando não há data, a linha
  não aparece), descrição e a fase "Volta aos treinos · 30 dias, até 20 dez".
- **Reporte sem decisão**: "Reportado em 23/11" e "aguardando seu treinador".
- **Pedido pendente**: "Pedido de liberação em 26/11" e "aguardando seu treinador", com uma linha
  de expectativa neutra ("seu treinador vê o seu histórico de dor e decide").
- **Liberado**: "Treinador liberou em 28/11" e, quando houver, a observação entre aspas; quando
  não houver observação, a linha não aparece.
- **Mantido**: "Treinador manteve a restrição em 28/11" e a observação, quando houver.

A observação é texto do treinador: mostre como citação, nunca como conselho do app.

### 3. O que eu contei

Só o que o atleta declarou no onboarding, e só o que ele consegue responder ao entrar na
assessoria. Linhas rotuladas, leitura, sem edição campo a campo:

- Objetivo: `[Correr 5 km sem parar]`
- Nível: `[Iniciante / Intermediário / Avançado]`
- Modalidade: `[Corrida de rua]` (quando declarada; vazio, a linha não aparece)
- Dias disponíveis: `[ter, qui, sáb]`
- Tempo por treino: `até [40 min]`
- Próxima prova: `[Corrida da Cidade] · 07 dez · 5 km`, com link "Ver minhas provas"

Não desenhe neste bloco volume semanal, maior treino recente nem percepção de condicionamento:
são insumo do treinador para montar o plano e o atleta iniciante não sabe respondê-los. Também
não desenhe "restrições" (não existe campo no onboarding do atleta) nem histórico de lesões (a
lesão atual é o bloco 2; histórico é texto clínico do onboarding e não entra no perfil).

Quando o onboarding está em rascunho (perfil incompleto), o bloco mostra o que existe e um botão
secundário "Completar meu perfil". Diga em uma linha o que falta ("faltam 2 passos").

### 4. Relógio e integração

Mantenha o card de conexão do Intervals/Garmin que já existe na página, com o estado (conectado
com a data da última sincronização, ou desconectado com a ação de conectar), e ao lado o relógio
que o atleta declarou: marca e modelo (`[Garmin Forerunner 265]`) e canal (`[Garmin]`). Não repita
marca e modelo no bloco 3.

### 5. Privacidade e dados

Mantenha o card de consentimento de trajeto que já existe na página. Acrescente o aceite: "Termos
e Política aceitos em 12/11 · versão 2026.1". Quando a política mudou e o aceite está vencido,
mostre um aviso no bloco ("A Política de Privacidade mudou. Aceite para continuar.") com o botão
"Aceitar", e deixe claro que o resto do app segue funcionando. Não invente "exportar dados" nem
"apagar conta": não existe.

### 6. Conta

O botão "Sair" que já está na página, com a mesma confirmação.

## Estados a entregar

Um artboard por estado, todos 390 x 844, com a barra inferior e Perfil ativo:

1. `PerfilSemLesao` — perfil completo, sem lesão (lesão ausente, ordem 1 3 4 5 6)
2. `PerfilLesaoAtiva` — lesão ativa sem pedido
3. `PerfilPedidoPendente` — pedido de liberação aguardando o treinador
4. `PerfilDecisaoLiberado` — treinador liberou, com observação
5. `PerfilDecisaoMantido` — treinador manteve a restrição, com observação
6. `PerfilIncompleto` — onboarding em rascunho, com "Completar meu perfil"
7. `PerfilRelogioDesconectado` — relógio desconectado e aceite de privacidade vencido

Se o conteúdo não couber em 844, o artboard pode ter altura maior (rolável), mantendo 390 de
largura. Nomeie o arquivo como `Perfil<Estado>.dc.html` e registre cada um no `canvas.json` na
mesma estrutura do canvas existente, com `title` em PT-BR.

## Regras de copy

- Use "treinador", nunca "coach", em todo texto que o atleta lê.
- Nada de conselho clínico, diagnóstico ou promessa ("você vai correr em X semanas"). Descreva
  estado e data.
- Nada de texto do app em inglês ou em jargão técnico (não aparecem `CLEARED`, `PENDING`,
  `plannerPhase` nem nomes de tabela).
- Datas em dd/mm, número em fonte mono quando for medida (km, dias).
- A linha do bloco de lesão tem uma linha só de estado; não empilhe rótulo, selo, data e
  observação como se fossem o mesmo nível.

## Regras de dados (não invente)

- O atleta não edita nada aqui.
- O perfil só mostra o que o atleta declarou (onboarding) ou o dado da conta. Não desenhe dados
  do treinador ou derivados: volume e longão do plano, fase, FC, pace, limiar, VO2max, CTL/ATL,
  volume executado.
- Também não aparecem no perfil os insumos de plano que o atleta declarou no onboarding mas não
  sabe responder enquanto iniciante: volume semanal máximo, maior treino recente e percepção de
  condicionamento. Eles ficam com o treinador.
- "Restrições" não tem campo no onboarding do atleta e "histórico de lesões" é texto clínico:
  não desenhe nenhum dos dois.
- "Membro desde" não existe: não desenhe.
- Mensalidade e preferências de notificação não existem para o atleta: não desenhe.
- O app não usa abas em nenhuma tela do atleta: o perfil é uma página só.
- Dados entre colchetes são exemplo; dados como "12 km", "desde 20/11" e "28/11" seguem o formato.

## Tokens (os mesmos do canvas de lesão)

Fundo `#0A1628`, card `#131F35`, borda `#1E293B`, texto `#F8FAFC`, secundário `#CBD5E1`, apoio
`#94A3B8`, atenção `#F59E0B`, verde `#10B981`, vermelho `#EF4444`. Fontes: Inter (corpo), Space
Grotesk (títulos), JetBrains Mono (números e datas). Raio 8, padding da tela 28 20 24, respiro
entre blocos 20. Ícones em contorno, `aria-hidden` quando decorativos.

## Entrega

Os `.dc.html` e o `canvas.json` em `openspec/changes/refine-injury-clearance-ux/design/`. Cada
artboard com `<title>` descritivo em PT-BR. Sem imagem externa: rosto, ícone e logo só quando
forem dados do atleta ou da assessoria.

## Critérios de aceite do design

- Ordem fixa: Identidade, Lesão (só com lesão ativa), O que eu contei, Relógio, Privacidade,
  Conta.
- O bloco "O que eu contei" só traz objetivo, nível, modalidade, dias, tempo por treino e próxima
  prova; não traz volume, maior treino recente, percepção de condicionamento, restrições nem
  histórico de lesões.
- Os cinco estados de lesão existem e são visualmente distintos entre si.
- Bloco de lesão não aparece sem lesão ativa.
- Texto em "treinador", sem termo clínico e sem jargão técnico.
- Nada promete alteração de plano: a lesão é estado, não efeito.
- "Completar meu perfil" aparece só no estado incompleto.
