USE transactions;

-- TAREA S2.01
-- NIVEL 1

-- Exercici 1

-- Importació inicial de la base de dades:
-- 1. Executem el fitxer estructura_dades.sql
--    per crear la base de dades i les taules.
-- 2. Executem el fitxer dades_introduir.sql
--    per inserir les dades.

USE transactions;

-- Mostrem les taules de la base de dades
SHOW TABLES;

-- Comprovem l'estructura de les taules
DESCRIBE company;
DESCRIBE transaction;

-- Comprovem el nombre d'empreses
SELECT COUNT(*) AS total_empreses
FROM company;

-- Comprovem el nombre de transaccions
SELECT COUNT(*) AS total_transaccions
FROM transaction;

-- Comprovem les relacions entre les taules
SELECT TABLE_NAME,
       COLUMN_NAME,
       REFERENCED_TABLE_NAME,
       REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'transactions'
AND REFERENCED_TABLE_NAME IS NOT NULL;

-- Ejercicio 2: Utilizando JOIN realizarás las siguientes consultas:
-- Listado de los países que están generando ventas.

USE transactions;

SELECT DISTINCT c.country
FROM transaction t
INNER JOIN company c
    ON t.company_id = c.id
WHERE t.declined = 0;

-- Desde cuántos países se generan las ventas.

SELECT COUNT(DISTINCT c.country) AS num_paises
FROM transaction t
INNER JOIN company c
    ON t.company_id = c.id
WHERE t.declined = 0;


-- Identifica la companyia amb la mitjana més gran de vendes

SELECT c.id, 
       c.company_name, 
       ROUND(AVG(t.amount), 2) AS mitj_vendes
FROM transaction t
INNER JOIN company c
    ON t.company_id = c.id
WHERE t.declined = 0
GROUP BY c.id, c.company_name
ORDER BY AVG(t.amount) DESC
LIMIT 1;

-- Exercici 3 Utilitzant només subconsultes (sense utilitzar JOIN):
-- Mostra totes les transaccions realitzades per empreses d'Alemanya.

SELECT t.*
FROM transaction t
WHERE EXISTS (
    SELECT 1
    FROM company c
    WHERE c.id = t.company_id 
		AND c.country = 'Germany'
);


-- Llista les empreses que han realitzat transaccions per un amount superior a la mitjana de totes les transaccions.

SELECT c.company_name,
       c.id,
       (SELECT ROUND(AVG(t.amount), 2)
        FROM transaction t
        WHERE t.company_id = c.id) AS company_avg,
       (SELECT ROUND(AVG(amount), 2)
        FROM transaction) AS global_avg
FROM company c
WHERE EXISTS (
    SELECT 1
    FROM transaction t
    WHERE  t.company_id = c.id
		AND t.amount > (
        SELECT AVG(amount)
        FROM transaction
    )
)
ORDER BY company_avg DESC;

-- Eliminaran del sistema les empreses que no tenen transaccions registrades, entrega el llistat d'aquestes empreses.

SELECT c.id, c.company_name
FROM company c
WHERE NOT EXISTS (
    SELECT 1
    FROM transaction t
    WHERE t.company_id = c.id
);


-- Exercici 4 
-- La teva tasca és dissenyar i crear una taula anomenada "credit_card" 
-- que emmagatzemi detalls crucials sobre les targetes de crèdit. 
-- La nova taula ha de ser capaç d'identificar de manera única cada targeta i 
-- establir una relació adequada amb les altres dues taules ("transaction" i "company"). 

USE transactions;


CREATE TABLE IF NOT EXISTS credit_card (
    id VARCHAR(10) PRIMARY KEY NOT NULL,
    iban VARCHAR(50),
    pan VARCHAR(20),
    pin VARCHAR(4),
    cvv VARCHAR(10),
    expiring_date VARCHAR(10)
);

-- 2. Inserim les dades executant l'script dades_introduir_credit.sql
SELECT COUNT(*) AS total_cards FROM credit_card;


-- 3. Convertim expiring_date de text a DATE
SET SQL_SAFE_UPDATES = 0;

