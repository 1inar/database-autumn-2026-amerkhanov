-- HW11: управление индексами

DROP INDEX IF EXISTS idx_hw11_poems_publication_date_btree;
DROP INDEX IF EXISTS idx_hw11_poems_author_id_btree;
DROP INDEX IF EXISTS idx_hw11_poems_text_btree;
DROP INDEX IF EXISTS idx_hw11_poems_title_pattern_btree;
DROP INDEX IF EXISTS idx_hw11_poems_author_id_hash;


-- ЭТАП 1. B-tree

CREATE INDEX idx_hw11_poems_publication_date_btree
    ON poems USING btree (publication_date);

CREATE INDEX idx_hw11_poems_author_id_btree
    ON poems USING btree (author_id);

-- Обычный B-tree по тексту не ускоряет LIKE '%подстрока%'.
-- Создаём его для демонстрации этого ограничения.

CREATE INDEX idx_hw11_poems_text_btree
    ON poems USING btree (poem_text);

-- text_pattern_ops позволяет B-tree обслуживать префиксный LIKE независимо от правил языковой сортировки (collation).
CREATE INDEX idx_hw11_poems_title_pattern_btree
    ON poems USING btree (title text_pattern_ops);

ANALYZE poems;

-- ЭТАП 2. Hash

DROP INDEX IF EXISTS idx_hw11_poems_publication_date_btree;
DROP INDEX IF EXISTS idx_hw11_poems_author_id_btree;
DROP INDEX IF EXISTS idx_hw11_poems_text_btree;
DROP INDEX IF EXISTS idx_hw11_poems_title_pattern_btree;

CREATE INDEX idx_hw11_poems_author_id_hash
    ON poems USING hash (author_id);

ANALYZE poems;


-- ЭТАП 3. Дополнительный составной индекс

DROP INDEX IF EXISTS idx_hw11_poems_author_id_hash;

CREATE INDEX idx_hw11_poems_author_date_btree
    ON poems USING btree (author_id, publication_date);

ANALYZE poems;

-- Дополнительный запрос для демонстрации составного индекса:
EXPLAIN (ANALYZE, BUFFERS)
SELECT poem_id, title, publication_date
FROM poems
WHERE author_id = (
    SELECT user_id
    FROM users
    WHERE email = 'hw11_user_500@example.com'
)
AND publication_date > DATE '2025-01-01';
