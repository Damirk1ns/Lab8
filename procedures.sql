-- procedures.sql

-- ============================================
-- ПРОЦЕДУРА 1: Upsert — вставить или обновить
-- ============================================
-- "Upsert" = UPDATE + INSERT
-- Если контакт с таким именем есть — обновляем телефон
-- Если нет — добавляем нового
CREATE OR REPLACE PROCEDURE upsert_contact(p_name VARCHAR, p_phone VARCHAR)
LANGUAGE plpgsql
AS $$
BEGIN
    -- EXISTS проверяет: есть ли хоть одна строка с таким именем?
    IF EXISTS (SELECT 1 FROM contacts WHERE contact_name = p_name) THEN
        UPDATE contacts
        SET phone_number = p_phone
        WHERE contact_name = p_name;
        RAISE NOTICE 'Contact "%" updated.', p_name;   -- RAISE NOTICE = вывод сообщения
    ELSE
        INSERT INTO contacts(contact_name, phone_number)
        VALUES (p_name, p_phone);
        RAISE NOTICE 'Contact "%" inserted.', p_name;
    END IF;
END;
$$;


-- ============================================
-- ПРОЦЕДУРА 2: Массовая вставка с валидацией телефона
-- ============================================
-- Принимает массивы имён и телефонов
-- Проверяет каждый телефон: начинается ли с + и содержит ли только цифры
-- Неверные данные — складывает в таблицу invalid_data и возвращает
CREATE OR REPLACE PROCEDURE bulk_insert_contacts(
    p_names  VARCHAR[],   -- массив имён: ARRAY['Алия', 'Боря']
    p_phones VARCHAR[]    -- массив телефонов: ARRAY['+77001234567', 'abc']
)
LANGUAGE plpgsql
AS $$
DECLARE
    i         INT;
    v_name    VARCHAR;
    v_phone   VARCHAR;
    v_invalid TEXT := '';   -- сюда будем собирать ошибки
BEGIN
    -- Создаём временную таблицу для невалидных данных (живёт только в этой сессии)
    CREATE TEMP TABLE IF NOT EXISTS invalid_data (
        bad_name  VARCHAR,
        bad_phone VARCHAR
    ) ON COMMIT DELETE ROWS;

    -- Цикл: i идёт от 1 до длины массива
    FOR i IN 1 .. array_length(p_names, 1) LOOP
        v_name  := p_names[i];
        v_phone := p_phones[i];

        -- Валидация телефона:
        -- ~ '^\\+[0-9]+$'  означает: начинается с +, далее только цифры
        IF v_phone ~ '^\+[0-9]+$' THEN
            -- Телефон валиден — делаем upsert
            CALL upsert_contact(v_name, v_phone);
        ELSE
            -- Телефон невалиден — сохраняем в таблицу ошибок
            INSERT INTO invalid_data(bad_name, bad_phone) VALUES (v_name, v_phone);
            RAISE NOTICE 'Invalid phone for "%": %', v_name, v_phone;
        END IF;
    END LOOP;
END;
$$;


-- ============================================
-- ПРОЦЕДУРА 3: Удаление по имени ИЛИ по телефону
-- ============================================
CREATE OR REPLACE PROCEDURE delete_contact(p_search VARCHAR)
LANGUAGE plpgsql
AS $$
DECLARE
    v_count INT;
BEGIN
    DELETE FROM contacts
    WHERE contact_name = p_search
       OR phone_number = p_search;

    -- GET DIAGNOSTICS — узнаём, сколько строк было удалено
    GET DIAGNOSTICS v_count = ROW_COUNT;

    IF v_count > 0 THEN
        RAISE NOTICE 'Deleted % contact(s) matching "%".', v_count, p_search;
    ELSE
        RAISE NOTICE 'No contact found matching "%".', p_search;
    END IF;
END;
$$;