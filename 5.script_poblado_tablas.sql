USE sotify;

DELETE FROM Usuario;
DELETE FROM Album;
DELETE FROM Genero;

INSERT INTO Usuario (id, nombre, correo, contrasena, fechaRegistro) VALUES
    (1, 'admin', 'admin@sotify.com', SHA2('Admin2026!', 256), '2026-01-10'),
    (2, 'taylorswift', 'taylor.swift@example.com', SHA2('Taylor1989', 256), '2026-02-01'),
    (3, 'acdc', 'acdc@example.com', SHA2('BackInBlack', 256), '2026-02-03'),
    (4, 'metallica', 'metallica@example.com', SHA2('Puppets86', 256), '2026-02-05'),
    (5, 'avicii', 'avicii@example.com', SHA2('WakeMeUp13', 256), '2026-02-07'),
    (6, 'ana', 'ana@mail.com', SHA2('AnaPass123', 256), '2026-03-01'),
    (7, 'oscar', 'oscar@mail.com', SHA2('OscarPass1', 256), '2026-03-12'),
    (8, 'beto', 'beto@mail.com', SHA2('BetoPass1', 256), '2026-04-02'),
    (9, 'lucia', 'lucia@mail.com', SHA2('LuciaPass1', 256), '2026-05-20'),
    (10, 'carlos', 'carlos@mail.com', SHA2('CarlosPass1', 256), '2026-06-15'),
    (11, 'marta', 'marta@mail.com', SHA2('MartaPass1', 256), '2026-09-01'),
    (12, 'javier', 'javier@mail.com', SHA2('JavierPass1', 256), '2026-10-18');

INSERT INTO Administrador (id, usuarioId) VALUES (1, 1);

INSERT INTO Cliente (id, usuarioId, modoAleatorioActivo) VALUES
    (1, 2, FALSE), (2, 3, FALSE), (3, 4, FALSE), (4, 5, FALSE),
    (5, 6, FALSE), (6, 7, TRUE), (7, 8, FALSE), (8, 9, TRUE),
    (9, 10, FALSE), (10, 11, FALSE), (11, 12, TRUE);

INSERT INTO Artista (id, clienteId, nombreArtistico, biografia, pais) VALUES
    (1, 1, 'Taylor Swift', 'Cantante y compositora de pop y country', 'Estados Unidos'),
    (2, 2, 'AC/DC', 'Banda de hard rock formada en Sídney', 'Australia'),
    (3, 3, 'Metallica', 'Banda de heavy y thrash metal', 'Estados Unidos'),
    (4, 4, 'Avicii', 'DJ y productor de música electrónica', 'Suecia');

INSERT INTO Album (id, titulo, fechaLanzamiento, portada, tipoAlbum) VALUES
    (1, '1989', '2014-10-27', 'portadas/1989.jpg', 'ESTANDAR'),
    (2, 'Midnights', '2022-10-21', 'portadas/midnights.jpg', 'ESTANDAR'),
    (3, 'Highway to Hell', '1979-07-27', 'portadas/highway_to_hell.jpg', 'ESTANDAR'),
    (4, 'Back in Black', '1980-07-25', 'portadas/back_in_black.jpg', 'ESTANDAR'),
    (5, 'Master of Puppets','1986-03-03', 'portadas/master_of_puppets.jpg','ESTANDAR'),
    (6, 'Metallica', '1991-08-12', 'portadas/metallica.jpg', 'ESTANDAR'),
    (7, 'True', '2013-09-13', 'portadas/true.jpg', 'ESTANDAR'),
    (8, 'Stories', '2015-10-02', 'portadas/stories.jpg', 'ESTANDAR');

INSERT INTO Publica (artistaId, albumId) VALUES
    (1, 1), (1, 2), (2, 3), (2, 4), (3, 5), (3, 6), (4, 7), (4, 8);

