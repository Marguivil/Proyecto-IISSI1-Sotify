
USE sotify;

DELIMITER $$

DROP FUNCTION IF EXISTS fn_nombre_valido$$
CREATE FUNCTION fn_nombre_valido(p_nombre VARCHAR(255))
RETURNS BOOLEAN
DETERMINISTIC
BEGIN
    -- R.N.02: no nulo, no vacío y no formado solo por espacios
    RETURN p_nombre IS NOT NULL AND CHAR_LENGTH(TRIM(p_nombre)) > 0;
END$$

DROP FUNCTION IF EXISTS fn_es_administrador$$
CREATE FUNCTION fn_es_administrador(p_usuarioId INT)
RETURNS BOOLEAN
READS SQL DATA
BEGIN
    RETURN EXISTS (SELECT 1 FROM Administrador WHERE usuarioId = p_usuarioId);
END$$

DROP FUNCTION IF EXISTS fn_id_cliente$$
CREATE FUNCTION fn_id_cliente(p_usuarioId INT)
RETURNS INT
READS SQL DATA
BEGIN
    -- Devuelve NULL si el usuario no es cliente (p. ej. es administrador)
    RETURN (SELECT id FROM Cliente WHERE usuarioId = p_usuarioId);
END$$

DROP FUNCTION IF EXISTS fn_id_artista$$
CREATE FUNCTION fn_id_artista(p_usuarioId INT)
RETURNS INT
READS SQL DATA
BEGIN
    -- Devuelve NULL si el usuario no tiene perfil de artista
    RETURN (SELECT a.id
              FROM Artista a
              JOIN Cliente c ON c.id = a.clienteId
             WHERE c.usuarioId = p_usuarioId);
END$$

DROP FUNCTION IF EXISTS fn_es_artista$$
CREATE FUNCTION fn_es_artista(p_usuarioId INT)
RETURNS BOOLEAN
READS SQL DATA
BEGIN
    RETURN fn_id_artista(p_usuarioId) IS NOT NULL;
END$$

DROP FUNCTION IF EXISTS fn_puede_modificar_lista$$
CREATE FUNCTION fn_puede_modificar_lista(p_usuarioId INT, p_listaId INT)
RETURNS BOOLEAN
READS SQL DATA
BEGIN
    -- R.N.06: solo el propietario o un administrador
    RETURN fn_es_administrador(p_usuarioId)
        OR EXISTS (SELECT 1
                     FROM ListaReproduccion l
                     JOIN Cliente c ON c.id = l.clienteId
                    WHERE l.id = p_listaId
                      AND c.usuarioId = p_usuarioId);
END$$

DROP FUNCTION IF EXISTS fn_puede_publicar_como$$
CREATE FUNCTION fn_puede_publicar_como(p_usuarioId INT, p_artistaId INT)
RETURNS BOOLEAN
READS SQL DATA
BEGIN
    -- R.N.03: un administrador publica en nombre de cualquier artista;
    -- un artista solo en el suyo propio
    RETURN fn_es_administrador(p_usuarioId)
        OR COALESCE(fn_id_artista(p_usuarioId) = p_artistaId, FALSE);
END$$

DROP FUNCTION IF EXISTS fn_puede_publicar_en_album$$
CREATE FUNCTION fn_puede_publicar_en_album(p_usuarioId INT, p_albumId INT)
RETURNS BOOLEAN
READS SQL DATA
BEGIN
    -- R.N.03: administrador o artista que publica ese álbum
    RETURN fn_es_administrador(p_usuarioId)
        OR EXISTS (SELECT 1
                     FROM Publica p
                    WHERE p.albumId = p_albumId
                      AND p.artistaId = fn_id_artista(p_usuarioId));
END$$

DROP FUNCTION IF EXISTS fn_cancion_en_lista$$
CREATE FUNCTION fn_cancion_en_lista(p_listaId INT, p_cancionId INT)
RETURNS BOOLEAN
READS SQL DATA
BEGIN
    RETURN EXISTS (SELECT 1
                     FROM Incluye
                    WHERE listaReproduccionId = p_listaId
                      AND cancionId = p_cancionId);
END$$

DROP FUNCTION IF EXISTS fn_numero_canciones_lista$$
CREATE FUNCTION fn_numero_canciones_lista(p_listaId INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COUNT(*) FROM Incluye WHERE listaReproduccionId = p_listaId);
END$$

