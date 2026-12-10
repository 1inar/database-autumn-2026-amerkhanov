-- HW11: четыре запроса для EXPLAIN (ANALYZE, BUFFERS)

-- 1. Оператор > : диапазон по дате публикации
EXPLAIN (ANALYZE, BUFFERS)
SELECT poem_id, title, publication_date
FROM poems
WHERE publication_date > DATE '2025-01-01';

-- 2. Оператор = : точный поиск по автору
-- Пользователь создаётся скриптом data.sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT poem_id, title, author_id
FROM poems
WHERE author_id = (
    SELECT user_id
    FROM users
    WHERE email = 'hw11_user_500@example.com'
);

-- 3. LIKE с ведущим % : поиск подстроки
EXPLAIN (ANALYZE, BUFFERS)
SELECT poem_id, title
FROM poems
WHERE poem_text LIKE '%любовь%';

-- 4. LIKE с завершающим % : поиск по префиксу
EXPLAIN (ANALYZE, BUFFERS)
SELECT poem_id, title
FROM poems
WHERE title LIKE 'Любовь%';
