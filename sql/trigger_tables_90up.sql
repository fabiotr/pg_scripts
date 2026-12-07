SELECT 
	n.nspname       AS "Schema", 
	c.relname       AS "Table", 
	t.tgname        AS "Trigger", 
	CASE
		WHEN fn.nspname <> n.nspname THEN fn.nspname || '.' || p.proname
		ELSE p.proname
	END             AS "Function",
	CASE 
		WHEN (tgtype::int::bit(7) & b'0000001')::int = 0 THEN 'STATEMENT' 
		ELSE 'EACH ROW' 
	END             AS cond_row,
	COALESCE(
		CASE WHEN (tgtype::int::bit(7) & b'0000010')::int = 0 THEN NULL ELSE 'BEFORE' END,
		CASE WHEN (tgtype::int::bit(7) & b'0000010')::int = 0 THEN 'AFTER' ELSE NULL END,
		CASE WHEN (tgtype::int::bit(7) & b'1000000')::int = 0 THEN NULL ELSE 'INSTEAD' END,
    '')::text       AS cond_timing, 
    (CASE WHEN (tgtype::int::bit(7) & b'0000100')::int = 0 THEN '' ELSE ' INSERT' END) ||
    (CASE WHEN (tgtype::int::bit(7) & b'0001000')::int = 0 THEN '' ELSE ' DELETE' END) ||
    (CASE WHEN (tgtype::int::bit(7) & b'0010000')::int = 0 THEN '' ELSE ' UPDATE' END) ||
    (CASE WHEN (tgtype::int::bit(7) & b'0100000')::int = 0 THEN '' ELSE ' TRUNCATE' END)
                    AS cond_event,
	CASE tgenabled 
		WHEN 'O' THEN 'Origin'
		WHEN 'D' THEN 'Disabled'
		WHEN 'R' THEN 'Replica'
		WHEN 'A' THEN 'Always'
	END             AS "Enabled",
	CASE 
		WHEN tgdeferrable IS TRUE AND tginitdeferred IS TRUE  THEN 'initially deferred'
		WHEN tgdeferrable IS TRUE AND tginitdeferred IS FALSE THEN 'deferred'
	ELSE NULL 
	END             AS "Defer",
	string_agg(attname,', ') AS "Column"
FROM 
	pg_trigger t
	JOIN pg_proc p ON t.tgfoid = p.oid
	JOIN pg_namespace fn ON fn.oid = p.pronamespace
	JOIN pg_class c ON c.oid = t.tgrelid
	JOIN pg_namespace n ON n.oid = c.relnamespace
	LEFT JOIN pg_attribute a ON 
		a.attrelid = t.tgrelid AND
		a.attnum   = ANY(t.tgattr)
WHERE
	tgconstraint = 0 OR
	tgisinternal IS FALSE
GROUP BY n.nspname, c.relname, t.tgname, fn.nspname, p.proname, t.tgtype, t.tgenabled, t.tgdeferrable, t.tginitdeferred;
