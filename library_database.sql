/************************************************************
   LIBRARY MANAGEMENT SYSTEM - SQL SERVER SCHEMA
   Author: Remya Vinodh
   Description: Complete database schema, constraints,
                sample data, and indexes.
************************************************************/

------------------------------------------------------------
-- 1. DROP TABLES (for clean re-run)
------------------------------------------------------------
IF OBJECT_ID('Fines', 'U') IS NOT NULL DROP TABLE Fines;
IF OBJECT_ID('Borrowings', 'U') IS NOT NULL DROP TABLE Borrowings;
IF OBJECT_ID('BookAuthors', 'U') IS NOT NULL DROP TABLE BookAuthors;
IF OBJECT_ID('Books', 'U') IS NOT NULL DROP TABLE Books;
IF OBJECT_ID('Authors', 'U') IS NOT NULL DROP TABLE Authors;
IF OBJECT_ID('Members', 'U') IS NOT NULL DROP TABLE Members;

------------------------------------------------------------
-- 2. AUTHORS
------------------------------------------------------------
CREATE TABLE Authors (
    author_id INT IDENTITY(1,1) PRIMARY KEY,
    first_name NVARCHAR(100) NOT NULL,
    last_name NVARCHAR(100) NOT NULL,
    biography NVARCHAR(MAX),
    birth_year INT,
    CONSTRAINT uq_author UNIQUE (first_name, last_name, birth_year)
);

------------------------------------------------------------
-- 3. BOOKS
------------------------------------------------------------
CREATE TABLE Books (
    book_id INT IDENTITY(1,1) PRIMARY KEY,
    title NVARCHAR(255) NOT NULL,
    isbn NVARCHAR(20) UNIQUE,
    publication_year INT,
    genre NVARCHAR(100),
    total_copies INT NOT NULL,
    available_copies INT NOT NULL
);

------------------------------------------------------------
-- 4. BOOKAUTHORS (M:N RELATIONSHIP)
------------------------------------------------------------
CREATE TABLE BookAuthors (
    book_id INT NOT NULL,
    author_id INT NOT NULL,
    PRIMARY KEY (book_id, author_id),
    FOREIGN KEY (book_id) REFERENCES Books(book_id),
    FOREIGN KEY (author_id) REFERENCES Authors(author_id)
);

------------------------------------------------------------
-- 5. MEMBERS
------------------------------------------------------------
CREATE TABLE Members (
    member_id INT IDENTITY(1,1) PRIMARY KEY,
    first_name NVARCHAR(100) NOT NULL,
    last_name NVARCHAR(100) NOT NULL,
    email NVARCHAR(255) UNIQUE NOT NULL,
    phone NVARCHAR(50),
    join_date DATE NOT NULL,
    status NVARCHAR(20) NOT NULL
);

------------------------------------------------------------
-- 6. BORROWINGS
------------------------------------------------------------
CREATE TABLE Borrowings (
    borrowing_id INT IDENTITY(1,1) PRIMARY KEY,
    member_id INT NOT NULL,
    book_id INT NOT NULL,
    borrow_date DATE NOT NULL,
    due_date DATE NOT NULL,
    return_date DATE,
    FOREIGN KEY (member_id) REFERENCES Members(member_id),
    FOREIGN KEY (book_id) REFERENCES Books(book_id)
);

------------------------------------------------------------
-- 7. FINES
------------------------------------------------------------
CREATE TABLE Fines (
    fine_id INT IDENTITY(1,1) PRIMARY KEY,
    borrowing_id INT NOT NULL,
    fine_amount DECIMAL(10,2) NOT NULL,
    paid_amount DECIMAL(10,2) DEFAULT 0,
    fine_date DATE NOT NULL,
    payment_date DATE,
    FOREIGN KEY (borrowing_id) REFERENCES Borrowings(borrowing_id)
);

------------------------------------------------------------
-- 8. SAMPLE DATA INSERTS
------------------------------------------------------------

