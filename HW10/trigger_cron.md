# ДЗ: Триггеры и cron 

## 1. Триггеры

Создадим шесть триггеров. Они показывают работу `NEW`, `OLD`, `BEFORE`, `AFTER`, а также триггеров уровня строки (`FOR EACH ROW`) и уровня оператора (`FOR EACH STATEMENT`).

### 1.1. BEFORE INSERT, уровень строки: нормализация нового пользователя

```sql
CREATE OR REPLACE FUNCTION normalize_user_before_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.username := btrim(NEW.username);
    NEW.email := lower(btrim(NEW.email));

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_users_before_insert
BEFORE INSERT ON users
FOR EACH ROW
EXECUTE FUNCTION normalize_user_before_insert();
```

Проверка:

```sql
INSERT INTO users (username, email, bio)
VALUES ('  Test Poet  ', '  TEST@EXAMPLE.COM  ', 'Тестовый пользователь');

SELECT user_id, username, email
FROM users
WHERE email = 'test@example.com';
```
<img width="573" height="179" alt="image" src="https://github.com/user-attachments/assets/6c839df1-0a82-4362-9751-29fc3dddd0b3" />


### 1.2. BEFORE UPDATE, уровень строки: проверка изменения стихотворения

```sql
CREATE OR REPLACE FUNCTION check_poem_before_update()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.title := btrim(NEW.title);
    NEW.poem_text := btrim(NEW.poem_text);

    IF NEW.title = '' THEN
        RAISE EXCEPTION 'Название стихотворения не может быть пустым';
    END IF;

    IF NEW.author_id IS DISTINCT FROM OLD.author_id THEN
        RAISE EXCEPTION 'Нельзя менять автора уже созданного стихотворения';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_poems_before_update
BEFORE UPDATE ON poems
FOR EACH ROW
EXECUTE FUNCTION check_poem_before_update();
```

Проверка:

```sql
UPDATE poems
SET title = '  Новое название  '
WHERE poem_id = 1;

SELECT poem_id, title
FROM poems
WHERE poem_id = 1;
```
<img width="406" height="143" alt="image" src="https://github.com/user-attachments/assets/87518e1c-bfdb-4f98-a961-37b113e660bb" />

### 1.3. AFTER INSERT, уровень строки: логирование добавления оценки

```sql
CREATE OR REPLACE FUNCTION log_rating_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO rating_log (rating_id, action)
    VALUES (NEW.rating_id, 'INSERT');

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_ratings_after_insert
AFTER INSERT ON ratings
FOR EACH ROW
EXECUTE FUNCTION log_rating_insert();
```

Триггер срабатывает после вставки каждой строки в `ratings`. `NEW.rating_id` — идентификатор только что созданной оценки.

Проверка:

```sql
INSERT INTO ratings (score, user_id, poem_id)
VALUES (5, 1, 1);

SELECT *
FROM rating_log
ORDER BY log_id DESC;
```

### 1.4. AFTER UPDATE, уровень строки: логирование изменения оценки

```sql
CREATE OR REPLACE FUNCTION log_rating_update()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO rating_log (rating_id, action)
    VALUES (NEW.rating_id, 'UPDATE');

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_ratings_after_update
AFTER UPDATE ON ratings
FOR EACH ROW
EXECUTE FUNCTION log_rating_update();
```

Проверка:

```sql
UPDATE ratings
SET score = 4
WHERE rating_id = (
    SELECT MAX(rating_id)
    FROM ratings
);

SELECT *
FROM rating_log
ORDER BY log_id DESC;
```

### 1.5. AFTER INSERT, уровень оператора: запись о добавлении комментариев

Этот триггер срабатывает один раз на весь `INSERT`, даже если запрос добавил несколько комментариев. Таблица переходов `new_comments` содержит все добавленные строки.

