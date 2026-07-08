CREATE OR REPLACE PACKAGE BOOK_OPERATIONS AS
    FUNCTION RAW_TO_XML(p_raw_data IN CLOB) RETURN CLOB;

    FUNCTION RAW_TO_JSON(p_raw_data IN CLOB) RETURN CLOB;

    PROCEDURE IMPORT_BOOKS(
        p_xml_data  IN CLOB,
        p_json_data IN CLOB
    );

    PROCEDURE GET_BOOKS(p_result OUT SYS_REFCURSOR);
END BOOK_OPERATIONS;
/

CREATE OR REPLACE PACKAGE BODY BOOK_OPERATIONS AS

    FUNCTION RAW_TO_XML(p_raw_data IN CLOB) RETURN CLOB IS
        v_xml CLOB;
    BEGIN
        v_xml := '<books>';

        FOR rec IN (
            SELECT REGEXP_SUBSTR(p_raw_data, '[^;]+', 1, LEVEL) AS book_row
            FROM dual
            CONNECT BY REGEXP_SUBSTR(p_raw_data, '[^;]+', 1, LEVEL) IS NOT NULL
        ) LOOP
            v_xml := v_xml ||
                     '<book>' ||
                     '<title>' || REGEXP_SUBSTR(rec.book_row, '[^|]+', 1, 1) || '</title>' ||
                     '<author>' || REGEXP_SUBSTR(rec.book_row, '[^|]+', 1, 2) || '</author>' ||
                     '<publisher>' || REGEXP_SUBSTR(rec.book_row, '[^|]+', 1, 3) || '</publisher>' ||
                     '</book>';
        END LOOP;

        v_xml := v_xml || '</books>';
        RETURN v_xml;
    END RAW_TO_XML;


    FUNCTION RAW_TO_JSON(p_raw_data IN CLOB) RETURN CLOB IS
        v_json CLOB;
        v_first BOOLEAN := TRUE;
    BEGIN
        v_json := '[';

        FOR rec IN (
            SELECT REGEXP_SUBSTR(p_raw_data, '[^;]+', 1, LEVEL) AS book_row
            FROM dual
            CONNECT BY REGEXP_SUBSTR(p_raw_data, '[^;]+', 1, LEVEL) IS NOT NULL
        ) LOOP
            IF NOT v_first THEN
                v_json := v_json || ',';
            END IF;

            v_json := v_json ||
                      '{"title":"' || REGEXP_SUBSTR(rec.book_row, '[^|]+', 1, 1) ||
                      '","author":"' || REGEXP_SUBSTR(rec.book_row, '[^|]+', 1, 2) ||
                      '","publisher":"' || REGEXP_SUBSTR(rec.book_row, '[^|]+', 1, 3) ||
                      '"}';

            v_first := FALSE;
        END LOOP;

        v_json := v_json || ']';
        RETURN v_json;
    END RAW_TO_JSON;


    PROCEDURE IMPORT_BOOKS(
        p_xml_data  IN CLOB,
        p_json_data IN CLOB
    ) IS
        v_author_id AUTHORS.ID%TYPE;
        v_publisher_id PUBLISHERS.ID%TYPE;
    BEGIN
        FOR rec IN (
            SELECT title, author, publisher
            FROM XMLTABLE(
                '/books/book'
                PASSING XMLTYPE(p_xml_data)
                COLUMNS
                    title     VARCHAR2(255) PATH 'title',
                    author    VARCHAR2(255) PATH 'author',
                    publisher VARCHAR2(255) PATH 'publisher'
            )
        ) LOOP
            IF rec.title IS NULL OR rec.author IS NULL OR rec.publisher IS NULL THEN
                RAISE_APPLICATION_ERROR(-20001, 'Book title, author, and publisher cannot be empty.');
            END IF;

            BEGIN
                INSERT INTO AUTHORS(name)
                VALUES (rec.author)
                RETURNING id INTO v_author_id;
            EXCEPTION
                WHEN DUP_VAL_ON_INDEX THEN
                    SELECT id INTO v_author_id
                    FROM AUTHORS
                    WHERE name = rec.author;
            END;

            BEGIN
                INSERT INTO PUBLISHERS(name)
                VALUES (rec.publisher)
                RETURNING id INTO v_publisher_id;
            EXCEPTION
                WHEN DUP_VAL_ON_INDEX THEN
                    SELECT id INTO v_publisher_id
                    FROM PUBLISHERS
                    WHERE name = rec.publisher;
            END;

            INSERT INTO BOOKS(title, author_id, publisher_id)
            VALUES (rec.title, v_author_id, v_publisher_id);
        END LOOP;

        FOR rec IN (
            SELECT title, author, publisher
            FROM JSON_TABLE(
                p_json_data,
                '$[*]'
                COLUMNS
                    title     VARCHAR2(255) PATH '$.title',
                    author    VARCHAR2(255) PATH '$.author',
                    publisher VARCHAR2(255) PATH '$.publisher'
            )
        ) LOOP
            NULL;
        END LOOP;

        COMMIT;

    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE_APPLICATION_ERROR(-20002, 'Import failed: ' || SQLERRM);
    END IMPORT_BOOKS;


    PROCEDURE GET_BOOKS(p_result OUT SYS_REFCURSOR) IS
    BEGIN
        OPEN p_result FOR
            SELECT
                b.id,
                b.title,
                a.name AS author_name,
                p.name AS publisher_name
            FROM BOOKS b
            JOIN AUTHORS a ON b.author_id = a.id
            JOIN PUBLISHERS p ON b.publisher_id = p.id
            ORDER BY b.id;
    END GET_BOOKS;

END BOOK_OPERATIONS;
/