-- Authors
INSERT INTO Authors (first_name, last_name, biography, birth_year) VALUES
('George', 'Orwell', 'English novelist and critic', 1903),
('Jane', 'Austen', 'English novelist known for realism', 1775),
('J.K.', 'Rowling', 'British author of Harry Potter', 1965);

-- Books
INSERT INTO Books (title, isbn, publication_year, genre, total_copies, available_copies) VALUES
('1984', '9780451524935', 1949, 'Dystopian', 10, 6),
('Pride and Prejudice', '9780141439518', 1813, 'Romance', 8, 3),
('Harry Potter and the Sorcerer''s Stone', '9780590353427', 1997, 'Fantasy', 15, 10);

-- BookAuthors
INSERT INTO BookAuthors (book_id, author_id) VALUES
(1, 1),
(2, 2),
(3, 3);

-- Members
INSERT INTO Members (first_name, last_name, email, phone, join_date, status) VALUES
('Alice', 'Johnson', 'alice@example.com', '555-1234', '2022-01-10', 'active'),
('Bob', 'Smith', 'bob@example.com', '555-5678', '2023-03-15', 'active');

-- Borrowings
INSERT INTO Borrowings (member_id, book_id, borrow_date, due_date, return_date) VALUES
(1, 1, '2024-01-01', '2024-01-15', NULL),
(2, 3, '2024-01-05', '2024-01-20', '2024-01-18');

-- Fines
INSERT INTO Fines (borrowing_id, fine_amount, paid_amount, fine_date) VALUES
(1, 5.00, 0, '2024-01-20');

------------------------------------------------------------
-- 9. INDEXES (PERFORMANCE)
------------------------------------------------------------
CREATE INDEX idx_books_title ON Books(title);
CREATE INDEX idx_books_genre ON Books(genre);
CREATE INDEX idx_members_email ON Members(email);
CREATE INDEX idx_borrowings_member ON Borrowings(member_id);
CREATE INDEX idx_borrowings_book ON Borrowings(book_id);
CREATE INDEX idx_fines_borrowing ON Fines(borrowing_id);

------------------------------------------------------------
-- END OF SCRIPT
------------------------------------------------------------


/** DELIVERABLE  2: SQL Queries  Write SQL for these common operations:

2.1 Find available books
Show all books with available copies, including title, author(s), and copies available  **/

SELECT 
    b.book_id,
    b.title,
    STRING_AGG(a.first_name + ' ' + a.last_name, ', ') AS authors,
    b.available_copies
FROM Books b
JOIN BookAuthors ba ON b.book_id = ba.book_id
JOIN Authors a ON ba.author_id = a.author_id
WHERE b.available_copies > 0
GROUP BY b.book_id, b.title, b.available_copies
ORDER BY b.title;

/** 2.1  Member borrowing history
Show all books borrowed by a specific member, including dates and return status **/

-- Use @MemberId as a parameter
DECLARE @MemberId INT = 1;

SELECT 
    br.borrowing_id,
    b.title,
    STRING_AGG(a.first_name + ' ' + a.last_name, ', ') AS authors,
    br.borrow_date,
    br.due_date,
    br.return_date,
    CASE 
        WHEN br.return_date IS NULL THEN 'Not Returned'
        WHEN br.return_date > br.due_date THEN 'Returned Late'
        ELSE 'Returned On Time'
    END AS return_status
FROM Borrowings br
JOIN Books b ON br.book_id = b.book_id
JOIN BookAuthors ba ON b.book_id = ba.book_id
JOIN Authors a ON ba.author_id = a.author_id
WHERE br.member_id = @MemberId
GROUP BY br.borrowing_id, b.title, br.borrow_date, br.due_date, br.return_date
ORDER BY br.borrow_date DESC;

/**  Overdue books report
List books that are overdue, including member contact info and days overdue  **/

SELECT 
    br.borrowing_id,
    b.title,
    STRING_AGG(a.first_name + ' ' + a.last_name, ', ') AS authors,
    m.first_name + ' ' + m.last_name AS member_name,
    m.email,
    m.phone,
    br.borrow_date,
    br.due_date,
    DATEDIFF(DAY, br.due_date, CAST(GETDATE() AS DATE)) AS days_overdue