-- /duracionTotal de ListaReproduccion (segundos)
DROP FUNCTION IF EXISTS fn_duracion_total_lista$$
CREATE FUNCTION fn_duracion_total_lista(p_listaId INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COALESCE(SUM(c.duracion), 0)
              FROM Incluye i
              JOIN Cancion c ON c.id = i.cancionId
             WHERE i.listaReproduccionId = p_listaId);
END$$

-- /totalCanciones de Album
DROP FUNCTION IF EXISTS fn_total_canciones_album$$
CREATE FUNCTION fn_total_canciones_album(p_albumId INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COUNT(*) FROM Cancion WHERE albumId = p_albumId);
END$$

-- /numeroReproducciones de Cancion
DROP FUNCTION IF EXISTS fn_numero_reproducciones_cancion$$
CREATE FUNCTION fn_numero_reproducciones_cancion(p_cancionId INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COUNT(*) FROM HistorialReproduccion WHERE cancionId = p_cancionId);
END$$

-- /numCanciones de Artista
DROP FUNCTION IF EXISTS fn_num_canciones_artista$$
CREATE FUNCTION fn_num_canciones_artista(p_artistaId INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COUNT(*)
              FROM Publica p
              JOIN Cancion c ON c.albumId = p.albumId
             WHERE p.artistaId = p_artistaId);
END$$

-- /numAlbumes de Artista
DROP FUNCTION IF EXISTS fn_num_albumes_artista$$
CREATE FUNCTION fn_num_albumes_artista(p_artistaId INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COUNT(*) FROM Publica WHERE artistaId = p_artistaId);
END$$

-- /numTotRepro de Artista
DROP FUNCTION IF EXISTS fn_num_tot_repro_artista$$
CREATE FUNCTION fn_num_tot_repro_artista(p_artistaId INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COUNT(*)
              FROM Publica p
              JOIN Cancion c ON c.albumId = p.albumId
              JOIN HistorialReproduccion h ON h.cancionId = c.id
             WHERE p.artistaId = p_artistaId);