UPDATE credit_card
SET expiring_date = STR_TO_DATE(expiring_date, '%m/%d/%y');

SET SQL_SAFE_UPDATES = 1;
ALTER TABLE credit_card MODIFY expiring_date DATE;

-- 4. Comprovem que totes les targetes de transaction existeixen a credit_card (0 files)
SELECT DISTINCT t.credit_card_id
FROM transaction t
WHERE NOT EXISTS (SELECT 1 FROM credit_card cc WHERE cc.id = t.credit_card_id);

-- 5. Creem la relació transaction → credit_card
ALTER TABLE transaction
ADD CONSTRAINT fk_transaction_credit_card
FOREIGN KEY (credit_card_id) REFERENCES credit_card(id);


SHOW CREATE TABLE transaction;

SELECT TABLE_NAME, COLUMN_NAME, CONSTRAINT_NAME,
       REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'transactions'
  AND REFERENCED_TABLE_NAME IS NOT NULL;


DESCRIBE credit_card;




-- Exercici 5
-- El departament de Recursos Humans ha identificat un error en el número de compte associat 
-- a la targeta de crèdit amb ID CcU-2938. 
-- La informació que ha de mostrar-se per a aquest registre és: TR323456312213576817699999. 
-- Recorda mostrar que el canvi es va realitzar.

SELECT id, iban
FROM credit_card
WHERE id = 'CcU-2938';



UPDATE credit_card
SET iban = 'TR323456312213576817699999'
WHERE id = 'CcU-2938';


-- Comprovem que el canvi s'ha realitzat correctament
SELECT id, iban
FROM credit_card
WHERE id = 'CcU-2938';


-- Exercici 6
-- Inserim una nova transacció a la taula transaction.

-- Comprovem si existeix la targeta de crèdit
SELECT id
FROM credit_card
WHERE id = 'CcU-9999';

-- Comprovem si existeix l'empresa
SELECT id
FROM company
WHERE id = 'b-9999';

-- Si l'empresa no existeix, la inserim
INSERT INTO company (id)
VALUES ('b-9999');

-- Si la targeta de crèdit no existeix, la inserim
INSERT INTO credit_card (id)
VALUES ('CcU-9999');

-- Inserim la nova transacció respectant la integritat referencial
INSERT INTO transaction (
    id,
    credit_card_id,
    company_id,
    user_id,
    lat,
    longitude,
    amount,
    declined
)
VALUES (
    '108B1D1D-5B23-A76C-55EF-C568E49A99DD',
    'CcU-9999',
    'b-9999',
    9999,
    829.999,
    -117.999,
    111.11,
    0
);

-- Comprovem que la transacció s'ha inserit correctament
SELECT *
FROM transaction
WHERE id = '108B1D1D-5B23-A76C-55EF-C568E49A99DD';

-- Exercici 7
-- Des de recursos humans et sol·liciten eliminar la columna "pan" de la taula credit_card. Recorda mostrar el canvi realitzat.

describe credit_card;

alter TABLE credit_card
DROP column pan;

describe credit_card;

-- Exercici 8
-- Creem una nova base de dades amb un esquema d'estrella


CREATE DATABASE IF NOT EXISTS sprint2_star;

-- Seleccionem la nova base de dades
USE sprint2_star;

SET GLOBAL local_infile = ON;

-- Creem la taula d'usuaris
CREATE TABLE IF NOT EXISTS sprint2_star.users (
    id INT PRIMARY KEY,
    name VARCHAR(100),
    surname VARCHAR(100),
    phone VARCHAR(30),
    email VARCHAR(150),
    birth_date DATE,
    country VARCHAR(100),
    city VARCHAR(100),
    postal_code VARCHAR(20),
    address VARCHAR(255),
    signup_date DATE,
    user_segment VARCHAR(50),
    income_band VARCHAR(20)
);


-- Importem els usuaris americans
LOAD DATA LOCAL INFILE '/Users/admin/Downloads/Sprint2/N1-Ex.8__american_users.csv'
INTO TABLE sprint2_star.users
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    id,
    name,
    surname,
    phone,
    email,
    @birth_date,
    country,
    city,
    postal_code,
    address,
    signup_date,
    user_segment,
    income_band
)
SET birth_date = STR_TO_DATE(@birth_date, '%b %d, %Y');

