USE sotify;

-- CONSULTAS

-- RF01: canciones del catálogo con álbum y artistas
SELECT c.titulo AS cancion, al.titulo AS album,
       GROUP_CONCAT(ar.nombreArtistico ORDER BY ar.nombreArtistico SEPARATOR ', ') AS artistas,
       c.duracion AS duracion_segundos
FROM Cancion c
JOIN Album al ON al.id = c.albumId
LEFT JOIN Publica p ON p.albumId = al.id
LEFT JOIN Artista ar ON ar.id = p.artistaId
WHERE c.habilitada = TRUE
GROUP BY c.id, c.titulo, al.titulo, c.duracion
ORDER BY c.titulo;

-- RF01: álbumes disponibles
SELECT titulo, fechaLanzamiento, tipoAlbum
FROM Album
ORDER BY titulo;

-- RF01: artistas disponibles
SELECT nombreArtistico, pais
FROM Artista
ORDER BY nombreArtistico;

-- RF01: canciones de un álbum
SET @album = 'The Fame';
SELECT c.titulo, c.duracion
FROM Cancion c
JOIN Album al ON al.id = c.albumId
WHERE al.titulo = @album AND c.habilitada = TRUE
ORDER BY c.id;

-- RF01: canciones de un artista
SET @artista = 'Lady Gaga';
SELECT c.titulo AS cancion, al.titulo AS album
FROM Artista ar
JOIN Publica p ON p.artistaId = ar.id
JOIN Album al ON al.id = p.albumId
JOIN Cancion c ON c.albumId = al.id
WHERE ar.nombreArtistico = @artista AND c.habilitada = TRUE
ORDER BY al.titulo, c.id;

-- RF02: canciones por género
SET @genero = 'Pop';
SELECT g.nombre AS genero, c.titulo AS cancion
FROM Genero g
JOIN ClasificaEn ce ON ce.generoId = g.id
JOIN Cancion c ON c.id = ce.cancionId
WHERE g.nombre = @genero AND c.habilitada = TRUE
ORDER BY c.titulo;

-- RF03: buscar canciones, artistas y álbumes por nombre
SET @texto = 'a';
SELECT 'Canción' AS tipo, titulo AS nombre
FROM Cancion
WHERE titulo LIKE CONCAT('%', @texto, '%') AND habilitada = TRUE
UNION ALL
SELECT 'Artista', nombreArtistico
FROM Artista
WHERE nombreArtistico LIKE CONCAT('%', @texto, '%')
UNION ALL
SELECT 'Álbum', titulo
FROM Album
WHERE titulo LIKE CONCAT('%', @texto, '%')
ORDER BY tipo, nombre;

-- RF10: historial de un cliente, lo más reciente primero
SET @cliente = 1;
SELECT h.fechaHora, c.titulo AS cancion, h.segundosEscuchados
FROM HistorialReproduccion h
JOIN Cancion c ON c.id = h.cancionId
WHERE h.clienteId = @cliente
ORDER BY h.fechaHora DESC;

-- RI01: ficha de cada canción
SELECT c.titulo, c.duracion, c.fechaLanzamiento, al.titulo AS album,
       (SELECT GROUP_CONCAT(ar.nombreArtistico SEPARATOR ', ')
          FROM Publica p
          JOIN Artista ar ON ar.id = p.artistaId
         WHERE p.albumId = c.albumId) AS artistas,
       (SELECT COUNT(*)
          FROM HistorialReproduccion h
         WHERE h.cancionId = c.id) AS reproducciones,
       c.letra
FROM Cancion c
JOIN Album al ON al.id = c.albumId
ORDER BY c.titulo;

-- RI02: usuarios y su rol
SELECT u.nombre, u.correo, u.fechaRegistro,
       CASE
           WHEN ad.id IS NOT NULL THEN 'Administrador'
           WHEN ar.id IS NOT NULL THEN 'Artista'
           WHEN cl.id IS NOT NULL THEN 'Cliente'
           ELSE 'Sin rol'
       END AS rol
FROM Usuario u
LEFT JOIN Administrador ad ON ad.usuarioId = u.id
LEFT JOIN Cliente cl ON cl.usuarioId = u.id
LEFT JOIN Artista ar ON ar.clienteId = cl.id
ORDER BY u.nombre;

-- RI03: álbumes con sus artistas
SELECT al.titulo, al.portada, al.fechaLanzamiento,
       GROUP_CONCAT(ar.nombreArtistico SEPARATOR ', ') AS artistas
FROM Album al
LEFT JOIN Publica p ON p.albumId = al.id
LEFT JOIN Artista ar ON ar.id = p.artistaId
GROUP BY al.id, al.titulo, al.portada, al.fechaLanzamiento
ORDER BY al.titulo;

-- RI04: artistas con sus totales
SELECT u.nombre, ar.nombreArtistico, ar.pais,
       (SELECT COUNT(*)
          FROM Publica p
          JOIN Cancion c ON c.albumId = p.albumId
         WHERE p.artistaId = ar.id) AS canciones,
       (SELECT COUNT(*)
          FROM Publica p
         WHERE p.artistaId = ar.id) AS albumes,
       (SELECT COUNT(*)
          FROM Publica p
          JOIN Cancion c ON c.albumId = p.albumId
          JOIN HistorialReproduccion h ON h.cancionId = c.id
         WHERE p.artistaId = ar.id) AS reproducciones
