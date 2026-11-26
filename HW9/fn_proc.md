# HW9 — Процедуры и функции PostgreSQL

## 1. Процедуры — 3 шт. 

### 1.1. Добавить стихотворение

```sql
CREATE OR REPLACE PROCEDURE add_poem(
    p_title varchar,
    p_text text,
    p_author_id integer
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO "Poem" (title, text, publication_date, author_id)
    VALUES (p_title, p_text, CURRENT_DATE, p_author_id);
END;
$$;
```
<img width="402" height="107" alt="image" src="https://github.com/user-attachments/assets/0ec532c3-87db-4610-9df3-c995ae09602f" />


### 1.2. Добавить комментарий к стихотворению

```sql
CREATE OR REPLACE PROCEDURE add_comment(
    p_text text,
    p_user_id integer,
    p_poem_id integer
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO "Comment" (text, created_at, user_id, poem_id)
    VALUES (p_text, CURRENT_TIMESTAMP, p_user_id, p_poem_id);
END;
$$;
```
<img width="422" height="127" alt="image" src="https://github.com/user-attachments/assets/1388147b-1c85-455d-8a09-14b3315973d0" />

### 1.3. Удалить стихотворение по ID

```sql
CREATE OR REPLACE PROCEDURE delete_poem(p_poem_id integer)
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM "Poem"
    WHERE id = p_poem_id;
END;
$$;
```
<img width="405" height="102" alt="image" src="https://github.com/user-attachments/assets/bee59047-f29e-40da-8daa-b0ce328191a0" />


### Запрос для просмотра всех процедур

```sql
SELECT
    p.proname AS procedure_name,
    pg_get_function_identity_arguments(p.oid) AS arguments
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = current_schema()
  AND p.prokind = 'p'
ORDER BY p.proname;
```
<img width="740" height="186" alt="image" src="https://github.com/user-attachments/assets/95fd1674-5810-48e2-81d0-7d369f0b88fe" />


## 2. Функции — 3 шт.

Функции возвращают значение и вызываются через `SELECT`.

### 2.1. Количество стихотворений автора

```sql
CREATE OR REPLACE FUNCTION count_author_poems(p_author_id integer)
RETURNS integer
LANGUAGE sql
AS $$
    SELECT COUNT(*)::integer
    FROM poems
    WHERE author_id = p_author_id;
$$;

SELECT count_author_poems(1);
```
<img width="316" height="138" alt="image" src="https://github.com/user-attachments/assets/a88ce86a-f943-48ab-9ccd-a772eb5f46eb" />


### 2.2. Средняя оценка стихотворения

```sql
CREATE OR REPLACE FUNCTION average_poem_rating(p_poem_id integer)
RETURNS numeric
LANGUAGE sql
AS $$
    SELECT AVG(score)
    FROM "ratings"
    WHERE poem_id = p_poem_id;
$$;

SELECT average_poem_rating(1);
```
<img width="301" height="142" alt="image" src="https://github.com/user-attachments/assets/003f8a7c-201f-4b5d-9ec8-2e1a9a4953dc" />


Если оценок ещё нет, функция вернёт `NULL`.

### 2.3. Имя автора стихотворения

```sql
CREATE OR REPLACE FUNCTION poem_author_name(p_poem_id integer)
RETURNS varchar
LANGUAGE sql
AS $$
    SELECT u.username
    FROM poems p
    JOIN users u ON u.user_id = p.author_id
    WHERE p.poem_id = p_poem_id;
$$;

SELECT poem_author_name(1);
```
<img width="325" height="120" alt="image" src="https://github.com/user-attachments/assets/9e055a5e-0c71-4c92-84f8-bca72c100759" />


Если стихотворение с таким ID отсутствует, результатом будет `NULL`.

## 3. Функции с переменными — 3 шт.

Эти функции написаны на PL/pgSQL и используют локальные переменные, объявленные в секции `DECLARE`.

### 3.1. Получить количество комментариев к стихотворению