-- Importem els usuaris europeus
LOAD DATA LOCAL INFILE '/Users/admin/Downloads/Sprint2/N1-Ex.8__european_users.csv'
INTO TABLE sprint2_star.users
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    id,
    name,
    surname,
    phone,
    email,
    @birth_date,
    country,
    city,
    postal_code,
    address,
    signup_date,
    user_segment,
    income_band
)
SET birth_date = STR_TO_DATE(@birth_date, '%b %d, %Y');

SELECT COUNT(*) AS total_usuaris FROM sprint2_star.users;

-- Creem la taula d'empreses
CREATE TABLE IF NOT EXISTS sprint2_star.companies (
    company_id VARCHAR(15) PRIMARY KEY,
    company_name VARCHAR(255),
    phone VARCHAR(30),
    email VARCHAR(100),
    country VARCHAR(100),
    website VARCHAR(255),
    merchant_category VARCHAR(50),
    merchant_price_position VARCHAR(50)
);


LOAD DATA LOCAL INFILE '/Users/admin/Downloads/Sprint2/companies.csv'
INTO TABLE sprint2_star.companies
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

SELECT COUNT(*) AS total_empreses FROM sprint2_star.companies; 


-- Creem la taula de targetes de crèdit
CREATE TABLE IF NOT EXISTS sprint2_star.credit_cards (
    id VARCHAR(15) PRIMARY KEY,
    user_id INT,
    iban VARCHAR(34),
    pan VARCHAR(25),
    pin CHAR(4),
    cvv CHAR(3),
    track1 VARCHAR(255),
    track2 VARCHAR(255),
    expiring_date VARCHAR(10),
    card_type VARCHAR(30),
    card_renewal_flag TINYINT
);

LOAD DATA LOCAL INFILE '/Users/admin/Downloads/Sprint2/N1-Ex.8__credit_cards.csv'
INTO TABLE sprint2_star.credit_cards
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

SELECT COUNT(*) AS total_targetes FROM sprint2_star.credit_cards;   

-- Convertim expiring_date de text a DATE
SET SQL_SAFE_UPDATES = 0;
UPDATE sprint2_star.credit_cards
SET expiring_date = STR_TO_DATE(expiring_date, '%m/%d/%y');
SET SQL_SAFE_UPDATES = 1;

ALTER TABLE sprint2_star.credit_cards MODIFY expiring_date DATE;


-- Comprovem els usuaris per país
SELECT country, COUNT(*) AS total_usuaris
FROM sprint2_star.users
GROUP BY country
ORDER BY total_usuaris DESC;



-- Comprovem el nombre total de targetes
SELECT COUNT(*) AS total_targetes
FROM sprint2_star.credit_cards;


-- Creem la taula de transaccions
CREATE TABLE IF NOT EXISTS sprint2_star.transactions (
    id VARCHAR(36) PRIMARY KEY,
    card_id VARCHAR(15),
    business_id VARCHAR(15),
    timestamp DATETIME,
    amount DECIMAL(10,2),
    declined TINYINT,
    product_ids TEXT,
    user_id INT,
    lat DOUBLE,
    longitude DOUBLE,
    discount_amount DECIMAL(10,2),
    tax_amount DECIMAL(10,2),
    shipping_amount DECIMAL(10,2),
    channel VARCHAR(30),
    campaign_id VARCHAR(50),
    device_type VARCHAR(30),
    is_international TINYINT,
    decline_reason VARCHAR(50),
    distance_km DECIMAL(10,2)
);

-- Importem les dades de les transaccions
LOAD DATA LOCAL INFILE
'/Users/admin/Downloads/Sprint2/N1-Ex.8__transactions.csv'
INTO TABLE sprint2_star.transactions
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ';'
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    id,
    card_id,
    business_id,
    timestamp,
    amount,
    declined,
    product_ids,
    user_id,
    lat,
    longitude,
    discount_amount,
    tax_amount,
    shipping_amount,
    channel,
    campaign_id,
    device_type,
    is_international,
    decline_reason,
    distance_km
);