FROM Borrowings br
JOIN Books b ON br.book_id = b.book_id
JOIN BookAuthors ba ON b.book_id = ba.book_id
JOIN Authors a ON ba.author_id = a.author_id
JOIN Members m ON br.member_id = m.member_id
WHERE br.return_date IS NULL
  AND br.due_date < CAST(GETDATE() AS DATE)
GROUP BY br.borrowing_id, b.title, m.first_name, m.last_name, m.email, m.phone,
         br.borrow_date, br.due_date
ORDER BY days_overdue DESC;

/** Popular books  -  Top 10 most borrowed books in the last year **/

SELECT TOP 10
    b.book_id,
    b.title,
    STRING_AGG(a.first_name + ' ' + a.last_name, ', ') AS authors,
    COUNT(*) AS borrow_count
FROM Borrowings br
JOIN Books b ON br.book_id = b.book_id
JOIN BookAuthors ba ON b.book_id = ba.book_id
JOIN Authors a ON ba.author_id = a.author_id
WHERE br.borrow_date >= DATEADD(YEAR, -1, CAST(GETDATE() AS DATE))
GROUP BY b.book_id, b.title
ORDER BY borrow_count DESC;

/** Library statistics
Total books, active members, current loans **/

SELECT
    (SELECT COUNT(*) FROM Books) AS total_book_titles,
    (SELECT ISNULL(SUM(total_copies), 0) FROM Books) AS total_physical_copies,
    (SELECT COUNT(*) FROM Members WHERE status = 'active') AS active_members,
    (SELECT COUNT(*) FROM Borrowings WHERE return_date IS NULL) AS current_loans;

/**   MaxxPotential Project Library Management system (provided sample queries)
-- Authors Table
CREATE TABLE authors (
    author_id INT PRIMARY KEY AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    birth_year INT,
    biography TEXT,
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Books Table (Basic Structure - You may need to modify)
CREATE TABLE books (
    book_id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(200) NOT NULL,
    isbn VARCHAR(20) UNIQUE,
    publication_year INT,
    genre VARCHAR(50),
    total_copies INT DEFAULT 1,
    available_copies INT DEFAULT 1,
    -- Add author relationship
    -- Add other fields as needed
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Members Table (Basic Structure - You may need to modify)
CREATE TABLE members (
    member_id INT PRIMARY KEY AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(20),
    address TEXT,
    join_date DATE NOT NULL,
    status ENUM('active', 'inactive', 'suspended') DEFAULT 'active',
    created_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Sample Data for Testing
INSERT INTO authors (first_name, last_name, birth_year, biography) VALUES
('Jane', 'Austen', 1775, 'English novelist known for her wit and social commentary'),
('George', 'Orwell', 1903, 'English author famous for dystopian novels'),
('Harper', 'Lee', 1926, 'American novelist who wrote To Kill a Mockingbird'),
('J.K.', 'Rowling', 1965, 'British author of the Harry Potter series'),
('Stephen', 'King', 1947, 'American author of horror and supernatural fiction');

INSERT INTO members (first_name, last_name, email, phone, join_date) VALUES
('John', 'Smith', 'john.smith@email.com', '555-0101', '2024-01-15'),
('Sarah', 'Johnson', 'sarah.j@email.com', '555-0102', '2024-01-20'),
('Mike', 'Davis', 'mike.davis@email.com', '555-0103', '2024-02-01'),
('Lisa', 'Wilson', 'lisa.w@email.com', '555-0104', '2024-02-10'),
('Tom', 'Brown', 'tom.brown@email.com', '555-0105', '2024-02-15');

-- TODO: Complete your design by adding:
-- 1. Book-Author relationship table (if many-to-many)
-- 2. Borrowing/Loans table
-- 3. Fines table
-- 4. Any other tables you think are needed
-- 5. Foreign key constraints
-- 6. Indexes for performance

-- Sample Queries to Implement:
-- 1. Find all available books
-- 2. Get borrowing history for a member
-- 3. List overdue books
-- 4. Show most popular books
-- 5. Calculate total fines owed by member  **/