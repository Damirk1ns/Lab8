-- functions.sql

-- ============================================
-- ФУНКЦИЯ 1: Поиск по паттерну (части имени или телефона)
-- ============================================
-- RETURNS TABLE означает, что функция вернёт не одно значение,
-- а целую таблицу с колонками contact_name и phone_number
CREATE OR REPLACE FUNCTION search_by_pattern(p_pattern TEXT)
RETURNS TABLE(id INT, contact_name VARCHAR, phone_number VARCHAR)
AS $$
BEGIN
    -- RETURN QUERY — выполняем запрос и возвращаем его результат
    -- ILIKE — поиск без учёта регистра (Алия = алия = АЛИЯ)
    -- '%' || p_pattern || '%' — оборачиваем паттерн в %...%
    RETURN QUERY
        SELECT c.contact_id, c.contact_name, c.phone_number
        FROM contacts c
        WHERE c.contact_name ILIKE '%' || p_pattern || '%'
           OR c.phone_number ILIKE '%' || p_pattern || '%';
END;
$$ LANGUAGE plpgsql;


-- ============================================
-- ФУНКЦИЯ 2: Пагинация — получение данных по страницам
-- ============================================
-- p_limit  — сколько записей на странице (например, 10)
-- p_offset — сколько записей пропустить (страница 2 = offset 10)
CREATE OR REPLACE FUNCTION get_contacts_paginated(p_limit INT, p_offset INT)
RETURNS TABLE(id INT, contact_name VARCHAR, phone_number VARCHAR)
AS $$
BEGIN
    RETURN QUERY
        SELECT c.contact_id, c.contact_name, c.phone_number
        FROM contacts c
        ORDER BY c.contact_id   -- важно: без ORDER BY порядок не гарантирован
        LIMIT p_limit
        OFFSET p_offset;
END;
$$ LANGUAGE plpgsql;