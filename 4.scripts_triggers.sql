USE sotify;

DELIMITER //

-- R.N.04: Fecha de un album no puede ser posterior al dia de hoy
CREATE OR REPLACE TRIGGER trg_album_fecha_ins
BEFORE INSERT ON Album FOR EACH ROW
BEGIN
    IF NEW.fechaLanzamiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de publicación no es válida';
    END IF;
END//

CREATE OR REPLACE TRIGGER trg_album_fecha_upd
BEFORE UPDATE ON Album FOR EACH ROW
BEGIN
    IF NEW.fechaLanzamiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de publicación no es válida';
    END IF;
END//

-- R.N.04: Fecha de un album no puede ser posterior al dia de hoy
CREATE OR REPLACE TRIGGER trg_cancion_fecha_ins
BEFORE INSERT ON Cancion FOR EACH ROW
BEGIN
    IF NEW.fechaLanzamiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de lanzamiento no es válida';
    END IF;
END//

CREATE OR REPLACE TRIGGER trg_cancion_fecha_upd
BEFORE UPDATE ON Cancion FOR EACH ROW
BEGIN
    IF NEW.fechaLanzamiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de lanzamiento no es válida';
    END IF;
END//



-- R.N.09: un artista no puede seguirse a sí mismo
CREATE OR REPLACE TRIGGER trg_sigue_no_a_si_mismo
BEFORE INSERT ON Sigue FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM Artista
                WHERE id = NEW.artistaId AND clienteId = NEW.clienteId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un artista no puede seguirse a sí mismo';
    END IF;
END//



-- Un usuario no puede ser Cliente y Administrador
CREATE OR REPLACE TRIGGER trg_cliente_disjunto
BEFORE INSERT ON Cliente FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM Administrador WHERE usuarioId = NEW.usuarioId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario ya es administrador';
    END IF;
END//

CREATE OR REPLACE TRIGGER trg_administrador_disjunto
BEFORE INSERT ON Administrador FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM Cliente WHERE usuarioId = NEW.usuarioId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario ya es cliente';
    END IF;
END//



-- EP-06: no reproducir canciones deshabilitadas ni más segundos de los que duran
CREATE OR REPLACE TRIGGER trg_historial_valido
BEFORE INSERT ON HistorialReproduccion FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM Cancion
                WHERE id = NEW.cancionId AND habilitada = FALSE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La canción no está disponible';
    END IF;
    IF NEW.segundosEscuchados > (SELECT duracion FROM Cancion WHERE id = NEW.cancionId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Los segundos escuchados superan la duración';
    END IF;
END//

-- EP-06: no añadir canciones deshabilitadas a una lista
CREATE OR REPLACE TRIGGER trg_incluye_habilitada
BEFORE INSERT ON Incluye FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM Cancion
                WHERE id = NEW.cancionId AND habilitada = FALSE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La canción no está habilitada';
    END IF;
END//



-- multiplicidad 1..*: un álbum contiene al menos un artista
CREATE OR REPLACE TRIGGER trg_publica_minimo
BEFORE DELETE ON Publica FOR EACH ROW
BEGIN
    IF (SELECT COUNT(*) FROM Publica WHERE albumId = OLD.albumId) <= 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El álbum debe tener al menos un artista';
    END IF;
END//

-- multiplicidad 1..*: una canción contiene al menos un género
CREATE OR REPLACE TRIGGER trg_clasificaen_minimo
BEFORE DELETE ON ClasificaEn FOR EACH ROW
BEGIN
    IF (SELECT COUNT(*) FROM ClasificaEn WHERE cancionId = OLD.cancionId) <= 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La canción debe tener al menos un género';
    END IF;
END//

DELIMITER ;
