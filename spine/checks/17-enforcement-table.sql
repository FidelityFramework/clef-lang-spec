.read spine/checks/10-spine-check.sql
.print -- the disposition table, drawn from the rules by walking up the tree from each leaf
CREATE TEMP TABLE anc AS
WITH RECURSIVE a AS (
  SELECT key AS leaf, key AS node FROM k WHERE kind = 'term' AND key LIKE 'term.enforcement.%'
    AND key NOT IN (SELECT parent FROM k)
  UNION ALL SELECT a.leaf, p.parent FROM a JOIN k p ON p.key = a.node WHERE p.parent LIKE 'term.enforcement.%')
SELECT * FROM a;
CREATE TEMP TABLE cell AS
SELECT regexp_extract(anc.leaf, '[^.]+$') AS class, regexp_extract(r.conds[1], '[^.]+$') AS standing,
       CASE WHEN r.keyword = 'MAY' THEN 'MAY ' ELSE '' END || regexp_extract(r.outcome, '[^.]+\.[^.]+$')
       || coalesce(' [' || regexp_extract(r.conds[2], '[^.]+$') || ']', '') AS result, r.key
FROM anc JOIN k r ON r.subject = anc.node AND r.kind = 'rule' AND r.key LIKE 'rule.enforcement.%';
PIVOT (SELECT class, standing, string_agg(result, '; ' ORDER BY result) AS r FROM cell GROUP BY ALL)
ON standing IN ('proved', 'refuted', 'falsifiable', 'unknown') USING first(r) ORDER BY class;
.print -- leaves with no rule for some standing (expect only the two dynamic leaves, which carry no obligation)
SELECT regexp_extract(l.leaf, '[^.]+$') AS class, s.s AS standing
FROM (SELECT DISTINCT leaf FROM anc) l, (VALUES ('proved'), ('refuted'), ('falsifiable'), ('unknown')) s(s)
WHERE NOT EXISTS (SELECT 1 FROM cell c WHERE c.class = regexp_extract(l.leaf, '[^.]+$') AND c.standing = s.s)
ORDER BY 1, 2;
.print -- a cell that both accepts and rejects under the same policy (expect none)
SELECT a.class, a.standing, a.result, b.result FROM cell a JOIN cell b USING (class, standing)
WHERE a.result LIKE 'disposition.accepted%' AND b.result LIKE 'disposition.rejected%'
  AND regexp_extract(a.result, '\[.*\]') = regexp_extract(b.result, '\[.*\]');
.print -- settings accepted as a command-line option, drawn from the rules
SELECT regexp_replace(subject, '^term\.setting\.', '') AS setting, key AS rule FROM k WHERE kind = 'rule' AND outcome = 'term.command-line-option' ORDER BY 1;
