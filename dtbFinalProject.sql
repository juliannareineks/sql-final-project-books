# Julianna Reineks November 29 2026 

#Create database statement. 
CREATE DATABASE juliannaBooks;

USE juliannaBooks;

# publishers table records information about the publishers, specifically about the editions I've listed
CREATE TABLE publishers(
    publisher_id INT PRIMARY KEY AUTO_INCREMENT,
    name varchar(50) NOT NULL UNIQUE, 
    city varchar(25)
);

# The contributors table contains both authors and translators. 
# Since they're both relevant to some of the books I've chosen, I'm including them both in one TABLE
# They require the same information, which justifies this arrangement 
CREATE TABLE contributors (
    contributor_id INT PRIMARY KEY AUTO_INCREMENT,
    first_name varchar(20),
    last_name varchar(20),
    contribution enum("author", "contributor", "translator")
);

# The books table logs all basic information about books 
CREATE TABLE books (
    book_id INT PRIMARY KEY AUTO_INCREMENT,
    title varchar(250) NOT NULL,
    original_publish_year INT(4),
    publisher_id INT, #FK
    type varchar(20),
    original_language varchar(15),
        CONSTRAINT fk_publisher 
        FOREIGN KEY (publisher_id)
        REFERENCES publishers(publisher_id)
);

# The bookcontributors table links a many to many connection for authors and books,
# since one author can write many books and a book can have many contributors 
CREATE TABLE bookcontributors(
    book_id INT, # FK
    contributor_id INT, #FK
        CONSTRAINT fk_bookcontributors_book
        FOREIGN KEY (book_id)
        REFERENCES books(book_id),
        CONSTRAINT fk_contributor
        FOREIGN KEY (contributor_id)
        REFERENCES contributors(contributor_id)
);

# session table logs the reading sessions I engage in to keep track of my reading progress
CREATE TABLE sessions(
    session_id INT PRIMARY KEY AUTO_INCREMENT,
    book_id INT, #FK
    sessionminutes INT,
    sessiondate DATE,
    pages INT,
        CONSTRAINT fk_book 
        FOREIGN KEY (book_id)
        REFERENCES books(book_id)
);

# -----------------------------
# POPULATING THE TABLES 
# -----------------------------

INSERT INTO publishers (name, city)
VALUES
    ("Cleveland Museum of Art", "Cleveland"),
    ("Metropolitan Museum of Art", "New York City"),
    ("Penguin Books", "London"),
    ("Harper Collins", "New York City"),
    ("Vintage Books", "New York City");

SELECT * FROM publishers;

INSERT INTO contributors(first_name, last_name, contribution)
VALUES  
    ("Anita", "Chung", "contributor"),
    ("Kuiyi", "Chen", "contributor"),
    ("Tamaki", "Maeda", "contributor"),
    ("Aida", "Yuen Wong", "contributor"),
    ("Julia", "Andrews", "contributor"),
    ("Gry", "Hedin", "contributor"),
    ("Karina", "Grand", "contributor"),
    ("Fyodor", "Dostoyevsky", "author"),
    ("David", "McDuff", "translator"),
    ("Gabriel", "Marquez", "author"),
    ("Richard", "Pevear", "translator"),
    ("Larissa", "Volokhonsky", "translator");

SELECT * FROM contributors;

INSERT INTO books (title, original_publish_year, publisher_id, type, original_language)
VALUES
    ("Chinese Art in an Age of Revolution: Fu Baoshi (1904-1965)", 2011, 1, "art book", "English"),
    ("Ji Yun-Fei: Last Days of Village Wen", 2016, 1, "art book", "English"),
    ("Beyond the Light: Identity and Place in Nineteenth-Century Danish Art", 2023, 2, "art book", "English"),
    ("The Brothers Karamazov", 1880, 3, "philisophical novel", "Russian"),
    ("One Hundred Years of Solitude", 1967, 4, "magical realism", "Spanish"),
    ("Crime and Punishment", 1866, 5, "philisophical novel", "Russian");

SELECT * FROM books;