```sql
CREATE OR REPLACE FUNCTION count_poem_comments(p_poem_id integer)
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
    v_count integer;
BEGIN
    SELECT COUNT(*)::integer
    INTO v_count
    FROM comments
    WHERE poem_id = p_poem_id;

    RETURN v_count;
END;
$$;

SELECT count_poem_comments(1);
```
<img width="382" height="167" alt="image" src="https://github.com/user-attachments/assets/16e8e104-db6c-411d-b901-8e62a60dff30" />

### 3.2. Получить рейтинг стихотворения с обработкой отсутствующих оценок

```sql
CREATE OR REPLACE FUNCTION poem_rating_or_zero(p_poem_id integer)
RETURNS numeric
LANGUAGE plpgsql
AS $$
DECLARE
    v_rating numeric;
BEGIN
    SELECT AVG(score)
    INTO v_rating
    FROM ratings
    WHERE poem_id = p_poem_id;

    RETURN COALESCE(v_rating, 0);
END;
$$;

SELECT poem_rating_or_zero(1);
```
<img width="297" height="107" alt="image" src="https://github.com/user-attachments/assets/0e960265-300e-4f99-8588-1cb7dcb5c357" />


### 3.3. Получить число жанров стихотворения

```sql
CREATE OR REPLACE FUNCTION count_poem_genres(p_poem_id integer)
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
    v_genres integer;
BEGIN
    SELECT COUNT(*)::integer
    INTO v_genres
    FROM poem_genres
    WHERE poem_id = p_poem_id;

    RETURN v_genres;
END;
$$;

SELECT count_poem_genres(1);
```
<img width="305" height="125" alt="image" src="https://github.com/user-attachments/assets/a7c7c9e1-8fbe-497e-ac82-dd32045eb83c" />


### Запрос для просмотра всех функций

```sql
SELECT
    p.proname AS function_name,
    pg_get_function_identity_arguments(p.oid) AS arguments,
    pg_get_function_result(p.oid) AS return_type
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = current_schema()
  AND p.prokind = 'f'
ORDER BY p.proname;
```
<img width="517" height="240" alt="image" src="https://github.com/user-attachments/assets/f3105ce6-fb51-440d-b20b-0a338420ab5e" />


Запрос выводит функции текущей схемы, в том числе встроенные/созданные ранее функции, если они находятся в этой схеме. Чтобы ограничить список только функциями из этой работы, можно добавить условие `p.proname IN (...)`.

## 4. Анонимный блок DO — 1 шт.

Блок `DO` выполняет PL/pgSQL-код один раз, без создания отдельной функции.

```sql
DO $$
DECLARE
    v_poem_total integer;
BEGIN
    SELECT COUNT(*)::integer
    INTO v_poem_total
    FROM poems;

    RAISE NOTICE 'Всего стихотворений в системе: %', v_poem_total;
END;
$$;
```
<img width="462" height="132" alt="image" src="https://github.com/user-attachments/assets/16cd6b67-aaeb-4ff0-9ac7-b74e488ef4dd" />


**Результат:** в Messages/Output появится сообщение с общим количеством стихотворений.

## 5. IF — 1 шт.

Функция определяет текстовую категорию по средней оценке стихотворения.

```sql
CREATE OR REPLACE FUNCTION poem_rating_status(p_poem_id integer)
RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
    v_avg numeric;
BEGIN
    SELECT AVG(score)
    INTO v_avg
    FROM ratings
    WHERE poem_id = p_poem_id;

    IF v_avg IS NULL THEN
        RETURN 'Пока нет оценок';
    ELSIF v_avg >= 4 THEN
        RETURN 'Высокая оценка';
    ELSE
        RETURN 'Оценка ниже 4';
    END IF;
END;
$$;

SELECT poem_rating_status(1);
```
<img width="325" height="175" alt="image" src="https://github.com/user-attachments/assets/7713ba0d-0439-4606-8ba5-1f9c722326a5" />