FROM Artista ar
JOIN Cliente cl ON cl.id = ar.clienteId
JOIN Usuario u ON u.id = cl.usuarioId
ORDER BY ar.nombreArtistico;

-- RI05: listas con creador y número de canciones
SELECT l.nombre AS lista, u.nombre AS creador, COUNT(i.id) AS canciones
FROM ListaReproduccion l
JOIN Cliente cl ON cl.id = l.clienteId
JOIN Usuario u ON u.id = cl.usuarioId
LEFT JOIN Incluye i ON i.listaReproduccionId = l.id
GROUP BY l.id, l.nombre, u.nombre
ORDER BY l.nombre;

-- RI05: contenido de una lista
SET @lista = 1;
SELECT c.titulo, c.duracion
FROM Incluye i
JOIN Cancion c ON c.id = i.cancionId
WHERE i.listaReproduccionId = @lista
ORDER BY i.id;

-- CURSORES

DELIMITER //

-- Cursor 1: informe de artistas con sus totales
CREATE OR REPLACE PROCEDURE sp_informe_artistas()
BEGIN
    DECLARE v_id INT;
    DECLARE v_nombre VARCHAR(100);
    DECLARE fin BOOLEAN DEFAULT FALSE;
    DECLARE cur CURSOR FOR
        SELECT id, nombreArtistico FROM Artista ORDER BY nombreArtistico;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET fin = TRUE;

    CREATE OR REPLACE TEMPORARY TABLE tmp_artistas (
        artista VARCHAR(100), albumes INT, canciones INT, reproducciones INT);

    OPEN cur;
    bucle: LOOP
        FETCH cur INTO v_id, v_nombre;
        IF fin THEN
            LEAVE bucle;
        END IF;

        INSERT INTO tmp_artistas VALUES (
            v_nombre,
            (SELECT COUNT(*) FROM Publica WHERE artistaId = v_id),
            (SELECT COUNT(*) FROM Publica p
               JOIN Cancion c ON c.albumId = p.albumId
              WHERE p.artistaId = v_id),
            (SELECT COUNT(*) FROM Publica p
               JOIN Cancion c ON c.albumId = p.albumId
               JOIN HistorialReproduccion h ON h.cancionId = c.id
              WHERE p.artistaId = v_id));
    END LOOP;
    CLOSE cur;

    SELECT * FROM tmp_artistas;
    DROP TEMPORARY TABLE tmp_artistas;
END//

-- Cursor 2: resumen de las listas de un cliente
CREATE OR REPLACE PROCEDURE sp_resumen_listas_cliente(IN p_clienteId INT)
BEGIN
    DECLARE v_id INT;
    DECLARE v_nombre VARCHAR(100);
    DECLARE fin BOOLEAN DEFAULT FALSE;
    DECLARE cur CURSOR FOR
        SELECT id, nombre FROM ListaReproduccion
         WHERE clienteId = p_clienteId ORDER BY nombre;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET fin = TRUE;

    CREATE OR REPLACE TEMPORARY TABLE tmp_listas (
        lista VARCHAR(100), canciones INT, duracion_segundos INT);

    OPEN cur;
    bucle: LOOP
        FETCH cur INTO v_id, v_nombre;
        IF fin THEN
            LEAVE bucle;
        END IF;

        INSERT INTO tmp_listas
        SELECT v_nombre, COUNT(c.id), COALESCE(SUM(c.duracion), 0)
          FROM Incluye i
          JOIN Cancion c ON c.id = i.cancionId
         WHERE i.listaReproduccionId = v_id;
    END LOOP;
    CLOSE cur;

    SELECT * FROM tmp_listas;
    DROP TEMPORARY TABLE tmp_listas;
END//

-- Cursor 3: canción más escuchada de cada género
CREATE OR REPLACE PROCEDURE sp_top_cancion_por_genero()
BEGIN
    DECLARE v_id INT;
    DECLARE v_nombre VARCHAR(60);
    DECLARE fin BOOLEAN DEFAULT FALSE;
    DECLARE cur CURSOR FOR
        SELECT id, nombre FROM Genero ORDER BY nombre;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET fin = TRUE;

    CREATE OR REPLACE TEMPORARY TABLE tmp_top (
        genero VARCHAR(60), cancion VARCHAR(150), reproducciones INT);

    OPEN cur;
    bucle: LOOP
        FETCH cur INTO v_id, v_nombre;
        IF fin THEN
            LEAVE bucle;
        END IF;

        INSERT INTO tmp_top
        SELECT v_nombre, c.titulo, COUNT(h.id)
          FROM ClasificaEn ce
          JOIN Cancion c ON c.id = ce.cancionId
          JOIN HistorialReproduccion h ON h.cancionId = c.id
         WHERE ce.generoId = v_id
         GROUP BY c.id, c.titulo
         ORDER BY COUNT(h.id) DESC, c.titulo
         LIMIT 1;

        -- Un SELECT vacío dentro del bucle no debe cortar el cursor
        SET fin = FALSE;
    END LOOP;
    CLOSE cur;

    SELECT * FROM tmp_top;
    DROP TEMPORARY TABLE tmp_top;
END//

DELIMITER ;

CALL sp_informe_artistas();
CALL sp_resumen_listas_cliente(1);
CALL sp_top_cancion_por_genero();