INSERT INTO Cancion (id, albumId, titulo, fechaLanzamiento, duracion, habilitada) VALUES
    (1, 1, 'Shake It Off', '2014-10-27', 219, TRUE),
    (2, 1, 'Blank Space', '2014-10-27', 231, TRUE),
    (3, 1, 'Style', '2014-10-27', 231, TRUE),
    (4, 1, 'Bad Blood', '2014-10-27', 211, TRUE),
    (5, 2, 'Anti-Hero', '2022-10-21', 200, TRUE),
    (6, 2, 'Lavender Haze', '2022-10-21', 202, TRUE),
    (7, 2, 'Karma', '2022-10-21', 204, TRUE),
    (8, 2, 'Midnight Rain', '2022-10-21', 174, TRUE),
    (9, 3, 'Highway to Hell', '1979-07-27', 208, TRUE),
    (10, 3, 'Girls Got Rhythm', '1979-07-27', 204, TRUE),
    (11, 3, 'Touch Too Much', '1979-07-27', 267, TRUE),
    (12, 3, 'If You Want Blood (You''ve Got It)', '1979-07-27', 276, TRUE),
    (13, 4, 'Hells Bells', '1980-07-25', 312, TRUE),
    (14, 4, 'Shoot to Thrill', '1980-07-25', 317, TRUE),
    (15, 4, 'Back in Black', '1980-07-25', 255, TRUE),
    (16, 4, 'You Shook Me All Night Long', '1980-07-25', 210, TRUE),
    (17, 5, 'Battery', '1986-03-03', 312, TRUE),
    (18, 5, 'Master of Puppets', '1986-03-03', 515, TRUE),
    (19, 5, 'Welcome Home (Sanitarium)', '1986-03-03', 387, TRUE),
    (20, 5, 'Orion', '1986-03-03', 508, TRUE),
    (21, 6, 'Enter Sandman', '1991-08-12', 331, TRUE),
    (22, 6, 'Sad but True', '1991-08-12', 324, TRUE),
    (23, 6, 'The Unforgiven', '1991-08-12', 387, TRUE),
    (24, 6, 'Nothing Else Matters', '1991-08-12', 388, TRUE),
    (25, 7, 'Wake Me Up', '2013-09-13', 247, TRUE),
    (26, 7, 'You Make Me', '2013-09-13', 233, TRUE),
    (27, 7, 'Hey Brother', '2013-09-13', 255, TRUE),
    (28, 7, 'Addicted to You', '2013-09-13', 148, TRUE),
    (29, 8, 'Waiting for Love', '2015-10-02', 230, TRUE),
    (30, 8, 'For a Better Day', '2015-10-02', 206, TRUE),
    (31, 8, 'Broken Arrows', '2015-10-02', 232, TRUE),
    (32, 8, 'Talk to Myself', '2015-10-02', 235, FALSE);

INSERT INTO Genero (id, nombre, descripcion) VALUES
    (1, 'Pop', 'Música popular de estructura melódica'),
    (2, 'Synth-pop', 'Pop basado en sintetizadores'),
    (3, 'Rock', 'Música basada en guitarra, bajo y batería'),
    (4, 'Hard Rock', 'Rock de sonido más potente'),
    (5, 'Heavy Metal', 'Metal de guitarras distorsionadas'),
    (6, 'Thrash Metal', 'Metal rápido y agresivo'),
    (7, 'Electrónica', 'Música producida con medios electrónicos'),
    (8, 'EDM', 'Electrónica orientada al baile');

INSERT INTO ClasificaEn (cancionId, generoId)
    SELECT id, 1 FROM Cancion WHERE albumId IN (1, 2);
INSERT INTO ClasificaEn (cancionId, generoId)
    SELECT id, 2 FROM Cancion WHERE albumId IN (1, 2);
INSERT INTO ClasificaEn (cancionId, generoId)
    SELECT id, 3 FROM Cancion WHERE albumId IN (3, 4);
INSERT INTO ClasificaEn (cancionId, generoId)
    SELECT id, 4 FROM Cancion WHERE albumId IN (3, 4);
INSERT INTO ClasificaEn (cancionId, generoId)
    SELECT id, 5 FROM Cancion WHERE albumId IN (5, 6);
INSERT INTO ClasificaEn (cancionId, generoId)
    SELECT id, 6 FROM Cancion WHERE albumId = 5;
INSERT INTO ClasificaEn (cancionId, generoId)
    SELECT id, 7 FROM Cancion WHERE albumId IN (7, 8);
INSERT INTO ClasificaEn (cancionId, generoId)
    SELECT id, 8 FROM Cancion WHERE albumId IN (7, 8);