## 6. CASE — 1 шт.

Функция возвращает словесную оценку по числу баллов.

```sql
CREATE OR REPLACE FUNCTION rating_description(p_score integer)
RETURNS text
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN CASE
        WHEN p_score >= 5 THEN 'Отлично'
        WHEN p_score = 4 THEN 'Хорошо'
        WHEN p_score = 3 THEN 'Удовлетворительно'
        WHEN p_score BETWEEN 1 AND 2 THEN 'Низкая оценка'
        ELSE 'Некорректный балл'
    END;
END;
$$;

SELECT rating_description(5);
SELECT rating_description(3);
```
<img width="232" height="146" alt="image" src="https://github.com/user-attachments/assets/84d037ff-3f05-4bbb-bdf7-aba18d7f86f4" />


## 7. WHILE — 1 шт.

Функция демонстрирует цикл `WHILE`: суммирует числа от 1 до переданного значения.

```sql
CREATE OR REPLACE FUNCTION sum_to_n(p_n integer)
RETURNS bigint
LANGUAGE plpgsql
AS $$
DECLARE
    v_i integer := 1;
    v_sum bigint := 0;
BEGIN
    WHILE v_i <= p_n LOOP
        v_sum := v_sum + v_i;
        v_i := v_i + 1;
    END LOOP;

    RETURN v_sum;
END;
$$;

SELECT sum_to_n(5); -- результат: 15
```
<img width="232" height="163" alt="image" src="https://github.com/user-attachments/assets/7269ce09-7b2e-4725-91d2-04a2b340c2ff" />


## 8. EXCEPTION — 1 шт.

Функция пытается получить стихотворение. Если записи нет, обработчик исключения возвращает понятное сообщение.

```sql
CREATE OR REPLACE FUNCTION poem_title_or_message(p_poem_id integer)
RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
    v_title varchar;
BEGIN
    SELECT title
    INTO STRICT v_title
    FROM poems
    WHERE poem_id = p_poem_id;

    RETURN v_title;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'Стихотворение не найдено';
    WHEN TOO_MANY_ROWS THEN
        RETURN 'Найдено несколько стихотворений с таким ID';
END;
$$;

SELECT poem_title_or_message(1);
SELECT poem_title_or_message(-1);
```
<img width="327" height="106" alt="image" src="https://github.com/user-attachments/assets/32baf345-52b5-42b3-8c20-2fe2dfaa4e76" />

## 9. RAISE — 1 шт.

Функция проверяет допустимость балла и выдаёт исключение с помощью `RAISE EXCEPTION`, если значение вне диапазона 1–5.

```sql
CREATE OR REPLACE FUNCTION validate_rating(p_score integer)
RETURNS integer
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_score < 1 OR p_score > 5 THEN
        RAISE EXCEPTION 'Оценка должна быть от 1 до 5. Получено: %', p_score;
    END IF;

    RAISE NOTICE 'Оценка % допустима', p_score;
    RETURN p_score;
END;
$$;

SELECT validate_rating(5);  -- NOTICE и результат 5
SELECT validate_rating(10); -- ошибка EXCEPTION
```
<img width="753" height="196" alt="image" src="https://github.com/user-attachments/assets/cbdfd0a1-3755-4ff5-a058-dc750e4431bc" />


## 10. Проверка созданных объектов

Можно выполнить все запросы ниже после создания процедур и функций.

```sql
SELECT p.proname, pg_get_function_identity_arguments(p.oid) AS arguments
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = current_schema() AND p.prokind = 'p'
ORDER BY p.proname;

SELECT p.proname, pg_get_function_identity_arguments(p.oid) AS arguments,
       pg_get_function_result(p.oid) AS return_type
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = current_schema() AND p.prokind = 'f'
ORDER BY p.proname;
```
<img width="632" height="240" alt="image" src="https://github.com/user-attachments/assets/f23406d3-5ce4-4c0b-83c8-b330cef0b678" />

