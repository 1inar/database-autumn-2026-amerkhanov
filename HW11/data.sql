-- HW11: генерация тестовых данных для платформы поэтов
-- Создаём 1 000 пользователей и 300 000 стихотворений.
-- Итого добавляется 301 000 записей.

BEGIN;

INSERT INTO users (username, email, registration_date, bio)
SELECT
    'HW11 Пользователь ' || g,
    'hw11_user_' || g || '@example.com',
    DATE '2024-01-01' + (g % 1000),
    'Тестовый пользователь для эксперимента HW11'
FROM generate_series(1, 1000) AS g;

WITH hw11_authors AS (
    SELECT
        user_id,
        row_number() OVER (ORDER BY user_id) - 1 AS rn,
        count(*) OVER () AS cnt
    FROM users
    WHERE email LIKE 'hw11_user_%@example.com'
)
INSERT INTO poems (title, poem_text, publication_date, author_id)
SELECT
    CASE
        WHEN g % 10 = 0 THEN 'Любовь и строки ' || g
        ELSE 'Стихотворение номер ' || g
    END,
    CASE
        WHEN g % 5 = 0
            THEN 'Любовь проходит через строки этого тестового стихотворения номер ' || g
        ELSE 'Тестовый текст стихотворения для проверки производительности PostgreSQL номер ' || g
    END,
    DATE '2020-01-01' + (g % 2557),
    a.user_id
FROM generate_series(1, 300000) AS g
JOIN hw11_authors a
  ON a.rn = ((g - 1) % a.cnt);

COMMIT;
