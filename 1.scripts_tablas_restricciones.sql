

CREATE DATABASE IF NOT EXISTS sotify;
USE sotify;

SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS ClasificaEn;
DROP TABLE IF EXISTS Publica;
DROP TABLE IF EXISTS Incluye;
DROP TABLE IF EXISTS Sigue;
DROP TABLE IF EXISTS HistorialReproduccion;
DROP TABLE IF EXISTS Genero;
DROP TABLE IF EXISTS Cancion;
DROP TABLE IF EXISTS Album;
DROP TABLE IF EXISTS ListaReproduccion;
DROP TABLE IF EXISTS Artista;
DROP TABLE IF EXISTS Cliente;
DROP TABLE IF EXISTS Administrador;
DROP TABLE IF EXISTS Usuario;

SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE Usuario (
    id            INT           NOT NULL AUTO_INCREMENT,
    nombre        VARCHAR(50)   NOT NULL,
    correo        VARCHAR(100)  NOT NULL,
    contrasena    VARCHAR(255)  NOT NULL,
    fechaRegistro DATE          NOT NULL DEFAULT (CURRENT_DATE),

    CONSTRAINT pk_usuario PRIMARY KEY (id),
    -- R.N.01: no pueden existir dos cuentas con el mismo correo
    CONSTRAINT uq_usuario_correo UNIQUE (correo),
    CONSTRAINT ck_usuario_nombre_no_vacio
        CHECK (CHAR_LENGTH(TRIM(nombre)) > 0),
    CONSTRAINT ck_usuario_correo_formato
        CHECK (correo REGEXP '^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$'),
    CONSTRAINT ck_usuario_contrasena_longitud
        CHECK (CHAR_LENGTH(contrasena) >= 8)
) ENGINE = InnoDB;


