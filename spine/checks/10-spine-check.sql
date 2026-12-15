CREATE TEMP TABLE f AS
SELECT CAST(regexp_extract(parse_filename(filename), '^(\d+)', 1) AS INTEGER) AS seq, content
FROM read_text('spine/[0-9][0-9][0-9][0-9]-*.md');
CREATE MACRO blocks(c, g) AS regexp_extract_all(c, '(?sm)^:::(\w+)\{([^}]*)\}[ \t]*\r?\n(.*?)^:::[ \t]*\r?$', g);
CREATE TEMP TABLE b AS
SELECT seq, unnest(blocks(content, 1)) AS op, unnest(blocks(content, 2)) AS attrs, unnest(blocks(content, 3)) AS body FROM f;
CREATE TEMP TABLE k AS
SELECT seq, regexp_extract(attrs, 'key=([\w.\-]+)', 1) AS key, regexp_extract(attrs, 'kind=(\w+)', 1) AS kind,
       trim(regexp_extract(attrs, 'keyword=("[^"]*"|\S+)', 1), '"') AS keyword,
       regexp_extract(attrs, 'parent=([\w.\-]+)', 1) AS parent,
       regexp_extract(attrs, 'subject=([\w.\-]+)', 1) AS subject,
       regexp_extract(attrs, 'outcome=([\w.\-]+)', 1) AS outcome,
       regexp_extract(attrs, 'raises=([\w.\-]+)', 1) AS raises,
       regexp_extract(attrs, 'binds=([\w.\-]+)', 1) AS binds,
       regexp_extract(attrs, 'no_diag="([^"]*)"', 1) AS no_diag,
       string_split(regexp_extract(attrs, 'cond=([\w.\-,]+)', 1), ',') AS conds, body
FROM b WHERE op = 'add';
SELECT seq, count(*) AS entries, count(*) FILTER (WHERE kind = 'term') AS terms, count(*) FILTER (WHERE kind = 'rule') AS rules
FROM k GROUP BY seq ORDER BY seq;
CREATE TEMP TABLE refs AS
SELECT k.seq, k.key, u.ref
FROM k, unnest(list_concat(regexp_extract_all(k.body, '\]\[([\w.\-]+)\]', 1),
                           [k.parent, k.subject, k.outcome, k.raises, k.binds], k.conds)) AS u(ref)
WHERE u.ref <> '';
.print -- a rule that binds nothing, or binds something that is not a party (expect none)
SELECT r.key, r.binds FROM k r LEFT JOIN k p ON p.key = r.binds
WHERE r.kind = 'rule' AND (p.key IS NULL OR p.parent <> 'term.party');
.print -- a requirement or prohibition on a program, project or platform description with neither a diagnostic nor a no_diag reason (expect none)
SELECT key, regexp_extract(binds,'[^.]+$') AS party FROM k WHERE kind = 'rule' AND keyword IN ('SHALL', 'SHALL NOT')
  AND binds IN ('term.party.program', 'term.party.project', 'term.party.platform-description') AND raises = '' AND no_diag = '';
.print -- rules marked no_diag, with the reason
SELECT key, no_diag FROM k WHERE no_diag <> '';
.print -- rules by party
SELECT binds, count(*) AS rules, count(*) FILTER (WHERE raises <> '') AS with_diagnostic FROM k WHERE kind = 'rule' GROUP BY binds ORDER BY rules DESC;
.print -- references that resolve to nothing (expect none)
SELECT r.key, r.ref AS missing FROM refs r WHERE r.ref NOT IN (SELECT key FROM k);
.print -- references to something a LATER change set adds (expect none)
SELECT r.seq, r.key, r.ref, t.seq AS added_in FROM refs r JOIN k t ON t.key = r.ref WHERE t.seq > r.seq;
CREATE TEMP TABLE rel AS
SELECT seq, regexp_extract(attrs, 'from=([\w.\-]+)', 1) AS src, regexp_extract(attrs, 'kind=(\w+)', 1) AS kind,
       regexp_extract(attrs, 'to=([\w.\-]+)', 1) AS dst
