-- add-pain-attention-signal, D5: episódios de dor recorrente e se o coach editou o plano em 24 h.
-- Roda à mão, toda semana, no banco de produção (só leitura). Ajuste `inicio` para o dia em que o
-- flag foi ligado no ambiente.
--
-- Episódio = (atleta, t0). Dia de dor = dia de treino com ao menos um realizado com `DOR`, fora de
-- `CANCELADO` (mesmos filtros da fila). O sinal acende num dia de dor que tem outro dia de dor nos
-- 6 dias anteriores; t0 é o instante em que o segundo desses dias foi informado. Novo episódio só
-- quando o dia de treino passa de 7 dias depois do dia âncora do episódio anterior.
--
-- t0 usa `feedback_registrado_em AT TIME ZONE 'UTC'`: a coluna é LocalDateTime gravado no fuso da
-- JVM. Conferir que o backend no Railway roda em UTC antes de confiar na janela de 24 h.
--
-- Saída sem nome de atleta: o resultado vai para o proposal.md, que é versionado.

WITH RECURSIVE params AS (
    SELECT DATE '2026-12-03' AS inicio, CURRENT_DATE AS fim
),
dias_dor AS (
    SELECT tr.atleta_id,
           tr.data_treino                  AS dia,
           MIN(tr.feedback_registrado_em)  AS feedback_em
    FROM tb_treino_realizado tr
    JOIN tb_treino_realizado_sensacao s
      ON s.treino_realizado_id = tr.id AND s.sensacao = 'DOR'
    CROSS JOIN params p
    WHERE tr.data_treino BETWEEN p.inicio - 6 AND p.fim
      AND (tr.status_sincronizacao IS NULL OR tr.status_sincronizacao <> 'CANCELADO')
      AND tr.feedback_registrado_em IS NOT NULL
    GROUP BY tr.atleta_id, tr.data_treino
),
candidatos AS (
    -- Dia de dor que fecha um par: o sinal aparece quando os dois dias já foram informados.
    SELECT d.atleta_id,
           d.dia,
           GREATEST(d.feedback_em, MIN(a.feedback_em)) AS t0_local,
           ROW_NUMBER() OVER (PARTITION BY d.atleta_id ORDER BY d.dia) AS rn
    FROM dias_dor d
    JOIN dias_dor a
      ON a.atleta_id = d.atleta_id AND a.dia < d.dia AND a.dia >= d.dia - 6
    CROSS JOIN params p
    WHERE d.dia >= p.inicio
    GROUP BY d.atleta_id, d.dia, d.feedback_em
),
episodios AS (
    SELECT atleta_id, dia, t0_local FROM candidatos WHERE rn = 1
    UNION ALL
    SELECT prox.atleta_id, prox.dia, prox.t0_local
    FROM episodios e
    CROSS JOIN LATERAL (
        SELECT c.atleta_id, c.dia, c.t0_local
        FROM candidatos c
        WHERE c.atleta_id = e.atleta_id AND c.dia > e.dia + 7
        ORDER BY c.dia
        LIMIT 1
    ) prox
)
SELECT e.atleta_id,
       e.dia                              AS dia_ancora,
       e.t0_local AT TIME ZONE 'UTC'      AS t0,
       EXISTS (
           SELECT 1
           FROM tb_planned_workout_post_approval_edit ed
           JOIN tb_treino_planejado tp ON tp.id = ed.planned_workout_id
           WHERE tp.atleta_id = e.atleta_id
             AND ed.edited_at >= e.t0_local AT TIME ZONE 'UTC'
             AND ed.edited_at <  e.t0_local AT TIME ZONE 'UTC' + INTERVAL '24 hours'
       )                                  AS editou_plano_em_24h
FROM episodios e
ORDER BY t0;