CREATE TABLE Administrador (
    id        INT NOT NULL AUTO_INCREMENT,
    usuarioId INT NOT NULL,

    CONSTRAINT pk_administrador PRIMARY KEY (id),
    CONSTRAINT uq_administrador_usuario UNIQUE (usuarioId),
    CONSTRAINT fk_administrador_usuario FOREIGN KEY (usuarioId)
        REFERENCES Usuario (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;



CREATE TABLE Cliente (
    id                  INT     NOT NULL AUTO_INCREMENT,
    usuarioId           INT     NOT NULL,
    modoAleatorioActivo BOOLEAN NOT NULL DEFAULT FALSE,

    CONSTRAINT pk_cliente PRIMARY KEY (id),
    CONSTRAINT uq_cliente_usuario UNIQUE (usuarioId),
    CONSTRAINT fk_cliente_usuario FOREIGN KEY (usuarioId)
        REFERENCES Usuario (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;


CREATE TABLE Artista (
    id              INT          NOT NULL AUTO_INCREMENT,
    clienteId       INT          NOT NULL,
    nombreArtistico VARCHAR(100) NOT NULL,
    biografia       TEXT         NULL,
    pais            VARCHAR(60)  NULL,

    CONSTRAINT pk_artista PRIMARY KEY (id),
    CONSTRAINT uq_artista_cliente UNIQUE (clienteId),
    CONSTRAINT uq_artista_nombreartistico UNIQUE (nombreArtistico),
    CONSTRAINT ck_artista_nombreartistico_no_vacio
        CHECK (CHAR_LENGTH(TRIM(nombreArtistico)) > 0),
    CONSTRAINT fk_artista_cliente FOREIGN KEY (clienteId)
        REFERENCES Cliente (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;


CREATE TABLE ListaReproduccion (
    id             INT          NOT NULL AUTO_INCREMENT,
    clienteId      INT          NOT NULL,   -- único propietario (R.N.06)
    nombre         VARCHAR(100) NOT NULL,
    fechaCreacion  DATE         NOT NULL DEFAULT (CURRENT_DATE),
    tipoPrivacidad VARCHAR(15)  NOT NULL DEFAULT 'PRIVADA',

    CONSTRAINT pk_listareproduccion PRIMARY KEY (id),
    -- R.N.02: nombre no vacío ni formado solo por espacios
    CONSTRAINT ck_lista_nombre_no_vacio
        CHECK (CHAR_LENGTH(TRIM(nombre)) > 0),
    CONSTRAINT ck_lista_tipoprivacidad
        CHECK (tipoPrivacidad IN ('PUBLICA', 'PRIVADA', 'COLABORATIVA')),
    CONSTRAINT fk_lista_cliente FOREIGN KEY (clienteId)
        REFERENCES Cliente (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;



CREATE TABLE Album (
    id               INT          NOT NULL AUTO_INCREMENT,
    titulo           VARCHAR(150) NOT NULL,
    fechaLanzamiento DATE         NOT NULL,
    portada          VARCHAR(255) NULL,
    tipoAlbum        VARCHAR(15)  NOT NULL DEFAULT 'ESTANDAR',

    CONSTRAINT pk_album PRIMARY KEY (id),
    CONSTRAINT ck_album_titulo_no_vacio
        CHECK (CHAR_LENGTH(TRIM(titulo)) > 0),
    CONSTRAINT ck_album_tipoalbum
        CHECK (tipoAlbum IN ('ESTANDAR', 'SINGLE', 'RECOPILATORIO'))
    -- R.N.04 (fechaLanzamiento <= CURDATE()): no expresable en CHECK en
) ENGINE = InnoDB;



CREATE TABLE Cancion (
    id               INT          NOT NULL AUTO_INCREMENT,
    albumId          INT          NOT NULL,
    titulo           VARCHAR(150) NOT NULL,
    fechaLanzamiento DATE         NOT NULL,
    duracion         INT          NOT NULL,   -- en segundos
    letra            TEXT         NULL,
    habilitada       BOOLEAN      NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_cancion PRIMARY KEY (id),
    CONSTRAINT ck_cancion_titulo_no_vacio
        CHECK (CHAR_LENGTH(TRIM(titulo)) > 0),
    -- R.N.04: duración estrictamente mayor que cero
    CONSTRAINT ck_cancion_duracion CHECK (duracion > 0),
    -- Composición: si se elimina el álbum se eliminan sus canciones
    CONSTRAINT fk_cancion_album FOREIGN KEY (albumId)
        REFERENCES Album (id) ON DELETE CASCADE ON UPDATE CASCADE
    -- R.N.04 (fechaLanzamiento <= CURDATE()): ver script 2 y script 4
) ENGINE = InnoDB;



CREATE TABLE Genero (
    id          INT          NOT NULL AUTO_INCREMENT,
    nombre      VARCHAR(60)  NOT NULL,
    descripcion VARCHAR(255) NULL,

    CONSTRAINT pk_genero PRIMARY KEY (id),
    CONSTRAINT uq_genero_nombre UNIQUE (nombre),
    CONSTRAINT ck_genero_nombre_no_vacio
        CHECK (CHAR_LENGTH(TRIM(nombre)) > 0)
) ENGINE = InnoDB;



CREATE TABLE HistorialReproduccion (
    id                 INT      NOT NULL AUTO_INCREMENT,
    clienteId          INT      NOT NULL,
    cancionId          INT      NOT NULL,
    fechaHora          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    segundosEscuchados INT      NOT NULL DEFAULT 0,

    CONSTRAINT pk_historialreproduccion PRIMARY KEY (id),
    CONSTRAINT ck_historial_segundos CHECK (segundosEscuchados >= 0),
    CONSTRAINT fk_historial_cliente FOREIGN KEY (clienteId)
        REFERENCES Cliente (id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_historial_cancion FOREIGN KEY (cancionId)
        REFERENCES Cancion (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;



CREATE TABLE Sigue (
    id        INT NOT NULL AUTO_INCREMENT,
    clienteId INT NOT NULL,
    artistaId INT NOT NULL,

    CONSTRAINT pk_sigue PRIMARY KEY (id),
    -- R.N.09: no se puede seguir dos veces al mismo artista
    CONSTRAINT uq_sigue_cliente_artista UNIQUE (clienteId, artistaId),
    CONSTRAINT fk_sigue_cliente FOREIGN KEY (clienteId)
        REFERENCES Cliente (id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_sigue_artista FOREIGN KEY (artistaId)
        REFERENCES Artista (id) ON DELETE CASCADE ON UPDATE CASCADE
    -- R.N.09 (un artista no puede seguirse a sí mismo): requiere consultar
    -- otra tabla -> sp_seguir_artista (script 2) y trigger (script 4)
) ENGINE = InnoDB;



CREATE TABLE Incluye (
    id                  INT NOT NULL AUTO_INCREMENT,
    listaReproduccionId INT NOT NULL,
    cancionId           INT NOT NULL,

    CONSTRAINT pk_incluye PRIMARY KEY (id),
    -- R.N.05: una lista no puede contener canciones repetidas
    CONSTRAINT uq_incluye_lista_cancion UNIQUE (listaReproduccionId, cancionId),
    -- R.N.08: borrar la lista o la canción de la lista solo elimina el
    -- enlace; la canción permanece en el catálogo (el CASCADE actúa sobre
    -- Incluye, nunca sobre Cancion).
    CONSTRAINT fk_incluye_lista FOREIGN KEY (listaReproduccionId)
        REFERENCES ListaReproduccion (id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_incluye_cancion FOREIGN KEY (cancionId)
        REFERENCES Cancion (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;



CREATE TABLE Publica (
    id        INT NOT NULL AUTO_INCREMENT,
    artistaId INT NOT NULL,
    albumId   INT NOT NULL,

    CONSTRAINT pk_publica PRIMARY KEY (id),
    CONSTRAINT uq_publica_artista_album UNIQUE (artistaId, albumId),
    CONSTRAINT fk_publica_artista FOREIGN KEY (artistaId)
        REFERENCES Artista (id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_publica_album FOREIGN KEY (albumId)
        REFERENCES Album (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;



CREATE TABLE ClasificaEn (
    id        INT NOT NULL AUTO_INCREMENT,
    cancionId INT NOT NULL,
    generoId  INT NOT NULL,

    CONSTRAINT pk_clasificaen PRIMARY KEY (id),
    CONSTRAINT uq_clasificaen_cancion_genero UNIQUE (cancionId, generoId),
    CONSTRAINT fk_clasificaen_cancion FOREIGN KEY (cancionId)
        REFERENCES Cancion (id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_clasificaen_genero FOREIGN KEY (generoId)
        REFERENCES Genero (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;



CREATE INDEX idx_cancion_titulo        ON Cancion (titulo);
CREATE INDEX idx_album_titulo          ON Album (titulo);
CREATE INDEX idx_historial_cliente_fh  ON HistorialReproduccion (clienteId, fechaHora);