FROM b WHERE op = 'relate';
.print -- a relation whose ends do not both exist by the time it is made (expect none)
SELECT r.src, r.kind, r.dst FROM rel r
WHERE NOT EXISTS (SELECT 1 FROM k WHERE k.key = r.src AND k.seq <= r.seq)
   OR NOT EXISTS (SELECT 1 FROM k WHERE k.key = r.dst AND k.seq <= r.seq);
.print -- exceptions, by the rule they are exceptions to
SELECT dst AS rule, src AS exception FROM rel WHERE kind = 'exception_to' ORDER BY 1, 2;
.print -- duplicate keys (expect none)
SELECT key, count(*) FROM k GROUP BY key HAVING count(*) > 1;
.print -- rule keyword against body; requirement keyword outside a rule (expect none)
SELECT key, kind, keyword FROM k
WHERE (kind = 'rule' AND regexp_extract_all(body, '\b(SHALL NOT|SHOULD NOT|SHALL|SHOULD|MAY)\b') <> [keyword])
   OR (kind <> 'rule' AND regexp_matches(body, '\b(SHALL|SHOULD|MAY)\b'));
.print -- a parent that is not the key minus its last segment, for terms (expect none)
SELECT key, parent FROM k
WHERE kind = 'term' AND parent LIKE 'term.%' AND parent <> regexp_replace(key, '\.[^.]+$', '');
.print -- a production whose key is not gram. plus its nonterminal, or that uses a nonterminal with no production here or earlier (expect none)
WITH g AS (
  SELECT seq, key, regexp_extract(body, '^\s*([a-z][a-z0-9\-]*)\s*:=', 1) AS lhs,
         regexp_replace(regexp_extract(body, '(?s):=(.*)', 1), '''[^'']*''|"[^"]*"|\[[^\]]*\]|\\p\{\w+\}', ' ', 'g') AS rhs
  FROM k WHERE kind = 'grammar'),
u AS (SELECT g.seq, g.key, unnest(regexp_extract_all(g.rhs, '[a-z][a-z0-9\-]*')) AS nt FROM g)
SELECT key, 'key is not gram.' || lhs AS problem FROM g WHERE key <> 'gram.' || lhs
UNION ALL
SELECT u.key, 'no production for: ' || u.nt FROM u WHERE NOT EXISTS (SELECT 1 FROM k d WHERE d.key = 'gram.' || u.nt)
UNION ALL
SELECT u.key, 'defined only in a later change set: ' || u.nt FROM u JOIN k d ON d.key = 'gram.' || u.nt WHERE d.seq > u.seq;
.print -- productions, and how many give the form of a term
SELECT count(*) AS productions, count(*) FILTER (WHERE subject <> '') AS give_the_form_of_a_term FROM k WHERE kind = 'grammar';
.print -- a term, or a whole tree of terms, that nothing outside it refers to (expect none)
WITH root AS (SELECT t.key FROM k t LEFT JOIN k p ON p.key = t.parent WHERE t.kind = 'term' AND coalesce(p.kind, '') <> 'term')
SELECT root.key AS unused, (SELECT count(*) FROM k m WHERE m.kind = 'term' AND starts_with(m.key, root.key || '.')) AS members_under_it
FROM root
WHERE NOT EXISTS (SELECT 1 FROM refs r
                  WHERE (r.ref = root.key OR starts_with(r.ref, root.key || '.'))
                    AND NOT (r.key = root.key OR starts_with(r.key, root.key || '.')));
.print -- the file-kind tree
WITH RECURSIVE t AS (
  SELECT key, 0 AS depth, key AS path FROM k WHERE key = 'term.type'
  UNION ALL SELECT c.key, t.depth + 1, t.path || '/' || c.key FROM k c JOIN t ON c.parent = t.key)
SELECT repeat('  ', depth) || regexp_extract(key, '[^.]+$') AS tree FROM t ORDER BY path;