INSERT INTO ListaReproduccion (id, clienteId, nombre, fechaCreacion, tipoPrivacidad) VALUES
    (1, 5, 'Para correr', '2026-10-01', 'PRIVADA'),
    (2, 5, 'Favoritas de ana', '2026-10-05', 'PUBLICA'),
    (3, 6, 'Clásicos del rock', '2026-10-10', 'PUBLICA'),
    (4, 8, 'Fiesta', '2026-11-02', 'COLABORATIVA'),
    (5, 9, 'Para estudiar', '2026-11-15', 'PRIVADA'),
    (6, 1, 'Mis influencias', '2026-11-20', 'PUBLICA');

INSERT INTO Incluye (listaReproduccionId, cancionId) VALUES
    (1, 1), (1, 25), (1, 15), (1, 21),
    (2, 2), (2, 15), (2, 5),
    (3, 9), (3, 13), (3, 16), (3, 18), (3, 24),
    (4, 1), (4, 4), (4, 25), (4, 27), (4, 29),
    (5, 20), (5, 24), (5, 8),
    (6, 9), (6, 24);

INSERT INTO Sigue (clienteId, artistaId) VALUES
    (5, 1), (5, 4),
    (6, 2), (6, 3),
    (7, 2),
    (8, 1), (8, 4),
    (9, 3),
    (10, 1),
    (11, 2), (11, 4),
    (1, 4),
    (3, 2);

INSERT INTO HistorialReproduccion (clienteId, cancionId, fechaHora, segundosEscuchados) VALUES
    (5, 1, '2026-12-01 08:15:00', 219),
    (5, 25, '2026-12-01 08:19:00', 247),
    (5, 15, '2026-12-01 08:23:00', 120),
    (5, 1, '2026-12-03 07:50:00', 219),
    (6, 9, '2026-12-02 18:00:00', 208),
    (6, 13, '2026-12-02 18:04:00', 312),
    (6, 18, '2026-12-02 18:10:00', 515),
    (7, 15, '2026-12-04 22:30:00', 255),
    (7, 16, '2026-12-04 22:35:00', 90),
    (8, 25, '2026-12-05 23:00:00', 247),
    (8, 29, '2026-12-05 23:05:00', 230),
    (8, 5, '2026-12-05 23:09:00', 200),
    (9, 20, '2026-12-07 16:00:00', 508),
    (9, 24, '2026-12-07 16:09:00', 388),
    (10, 2, '2026-12-08 12:00:00', 231),
    (10, 5, '2026-12-08 12:04:00', 45),
    (11, 21, '2026-12-10 20:00:00', 331),
    (11, 27, '2026-12-10 20:06:00', 255),
    (1, 29, '2026-12-11 10:00:00', 230),
    (3, 15, '2026-12-12 11:30:00', 255),
    (5, 5, '2026-12-13 09:00:00', 200),
    (6, 24, '2026-12-13 19:45:00', 388);

-- =========================================================
-- CASOS INVÁLIDOS (comentados). Descomentar uno a uno para
-- comprobar que la base de datos los rechaza
-- =========================================================
-- R.N.01: correo repetido
-- INSERT INTO Usuario (nombre, correo, contrasena) VALUES ('ana2', 'ana@mail.com', 'AnaPass123');
-- R.N.02: nombre de lista vacío
-- INSERT INTO ListaReproduccion (clienteId, nombre) VALUES (5, '   ');
-- R.N.04: álbum con fecha futura
-- INSERT INTO Album (titulo, fechaLanzamiento) VALUES ('Futuro', '2030-01-01');
-- R.N.04: duración no válida
-- INSERT INTO Cancion (albumId, titulo, fechaLanzamiento, duracion) VALUES (1, 'Nada', '2020-01-01', 0);
-- R.N.05: canción repetida en una lista
-- INSERT INTO Incluye (listaReproduccionId, cancionId) VALUES (1, 1);
-- R.N.09: artista que se sigue a sí mismo
-- INSERT INTO Sigue (clienteId, artistaId) VALUES (1, 1);
-- EP-06: reproducir una canción deshabilitada
-- INSERT INTO HistorialReproduccion (clienteId, cancionId) VALUES (5, 32);
-- R.N.06: oscar modifica la lista de ana
-- CALL sp_anadir_cancion_lista(7, 1, 2);