INSERT INTO bookcontributors (book_id, contributor_id)
VALUES
    (1,1), (1,2), (1,3), (1,4), (1,5),
    (2,1),
    (3,6), (3,7),
    (4,8), (4,9),
    (5,10),
    (6,8), (6,11),(6,12);

SELECT books.book_id, books.title, contributors.first_name, contributors.last_name, contributors.contribution FROM bookcontributors
INNER JOIN books ON bookcontributors.book_id = books.book_id
JOIN contributors ON bookcontributors.contributor_id = contributors.contributor_id;

INSERT INTO sessions (book_id, sessionminutes, sessiondate, pages)
VALUES
    (1, 60, "2026-12-1", 10),
    (3, 30, "2026-12-3", 15),
    (4, 60, "2026-12-6", 25),
    (5, 15, "2026-12-8", 10),
    (4, 120, "2026-12-11", 50);

SELECT session_id, books.title, sessionminutes, sessiondate, pages FROM sessions
JOIN books ON sessions.book_id = books.book_id;

# CREATING A VIEW. This view shows the bookcontributors table in a nicer way,
# taking the ids and joining the corresponding tables to show the relevant information, not just the id numbers.
# It is also arranged by book title, then contribution type. 
USE juliannabooks;
DROP VIEW IF EXISTS jbooksview;
DELIMITER //
CREATE VIEW jbooksview AS
SELECT books.title as "Title", contributors.first_name as "First Name", contributors.last_name as "Last Name", 
contributors.contribution as "Contribution" FROM bookcontributors
INNER JOIN books ON bookcontributors.book_id = books.book_id
INNER JOIN contributors ON bookcontributors.contributor_id = contributors.contributor_id
ORDER BY title, contribution; 
DELIMITER ;

# CREATING A PROCEDURE
# Adds a new session to the sessions table, intended for a reader to input their information
# after a reading session
USE juliannaBooks;
DROP PROCEDURE IF EXISTS jbooksaddsession;
DELIMITER //
CREATE PROCEDURE jbooksaddsession(cur_book INT, cur_sessionminutes INT, cur_pages INT)
BEGIN

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            ROLLBACK;
            RESIGNAL;
        END;

    START TRANSACTION;
    INSERT INTO sessions (book_id, sessionminutes, sessiondate, pages)
    VALUES (cur_book, cur_sessionminutes, (CURRENT_DATE), cur_pages);

    COMMIT;
END //
DELIMITER ;

CALL jbooksaddsession(6, 30, 15);

SELECT * FROM sessions;

# TRIGGER. Input validation for ensuring any new books entered into the table have correct year info.
USE juliannaBooks;
DROP TRIGGER IF EXISTS books_before_insert;
delimiter //
CREATE TRIGGER books_before_insert
    BEFORE INSERT ON books
    FOR EACH ROW
BEGIN 
    IF New.original_publish_year < 0
    THEN SIGNAL SQLSTATE "50000" SET MESSAGE_TEXT = "Book published year must be at least before the year 0000";
    END IF;
END //
delimiter ;

SELECT * FROM books;
INSERT INTO books (title, original_publish_year, publisher_id, type, original_language)
VALUES ("FakeTitle", -100, 1, "Not Real", "Alien");

# EVENT. Moving session rows to an archive at a certain recurring date. Created a corresponding archive table. 
SET GLOBAL event_scheduler = ON;
CREATE TABLE sessions_archive(
    session_id INT,
    book_id INT,
    sessionminutes INT,
    sessiondate DATE,
    pages INT);

DROP EVENT IF EXISTS archive_sessions;
DELIMITER //
CREATE EVENT archive_sessions
ON SCHEDULE EVERY 7 DAY STARTS "2026-12-13"
DO
BEGIN

    INSERT INTO sessions_archive
    SELECT * FROM sessions
    WHERE sessiondate < NOW() - INTERVAL 30 DAY
    LIMIT 100;

    DELETE FROM sessions
    WHERE sessiondate < NOW() - INTERVAL 30 DAY
    LIMIT 100;
END 
DELIMITER ;

SHOW EVENTS;