```sql
CREATE OR REPLACE FUNCTION log_comments_insert_statement()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    inserted_count INTEGER;
BEGIN
    SELECT count(*)
    INTO inserted_count
    FROM new_comments;

    INSERT INTO system_events (event_name)
    VALUES (
        'Добавлено комментариев: ' || inserted_count
    );

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_comments_after_insert_statement
AFTER INSERT ON comments
REFERENCING NEW TABLE AS new_comments
FOR EACH STATEMENT
EXECUTE FUNCTION log_comments_insert_statement();
```

Проверка:

```sql
INSERT INTO comments (comment_text, user_id, poem_id)
VALUES
    ('Первый тестовый комментарий', 1, 1),
    ('Второй тестовый комментарий', 1, 1);

SELECT *
FROM system_events
ORDER BY event_id DESC;
```

### 1.6. AFTER DELETE, уровень оператора: запись об удалении комментариев

```sql
CREATE OR REPLACE FUNCTION log_comments_delete_statement()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    SELECT count(*)
    INTO deleted_count
    FROM old_comments;

    INSERT INTO system_events (event_name)
    VALUES (
        'Удалено комментариев: ' || deleted_count
    );

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_comments_after_delete_statement
AFTER DELETE ON comments
REFERENCING OLD TABLE AS old_comments
FOR EACH STATEMENT
EXECUTE FUNCTION log_comments_delete_statement();
```

Проверка:

```sql
DELETE FROM comments
WHERE comment_text LIKE '%тестовый комментарий%';

SELECT *
FROM system_events
ORDER BY event_id DESC;
```

---

## 2. Отображение списка триггеров

Запрос выводит пользовательские триггеры, их таблицы, момент срабатывания и уровень.

```sql
SELECT
    t.tgname AS trigger_name,
    c.relname AS table_name,
    pg_get_triggerdef(t.oid) AS trigger_definition
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND NOT t.tgisinternal
ORDER BY c.relname, t.tgname;
```

---

## 3. Cron: создание трёх заданий

### 3.1. Подключение расширения

```sql
CREATE EXTENSION IF NOT EXISTS pg_cron;
```

### 3.2. Cron № 1: очистка старого журнала оценок

Каждый день в 03:00 удаляем записи журнала оценок старше 180 дней.

```sql
SELECT cron.schedule(
    'cleanup-rating-log',
    '0 3 * * *',
    $$
        DELETE FROM rating_log
        WHERE log_time < CURRENT_TIMESTAMP - INTERVAL '180 days';
    $$
);
```

### 3.3. Cron № 2: очистка старых системных событий

Каждый день в 03:15 удаляем системные события старше 90 дней.

```sql
SELECT cron.schedule(
    'cleanup-system-events',
    '15 3 * * *',
    $$
        DELETE FROM system_events
        WHERE event_time < CURRENT_TIMESTAMP - INTERVAL '90 days';
    $$
);
```

### 3.4. Cron № 3: очистка журнала очистки

```sql
CREATE OR REPLACE FUNCTION cleanup_cache_log()
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM cache_cleanup
    WHERE cleanup_time < CURRENT_TIMESTAMP - INTERVAL '30 days';

    INSERT INTO cache_cleanup (cleanup_time)
    VALUES (CURRENT_TIMESTAMP);
END;
$$;
```

Планируем вызов функции каждый день в 03:30:

```sql
SELECT cron.schedule(
    'cleanup-cache-log',
    '30 3 * * *',
    'SELECT cleanup_cache_log();'
);
```

### 3.5. Просмотр созданных cron-заданий

```sql
SELECT
    jobid,
    jobname,
    schedule,
    command,
    database,
    username,
    active
FROM cron.job
ORDER BY jobid;
```
### 3.6. Просмотр истории выполнения cron-заданий

```sql
SELECT
    runid,
    jobid,
    job_pid,
    database,
    username,
    command,
    status,
    return_message,
    start_time,
    end_time
FROM cron.job_run_details
ORDER BY start_time DESC
LIMIT 20;
```

### 3.7. Ручной запуск задания для проверки

```sql
SELECT cron.run_job(
    (SELECT jobid
     FROM cron.job
     WHERE jobname = 'cleanup-rating-log')
);
```