-- Comprovem les dades de les transaccions
SELECT *
FROM sprint2_star.transactions
LIMIT 10;

USE sprint2_star;

-- Creem les claus foranes
ALTER TABLE sprint2_star.transactions
ADD CONSTRAINT fk_transactions_users
FOREIGN KEY (user_id)
REFERENCES sprint2_star.users(id),

ADD CONSTRAINT fk_transactions_companies
FOREIGN KEY (business_id)
REFERENCES sprint2_star.companies(company_id),

ADD CONSTRAINT fk_transactions_credit_cards
FOREIGN KEY (card_id)
REFERENCES sprint2_star.credit_cards(id);

-- Comprovem les FKs
SELECT
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'sprint2_star'
AND TABLE_NAME = 'transactions'
AND REFERENCED_TABLE_NAME IS NOT NULL;

USE sprint2_star;

-- Exercici 9
-- Mostrem tots els usuaris amb més de 80 transaccions
-- mitjançant una subconsulta

SELECT *
FROM users u
WHERE EXISTS (
    SELECT 1
    FROM transactions t
    WHERE t.user_id = u.id
    GROUP BY t.user_id
    HAVING COUNT(*) > 80
);



USE sprint2_star;

-- Exercici 10
-- Mostrem la mitjana d'amount per IBAN
-- de les targetes de crèdit a la companyia Donec Ltd
SELECT
	cc.iban,
    ROUND(AVG(t.amount), 2) as mitj_amount
from transactions t
JOIN credit_cards cc
	ON t.card_id = cc.id
JOIN companies c
	ON t.business_id = c.company_id
WHERE c.company_name = 'Donec Ltd' 
	AND cc.card_type = 'credit'
GROUP BY cc.iban
ORDER BY mitj_amount DESC;


USE transactions;

-- Nivell 2 
-- 1 Exercici  Els cinc dies amb més ingressos per vendes.
-- Només comptem les transaccions acceptades (declined = 0),
-- perquè una transacció rebutjada no genera ingressos.
SELECT DATE(timestamp) AS data,
       SUM(amount) AS total_vendes
FROM transaction
WHERE declined = 0
GROUP BY DATE(timestamp)
ORDER BY total_vendes DESC
LIMIT 5;



-- 2 Transactiones  comprès entre 350 i 400 euros
SELECT c.company_name,
       c.phone,
       c.country,
       DATE(t.timestamp) AS data,
       t.amount
FROM transaction t
JOIN company c
    ON t.company_id = c.id
WHERE t.amount BETWEEN 350 AND 400
  AND DATE(t.timestamp) IN ('2015-04-29', '2018-07-20', '2024-03-13')
ORDER BY t.amount DESC;

-- 3 Selected Igual o més de 400 eu transactions
 
SELECT c.id,
       c.company_name,
       COUNT(t.id) AS num_transaccions,
       CASE
           WHEN COUNT(t.id) >= 400 THEN 'Igual o més de 400'
           ELSE 'Menys de 400'
       END AS selected
FROM company c
LEFT JOIN transaction t
    ON t.company_id = c.id
GROUP BY c.id, c.company_name
ORDER BY num_transaccions DESC;


-- 4 - elimina Elimina de la taula transaction el 
-- registre amb ID 000447FE-B650-4DCF-85DE-C7ED0EE1CAAD de la base de dades.
USE transactions;

SELECT *
FROM transaction
WHERE id = '000447FE-B650-4DCF-85DE-C7ED0EE1CAAD';

SELECT COUNT(*) AS total_transaccions FROM transaction;

-- Eliminem  
DELETE FROM transaction
WHERE id = '000447FE-B650-4DCF-85DE-C7ED0EE1CAAD';


SELECT COUNT(*) AS total_transaccions FROM transaction;

-- Comprovem que la transacció ja no existeix
SELECT *
FROM transaction
WHERE id = '000447FE-B650-4DCF-85DE-C7ED0EE1CAAD';