END$$

  
DROP PROCEDURE IF EXISTS sp_registrar_cliente$$
CREATE PROCEDURE sp_registrar_cliente(
    IN  p_nombre     VARCHAR(50),
    IN  p_correo     VARCHAR(100),
    IN  p_contrasena VARCHAR(255),
    OUT p_usuarioId  INT,
    OUT p_clienteId  INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- R.N.01: correo único
    IF EXISTS (SELECT 1 FROM Usuario WHERE correo = p_correo) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El correo electrónico ya está registrado';
    END IF;

    START TRANSACTION;
        INSERT INTO Usuario (nombre, correo, contrasena)
        VALUES (p_nombre, p_correo, p_contrasena);
        SET p_usuarioId = LAST_INSERT_ID();

        -- Jerarquía completa: todo usuario es Cliente o Administrador
        INSERT INTO Cliente (usuarioId) VALUES (p_usuarioId);
        SET p_clienteId = LAST_INSERT_ID();
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS sp_registrar_administrador$$
CREATE PROCEDURE sp_registrar_administrador(
    IN  p_nombre     VARCHAR(50),
    IN  p_correo     VARCHAR(100),
    IN  p_contrasena VARCHAR(255),
    OUT p_usuarioId  INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF EXISTS (SELECT 1 FROM Usuario WHERE correo = p_correo) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El correo electrónico ya está registrado';
    END IF;

    START TRANSACTION;
        INSERT INTO Usuario (nombre, correo, contrasena)
        VALUES (p_nombre, p_correo, p_contrasena);
        SET p_usuarioId = LAST_INSERT_ID();

        INSERT INTO Administrador (usuarioId) VALUES (p_usuarioId);
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS sp_convertir_en_artista$$
CREATE PROCEDURE sp_convertir_en_artista(
    IN  p_usuarioId       INT,
    IN  p_nombreArtistico VARCHAR(100),
    IN  p_biografia       TEXT,
    IN  p_pais            VARCHAR(60),
    OUT p_artistaId       INT)
BEGIN
    DECLARE v_clienteId INT;

    SET v_clienteId = fn_id_cliente(p_usuarioId);

    IF v_clienteId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Solo un cliente puede tener perfil de artista';
    END IF;

    IF fn_es_artista(p_usuarioId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El usuario ya tiene perfil de artista';
    END IF;

    IF NOT fn_nombre_valido(p_nombreArtistico) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El nombre artístico no puede estar vacío';
    END IF;

    INSERT INTO Artista (clienteId, nombreArtistico, biografia, pais)
    VALUES (v_clienteId, p_nombreArtistico, p_biografia, p_pais);
    SET p_artistaId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS sp_alternar_modo_aleatorio$$
CREATE PROCEDURE sp_alternar_modo_aleatorio(
    IN p_usuarioId INT,
    IN p_activo    BOOLEAN)
BEGIN
    DECLARE v_clienteId INT;
    SET v_clienteId = fn_id_cliente(p_usuarioId);

    IF v_clienteId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Solo los clientes tienen modo aleatorio';
    END IF;

    UPDATE Cliente SET modoAleatorioActivo = p_activo WHERE id = v_clienteId;
END$$



DROP PROCEDURE IF EXISTS sp_crear_lista$$
CREATE PROCEDURE sp_crear_lista(
    IN  p_usuarioId      INT,
    IN  p_nombre         VARCHAR(100),
    IN  p_tipoPrivacidad VARCHAR(15),
    OUT p_listaId        INT)
BEGIN
    DECLARE v_clienteId INT;
    SET v_clienteId = fn_id_cliente(p_usuarioId);

    IF v_clienteId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Solo un cliente registrado puede crear listas';
    END IF;

    -- R.N.02 
    IF NOT fn_nombre_valido(p_nombre) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El nombre de la lista no puede estar vacío';
    END IF;

    INSERT INTO ListaReproduccion (clienteId, nombre, tipoPrivacidad)
    VALUES (v_clienteId, p_nombre, COALESCE(p_tipoPrivacidad, 'PRIVADA'));
    SET p_listaId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS sp_renombrar_lista$$
CREATE PROCEDURE sp_renombrar_lista(
    IN p_usuarioId INT,
    IN p_listaId   INT,
    IN p_nombre    VARCHAR(100))
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ListaReproduccion WHERE id = p_listaId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La lista no existe';
    END IF;

    -- R.N.06 
    IF NOT fn_puede_modificar_lista(p_usuarioId, p_listaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No tienes permiso para modificar esta lista';
    END IF;

    -- R.N.02
    IF NOT fn_nombre_valido(p_nombre) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El nombre de la lista no puede estar vacío';
    END IF;

    UPDATE ListaReproduccion SET nombre = p_nombre WHERE id = p_listaId;
END$$

DROP PROCEDURE IF EXISTS sp_eliminar_lista$$
CREATE PROCEDURE sp_eliminar_lista(
    IN p_usuarioId INT,
    IN p_listaId   INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ListaReproduccion WHERE id = p_listaId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La lista no existe';
    END IF;

    -- R.N.06
    IF NOT fn_puede_modificar_lista(p_usuarioId, p_listaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No tienes permiso para eliminar esta lista';
    END IF;

    -- R.N.08: el ON DELETE CASCADE solo borra los enlaces de Incluye;
    DELETE FROM ListaReproduccion WHERE id = p_listaId;
END$$

DROP PROCEDURE IF EXISTS sp_anadir_cancion_lista$$
CREATE PROCEDURE sp_anadir_cancion_lista(
    IN p_usuarioId INT,
    IN p_listaId   INT,
    IN p_cancionId INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ListaReproduccion WHERE id = p_listaId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La lista no existe';
    END IF;

    -- R.N.06 
    IF NOT fn_puede_modificar_lista(p_usuarioId, p_listaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No tienes permiso para modificar esta lista';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Cancion WHERE id = p_cancionId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La canción no existe en el catálogo';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Cancion WHERE id = p_cancionId AND habilitada = TRUE) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La canción no está habilitada';
    END IF;

    -- R.N.05: si ya está en la lista se omite (no se duplica)
    IF NOT fn_cancion_en_lista(p_listaId, p_cancionId) THEN
        INSERT INTO Incluye (listaReproduccionId, cancionId)
        VALUES (p_listaId, p_cancionId);
    END IF;
END$$

DROP PROCEDURE IF EXISTS sp_anadir_album_lista$$
CREATE PROCEDURE sp_anadir_album_lista(
    IN p_usuarioId INT,
    IN p_listaId   INT,
    IN p_albumId   INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF NOT EXISTS (SELECT 1 FROM ListaReproduccion WHERE id = p_listaId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La lista no existe';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Album WHERE id = p_albumId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El álbum no existe';
    END IF;

    -- R.N.06
    IF NOT fn_puede_modificar_lista(p_usuarioId, p_listaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No tienes permiso para modificar esta lista';
    END IF;

    -- R.N.07
    IF (SELECT COUNT(*) FROM Cancion 
         WHERE albumId = p_albumId AND habilitada = TRUE) < 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El álbum está vacío: no se puede añadir a la lista';
    END IF;

    START TRANSACTION;
        -- R.N.05
        INSERT INTO Incluye (listaReproduccionId, cancionId)
        SELECT p_listaId, c.id
          FROM Cancion c
         WHERE c.albumId = p_albumId
           AND c.habilitada = TRUE
           AND NOT EXISTS (SELECT 1
                             FROM Incluye i
                            WHERE i.listaReproduccionId = p_listaId
                              AND i.cancionId = c.id)
         ORDER BY c.id;
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS sp_quitar_cancion_lista$$
CREATE PROCEDURE sp_quitar_cancion_lista(
    IN p_usuarioId INT,
    IN p_listaId   INT,
    IN p_cancionId INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ListaReproduccion WHERE id = p_listaId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La lista no existe';
    END IF;

    -- R.N.06
    IF NOT fn_puede_modificar_lista(p_usuarioId, p_listaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No tienes permiso para modificar esta lista';
    END IF;

    -- R.N.08 
    DELETE FROM Incluye
     WHERE listaReproduccionId = p_listaId
       AND cancionId = p_cancionId;
END$$


DROP PROCEDURE IF EXISTS sp_seguir_artista$$
CREATE PROCEDURE sp_seguir_artista(
    IN p_usuarioId INT,
    IN p_artistaId INT)
BEGIN
    DECLARE v_clienteId INT;
    SET v_clienteId = fn_id_cliente(p_usuarioId);

    IF v_clienteId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Solo un cliente registrado puede seguir artistas';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Artista WHERE id = p_artistaId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El artista no existe';
    END IF;

    -- R.N.09 
    IF fn_id_artista(p_usuarioId) = p_artistaId THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Un artista no puede seguirse a sí mismo';
    END IF;

    -- R.N.09 (
    IF EXISTS (SELECT 1 FROM Sigue
                WHERE clienteId = v_clienteId AND artistaId = p_artistaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Ya sigues a este artista';
    END IF;

    INSERT INTO Sigue (clienteId, artistaId) VALUES (v_clienteId, p_artistaId);
END$$

DROP PROCEDURE IF EXISTS sp_dejar_de_seguir_artista$$
CREATE PROCEDURE sp_dejar_de_seguir_artista(
    IN p_usuarioId INT,
    IN p_artistaId INT)
BEGIN
    DELETE FROM Sigue
     WHERE clienteId = fn_id_cliente(p_usuarioId)
       AND artistaId = p_artistaId;
END$$



DROP PROCEDURE IF EXISTS sp_crear_genero$$
CREATE PROCEDURE sp_crear_genero(
    IN  p_usuarioId   INT,
    IN  p_nombre      VARCHAR(60),
    IN  p_descripcion VARCHAR(255),
    OUT p_generoId    INT)
BEGIN
    IF NOT fn_es_administrador(p_usuarioId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Solo un administrador puede crear géneros';
    END IF;

    IF NOT fn_nombre_valido(p_nombre) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El nombre del género no puede estar vacío';
    END IF;

    INSERT INTO Genero (nombre, descripcion) VALUES (p_nombre, p_descripcion);
    SET p_generoId = LAST_INSERT_ID();
END$$

DROP PROCEDURE IF EXISTS sp_publicar_album$$
CREATE PROCEDURE sp_publicar_album(
    IN  p_usuarioId        INT,
    IN  p_artistaId        INT,
    IN  p_titulo           VARCHAR(150),
    IN  p_fechaLanzamiento DATE,
    IN  p_portada          VARCHAR(255),
    IN  p_tipoAlbum        VARCHAR(15),
    OUT p_albumId          INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- R.N.03
    IF NOT fn_puede_publicar_como(p_usuarioId, p_artistaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Permisos insuficientes para publicar álbumes';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Artista WHERE id = p_artistaId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El artista no existe';
    END IF;

    -- R.N.04
    IF p_fechaLanzamiento IS NULL OR p_fechaLanzamiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha de publicación no es válida';
    END IF;

    START TRANSACTION;
        INSERT INTO Album (titulo, fechaLanzamiento, portada, tipoAlbum)
        VALUES (p_titulo, p_fechaLanzamiento, p_portada,
                COALESCE(p_tipoAlbum, 'ESTANDAR'));
        SET p_albumId = LAST_INSERT_ID();

        INSERT INTO Publica (artistaId, albumId) VALUES (p_artistaId, p_albumId);
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS sp_anadir_artista_a_album$$
CREATE PROCEDURE sp_anadir_artista_a_album(
    IN p_usuarioId INT,
    IN p_albumId   INT,
    IN p_artistaId INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Album WHERE id = p_albumId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El álbum no existe';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Artista WHERE id = p_artistaId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El artista no existe';
    END IF;

    IF NOT fn_puede_publicar_en_album(p_usuarioId, p_albumId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Permisos insuficientes sobre este álbum';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Publica
                    WHERE artistaId = p_artistaId AND albumId = p_albumId) THEN
        INSERT INTO Publica (artistaId, albumId) VALUES (p_artistaId, p_albumId);
    END IF;
END$$

DROP PROCEDURE IF EXISTS sp_crear_cancion$$
CREATE PROCEDURE sp_crear_cancion(
    IN  p_usuarioId        INT,
    IN  p_albumId          INT,
    IN  p_titulo           VARCHAR(150),
    IN  p_fechaLanzamiento DATE,
    IN  p_duracion         INT,
    IN  p_letra            TEXT,
    IN  p_generoId         INT,
    OUT p_cancionId        INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF NOT EXISTS (SELECT 1 FROM Album WHERE id = p_albumId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El álbum no existe';
    END IF;

    -- R.N.03
    IF NOT fn_puede_publicar_en_album(p_usuarioId, p_albumId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Permisos insuficientes para registrar canciones';
    END IF;

    -- R.N.04: duración > 0
    IF p_duracion IS NULL OR p_duracion <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La duración no es válida';
    END IF;

    -- R.N.04: fecha de lanzamiento no posterior a hoy
    IF p_fechaLanzamiento IS NULL OR p_fechaLanzamiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha de lanzamiento no es válida';
    END IF;

    -- Cancion clasificaEn 1..* Genero: se exige al menos un género
    IF NOT EXISTS (SELECT 1 FROM Genero WHERE id = p_generoId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Debe indicarse un género existente';
    END IF;

    START TRANSACTION;
        INSERT INTO Cancion (albumId, titulo, fechaLanzamiento, duracion, letra)
        VALUES (p_albumId, p_titulo, p_fechaLanzamiento, p_duracion, p_letra);
        SET p_cancionId = LAST_INSERT_ID();

        INSERT INTO ClasificaEn (cancionId, generoId)
        VALUES (p_cancionId, p_generoId);
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS sp_clasificar_cancion$$
CREATE PROCEDURE sp_clasificar_cancion(
    IN p_usuarioId INT,
    IN p_cancionId INT,
    IN p_generoId  INT)
BEGIN
    DECLARE v_albumId INT;
    SET v_albumId = (SELECT albumId FROM Cancion WHERE id = p_cancionId);

    IF v_albumId IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La canción no existe';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Genero WHERE id = p_generoId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El género no existe';
    END IF;

    IF NOT fn_puede_publicar_en_album(p_usuarioId, v_albumId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Permisos insuficientes sobre esta canción';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM ClasificaEn
                    WHERE cancionId = p_cancionId AND generoId = p_generoId) THEN
        INSERT INTO ClasificaEn (cancionId, generoId)
        VALUES (p_cancionId, p_generoId);
    END IF;
END$$

DROP PROCEDURE IF EXISTS sp_habilitar_cancion$$
CREATE PROCEDURE sp_habilitar_cancion(
    IN p_usuarioId  INT,
    IN p_cancionId  INT,
    IN p_habilitada BOOLEAN)
BEGIN
    DECLARE v_albumId INT;
    SET v_albumId = (SELECT albumId FROM Cancion WHERE id = p_cancionId);

    IF v_albumId IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La canción no existe';
    END IF;

    IF NOT fn_puede_publicar_en_album(p_usuarioId, v_albumId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Permisos insuficientes sobre esta canción';
    END IF;

    UPDATE Cancion SET habilitada = p_habilitada WHERE id = p_cancionId;
END$$


DROP PROCEDURE IF EXISTS sp_registrar_reproduccion$$
CREATE PROCEDURE sp_registrar_reproduccion(
    IN p_usuarioId INT,
    IN p_cancionId INT,
    IN p_segundos  INT)
BEGIN
    DECLARE v_clienteId INT;
    DECLARE v_duracion  INT;
    DECLARE v_habilitada BOOLEAN;

    SET v_clienteId = fn_id_cliente(p_usuarioId);

    IF v_clienteId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Solo un cliente registrado tiene historial';
    END IF;

    SELECT duracion, habilitada INTO v_duracion, v_habilitada
      FROM Cancion WHERE id = p_cancionId;

    IF v_duracion IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La canción no existe en el catálogo';
    END IF;

    -- EP-06: solo se reproducen canciones habilitadas
    IF v_habilitada = FALSE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La canción no está disponible';
    END IF;

    IF p_segundos IS NULL OR p_segundos < 0 OR p_segundos > v_duracion THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Los segundos escuchados no son válidos';
    END IF;

    INSERT INTO HistorialReproduccion (clienteId, cancionId, segundosEscuchados)
    VALUES (v_clienteId, p_cancionId, p_segundos);
END$$

-- R.F.05: devuelve las canciones de la lista para reproducir; si el cliente

DROP PROCEDURE IF EXISTS sp_reproducir_lista$$
CREATE PROCEDURE sp_reproducir_lista(
    IN p_usuarioId INT,
    IN p_listaId   INT)
BEGIN
    DECLARE v_privacidad VARCHAR(15);
    DECLARE v_aleatorio  BOOLEAN DEFAULT FALSE;

    SET v_privacidad = (SELECT tipoPrivacidad FROM ListaReproduccion WHERE id = p_listaId);

    IF v_privacidad IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La lista no existe';
    END IF;

    -- Las listas privadas solo las reproduce su propietario o un administrador
    IF v_privacidad = 'PRIVADA'
       AND NOT fn_puede_modificar_lista(p_usuarioId, p_listaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La lista es privada';
    END IF;

    SET v_aleatorio = COALESCE(
        (SELECT modoAleatorioActivo FROM Cliente WHERE usuarioId = p_usuarioId), FALSE);

    IF v_aleatorio THEN
        SELECT c.id AS cancionId, c.titulo, c.duracion
          FROM Incluye i
          JOIN Cancion c ON c.id = i.cancionId
         WHERE i.listaReproduccionId = p_listaId
           AND c.habilitada = TRUE
         ORDER BY RAND();
    ELSE
        SELECT c.id AS cancionId, c.titulo, c.duracion
          FROM Incluye i
          JOIN Cancion c ON c.id = i.cancionId
         WHERE i.listaReproduccionId = p_listaId
           AND c.habilitada = TRUE
         ORDER BY i.id;
    END IF;
END$$

-- R.F.04: siguiente canción de la lista (vuelve a la primera tras la última)
DROP PROCEDURE IF EXISTS sp_cancion_siguiente$$
CREATE PROCEDURE sp_cancion_siguiente(
    IN p_listaId   INT,
    IN p_cancionId INT)
BEGIN
    DECLARE v_enlaceId INT;

    SET v_enlaceId = (SELECT id FROM Incluye
                       WHERE listaReproduccionId = p_listaId AND cancionId = p_cancionId);

    IF v_enlaceId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La canción no pertenece a la lista';
    END IF;

    SELECT c.id AS cancionId, c.titulo, c.duracion
      FROM Incluye i
      JOIN Cancion c ON c.id = i.cancionId
     WHERE i.listaReproduccionId = p_listaId
       AND c.habilitada = TRUE
     ORDER BY (i.id <= v_enlaceId), i.id   -- primero las posteriores, luego da la vuelta
     LIMIT 1;
END$$

-- R.F.04: canción anterior de la lista (vuelve a la última desde la primera)
DROP PROCEDURE IF EXISTS sp_cancion_anterior$$
CREATE PROCEDURE sp_cancion_anterior(
    IN p_listaId   INT,
    IN p_cancionId INT)
BEGIN
    DECLARE v_enlaceId INT;

    SET v_enlaceId = (SELECT id FROM Incluye
                       WHERE listaReproduccionId = p_listaId AND cancionId = p_cancionId);

    IF v_enlaceId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La canción no pertenece a la lista';
    END IF;

    SELECT c.id AS cancionId, c.titulo, c.duracion
      FROM Incluye i
      JOIN Cancion c ON c.id = i.cancionId
     WHERE i.listaReproduccionId = p_listaId
       AND c.habilitada = TRUE
     ORDER BY (i.id >= v_enlaceId), i.id DESC
     LIMIT 1;
END$$

DELIMITER ;
