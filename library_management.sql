-- ============================================================
--  LIBRARY MANAGEMENT SYSTEM — T-SQL Script
--  Course   : CS160 Database Systems
--  Batch    : SE-25
--  Instructor: Ms. Saima Yasmeen
--  DBMS     : SQL Server (SSMS 19)
-- ============================================================

-- ============================================================
-- SECTION 1 : DDL — CREATE TABLES
-- ============================================================

-- Drop in reverse dependency order (if re-running)
IF OBJECT_ID('AuditLog',          'U') IS NOT NULL DROP TABLE AuditLog;
IF OBJECT_ID('FinePayment',        'U') IS NOT NULL DROP TABLE FinePayment;
IF OBJECT_ID('Fine',               'U') IS NOT NULL DROP TABLE Fine;
IF OBJECT_ID('Reservation',        'U') IS NOT NULL DROP TABLE Reservation;
IF OBJECT_ID('BorrowTransaction',  'U') IS NOT NULL DROP TABLE BorrowTransaction;
IF OBJECT_ID('BookCopy',           'U') IS NOT NULL DROP TABLE BookCopy;
IF OBJECT_ID('BookAuthor',         'U') IS NOT NULL DROP TABLE BookAuthor;
IF OBJECT_ID('Book',               'U') IS NOT NULL DROP TABLE Book;
IF OBJECT_ID('Author',             'U') IS NOT NULL DROP TABLE Author;
IF OBJECT_ID('Publisher',          'U') IS NOT NULL DROP TABLE Publisher;
IF OBJECT_ID('Category',           'U') IS NOT NULL DROP TABLE Category;
IF OBJECT_ID('Member',             'U') IS NOT NULL DROP TABLE Member;
IF OBJECT_ID('Staff',              'U') IS NOT NULL DROP TABLE Staff;
IF OBJECT_ID('Person',             'U') IS NOT NULL DROP TABLE Person;

-- ── SUPERTYPE ────────────────────────────────────────────────
CREATE TABLE Person (
    PersonID    INT           IDENTITY(1,1) PRIMARY KEY,
    FirstName   VARCHAR(50)   NOT NULL,
    LastName    VARCHAR(50)   NOT NULL,
    Email       VARCHAR(100)  NOT NULL UNIQUE,
    Phone       VARCHAR(20)   NOT NULL,
    Address     VARCHAR(200),
    Gender      VARCHAR(10)   CHECK (Gender IN ('Male','Female','Other')),
    DateOfBirth DATE,
    CreatedAt   DATETIME      DEFAULT GETDATE()
);

-- ── SUBTYPE : Member ─────────────────────────────────────────
CREATE TABLE Member (
    MemberID        INT          IDENTITY(1,1) PRIMARY KEY,
    PersonID        INT          NOT NULL UNIQUE
                                 REFERENCES Person(PersonID) ON DELETE CASCADE,
    MembershipType  VARCHAR(20)  NOT NULL CHECK (MembershipType IN ('Student','Faculty','Public')),
    MembershipStart DATE         NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    MembershipEnd   DATE         NOT NULL,
    MaxBorrowLimit  INT          NOT NULL DEFAULT 3
                                 CHECK (MaxBorrowLimit BETWEEN 1 AND 10),
    IsActive        BIT          NOT NULL DEFAULT 1
);

-- ── SUBTYPE : Staff ──────────────────────────────────────────
CREATE TABLE Staff (
    StaffID       INT          IDENTITY(1,1) PRIMARY KEY,
    PersonID      INT          NOT NULL UNIQUE
                               REFERENCES Person(PersonID) ON DELETE CASCADE,
    Role          VARCHAR(30)  NOT NULL CHECK (Role IN ('Librarian','Assistant','Admin')),
    Department    VARCHAR(50),
    Salary        DECIMAL(10,2) CHECK (Salary > 0),
    HireDate      DATE         NOT NULL DEFAULT CAST(GETDATE() AS DATE)
);

-- ── CATEGORY ─────────────────────────────────────────────────
CREATE TABLE Category (
    CategoryID   INT          IDENTITY(1,1) PRIMARY KEY,
    CategoryName VARCHAR(60)  NOT NULL UNIQUE,
    Description  VARCHAR(200)
);

-- ── PUBLISHER ────────────────────────────────────────────────
CREATE TABLE Publisher (
    PublisherID   INT          IDENTITY(1,1) PRIMARY KEY,
    PublisherName VARCHAR(100) NOT NULL UNIQUE,
    Country       VARCHAR(50),
    Website       VARCHAR(150)
);

-- ── AUTHOR ───────────────────────────────────────────────────
CREATE TABLE Author (
    AuthorID    INT          IDENTITY(1,1) PRIMARY KEY,
    FirstName   VARCHAR(50)  NOT NULL,
    LastName    VARCHAR(50)  NOT NULL,
    Nationality VARCHAR(50),
    BirthYear   INT          CHECK (BirthYear BETWEEN 1000 AND 2100)
);

-- ── BOOK ─────────────────────────────────────────────────────
CREATE TABLE Book (
    BookID       INT            IDENTITY(1,1) PRIMARY KEY,
    ISBN         VARCHAR(20)    NOT NULL UNIQUE,
    Title        VARCHAR(200)   NOT NULL,
    CategoryID   INT            NOT NULL REFERENCES Category(CategoryID),
    PublisherID  INT            NOT NULL REFERENCES Publisher(PublisherID),
    PublishYear  INT            CHECK (PublishYear BETWEEN 1000 AND 2100),
    Edition      VARCHAR(20),
    Language     VARCHAR(30)    NOT NULL DEFAULT 'English',
    TotalCopies  INT            NOT NULL DEFAULT 1 CHECK (TotalCopies >= 1),
    ShelfLocation VARCHAR(20)
);

-- ── ASSOCIATIVE : BookAuthor (M:N) ───────────────────────────
CREATE TABLE BookAuthor (
    BookID    INT NOT NULL REFERENCES Book(BookID)   ON DELETE CASCADE,
    AuthorID  INT NOT NULL REFERENCES Author(AuthorID) ON DELETE CASCADE,
    Role      VARCHAR(30) DEFAULT 'Primary',
    PRIMARY KEY (BookID, AuthorID)
);

-- ── WEAK ENTITY : BookCopy ───────────────────────────────────
CREATE TABLE BookCopy (
    CopyID      INT          IDENTITY(1,1) PRIMARY KEY,
    BookID      INT          NOT NULL REFERENCES Book(BookID) ON DELETE CASCADE,
    CopyNumber  INT          NOT NULL,
    Condition   VARCHAR(20)  NOT NULL DEFAULT 'Good'
                             CHECK (Condition IN ('New','Good','Fair','Damaged')),
    IsAvailable BIT          NOT NULL DEFAULT 1,
    UNIQUE (BookID, CopyNumber)
);

-- ── BORROW TRANSACTION ───────────────────────────────────────
CREATE TABLE BorrowTransaction (
    TransactionID  INT          IDENTITY(1,1) PRIMARY KEY,
    MemberID       INT          NOT NULL REFERENCES Member(MemberID),
    CopyID         INT          NOT NULL REFERENCES BookCopy(CopyID),
    StaffID        INT          NOT NULL REFERENCES Staff(StaffID),
    BorrowDate     DATE         NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    DueDate        DATE         NOT NULL,
    ReturnDate     DATE,
    Status         VARCHAR(20)  NOT NULL DEFAULT 'Active'
                                CHECK (Status IN ('Active','Returned','Overdue')),
    CHECK (DueDate > BorrowDate)
);

-- ── RESERVATION ──────────────────────────────────────────────
CREATE TABLE Reservation (
    ReservationID  INT          IDENTITY(1,1) PRIMARY KEY,
    MemberID       INT          NOT NULL REFERENCES Member(MemberID),
    BookID         INT          NOT NULL REFERENCES Book(BookID),
    ReservedOn     DATETIME     NOT NULL DEFAULT GETDATE(),
    ExpiresOn      DATETIME     NOT NULL,
    ReservStatus   VARCHAR(20)  NOT NULL DEFAULT 'Pending'
                                CHECK (ReservStatus IN ('Pending','Fulfilled','Cancelled','Expired'))
);

-- ── FINE ─────────────────────────────────────────────────────
CREATE TABLE Fine (
    FineID        INT           IDENTITY(1,1) PRIMARY KEY,
    TransactionID INT           NOT NULL UNIQUE REFERENCES BorrowTransaction(TransactionID),
    FineAmount    DECIMAL(8,2)  NOT NULL CHECK (FineAmount > 0),
    Reason        VARCHAR(100)  NOT NULL DEFAULT 'Overdue',
    IssuedOn      DATE          NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    IsPaid        BIT           NOT NULL DEFAULT 0
);

-- ── FINE PAYMENT ─────────────────────────────────────────────
CREATE TABLE FinePayment (
    PaymentID   INT           IDENTITY(1,1) PRIMARY KEY,
    FineID      INT           NOT NULL REFERENCES Fine(FineID),
    AmountPaid  DECIMAL(8,2)  NOT NULL CHECK (AmountPaid > 0),
    PaidOn      DATETIME      NOT NULL DEFAULT GETDATE(),
    Method      VARCHAR(20)   NOT NULL CHECK (Method IN ('Cash','Card','Online'))
);

-- ── AUDIT LOG ────────────────────────────────────────────────
CREATE TABLE AuditLog (
    LogID       INT           IDENTITY(1,1) PRIMARY KEY,
    TableName   VARCHAR(50)   NOT NULL,
    Operation   VARCHAR(10)   NOT NULL,
    RecordID    INT,
    ChangedBy   VARCHAR(100),
    ChangeTime  DATETIME      DEFAULT GETDATE(),
    OldData     VARCHAR(MAX),
    NewData     VARCHAR(MAX)
);
GO

-- ============================================================
-- SECTION 2 : TRIGGERS
-- ============================================================

-- TRIGGER 1 : BEFORE INSERT — Validate member borrow limit
-- (SQL Server uses INSTEAD OF for pre-insert validation)
GO
CREATE OR ALTER TRIGGER trg_CheckBorrowLimit
ON BorrowTransaction
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Check if member has reached their borrow limit
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN Member m ON i.MemberID = m.MemberID
        WHERE (
            SELECT COUNT(*) FROM BorrowTransaction bt
            WHERE bt.MemberID = i.MemberID AND bt.Status = 'Active'
        ) >= m.MaxBorrowLimit
    )
    BEGIN
        RAISERROR('Member has reached maximum borrow limit.', 16, 1);
        RETURN;
    END

    -- Proceed with insert
    INSERT INTO BorrowTransaction (MemberID, CopyID, StaffID, BorrowDate, DueDate, ReturnDate, Status)
    SELECT MemberID, CopyID, StaffID, BorrowDate, DueDate, ReturnDate, Status FROM inserted;
END;
GO

-- TRIGGER 2 : AFTER INSERT on BorrowTransaction — Mark copy unavailable
CREATE OR ALTER TRIGGER trg_MarkCopyUnavailable
ON BorrowTransaction
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE BookCopy
    SET IsAvailable = 0
    WHERE CopyID IN (SELECT CopyID FROM inserted);
END;
GO

-- TRIGGER 3 : AFTER UPDATE on BorrowTransaction — Mark copy available on return
CREATE OR ALTER TRIGGER trg_MarkCopyAvailable
ON BorrowTransaction
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- When status changes to Returned, free the copy
    UPDATE BookCopy
    SET IsAvailable = 1
    WHERE CopyID IN (
        SELECT CopyID FROM inserted WHERE Status = 'Returned'
    );

    -- Auto-generate fine if overdue
    INSERT INTO Fine (TransactionID, FineAmount, Reason, IssuedOn, IsPaid)
    SELECT
        i.TransactionID,
        DATEDIFF(DAY, i.DueDate, CAST(GETDATE() AS DATE)) * 10.00,
        'Overdue Return',
        CAST(GETDATE() AS DATE),
        0
    FROM inserted i
    JOIN deleted d ON i.TransactionID = d.TransactionID
    WHERE i.Status = 'Returned'
      AND i.ReturnDate > i.DueDate
      AND NOT EXISTS (SELECT 1 FROM Fine f WHERE f.TransactionID = i.TransactionID);
END;
GO

-- TRIGGER 4 : AFTER INSERT on BorrowTransaction — Audit log
CREATE OR ALTER TRIGGER trg_AuditBorrow
ON BorrowTransaction
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO AuditLog (TableName, Operation, RecordID, ChangedBy, NewData)
    SELECT
        'BorrowTransaction',
        'INSERT',
        TransactionID,
        SYSTEM_USER,
        CONCAT('MemberID=', MemberID, ' CopyID=', CopyID, ' BorrowDate=', BorrowDate)
    FROM inserted;
END;
GO

-- ============================================================
-- SECTION 3 : VIEWS
-- ============================================================

-- VIEW 1 : Currently borrowed books with member details
CREATE OR ALTER VIEW vw_ActiveBorrows AS
SELECT
    bt.TransactionID,
    CONCAT(p.FirstName, ' ', p.LastName)  AS MemberName,
    m.MembershipType,
    b.Title                               AS BookTitle,
    b.ISBN,
    bt.BorrowDate,
    bt.DueDate,
    DATEDIFF(DAY, GETDATE(), bt.DueDate)  AS DaysRemaining,
    bc.CopyNumber
FROM BorrowTransaction bt
JOIN Member m        ON bt.MemberID = m.MemberID
JOIN Person p        ON m.PersonID  = p.PersonID
JOIN BookCopy bc     ON bt.CopyID   = bc.CopyID
JOIN Book b          ON bc.BookID   = b.BookID
WHERE bt.Status = 'Active';
GO

-- VIEW 2 : Book catalogue with author and availability
CREATE OR ALTER VIEW vw_BookCatalogue AS
SELECT
    b.BookID,
    b.ISBN,
    b.Title,
    b.Edition,
    b.Language,
    b.PublishYear,
    c.CategoryName,
    pub.PublisherName,
    STRING_AGG(CONCAT(a.FirstName, ' ', a.LastName), ', ') AS Authors,
    b.TotalCopies,
    SUM(CAST(bc.IsAvailable AS INT))                        AS AvailableCopies,
    b.ShelfLocation
FROM Book b
JOIN Category  c   ON b.CategoryID   = c.CategoryID
JOIN Publisher pub ON b.PublisherID  = pub.PublisherID
JOIN BookCopy  bc  ON b.BookID       = bc.BookID
LEFT JOIN BookAuthor ba ON b.BookID  = ba.BookID
LEFT JOIN Author a      ON ba.AuthorID = a.AuthorID
GROUP BY b.BookID, b.ISBN, b.Title, b.Edition, b.Language,
         b.PublishYear, c.CategoryName, pub.PublisherName,
         b.TotalCopies, b.ShelfLocation;
GO

-- VIEW 3 : Unpaid fines summary per member
CREATE OR ALTER VIEW vw_UnpaidFines AS
SELECT
    CONCAT(p.FirstName, ' ', p.LastName) AS MemberName,
    p.Email,
    COUNT(f.FineID)                       AS TotalUnpaidFines,
    SUM(f.FineAmount)                     AS TotalAmountDue,
    MIN(f.IssuedOn)                       AS OldestFine
FROM Fine f
JOIN BorrowTransaction bt ON f.TransactionID = bt.TransactionID
JOIN Member m             ON bt.MemberID     = m.MemberID
JOIN Person p             ON m.PersonID      = p.PersonID
WHERE f.IsPaid = 0
GROUP BY p.PersonID, p.FirstName, p.LastName, p.Email;
GO

-- ============================================================
-- SECTION 4 : SAMPLE DATA INSERTION (15–20 rows per table)
-- ============================================================

-- Person
INSERT INTO Person (FirstName, LastName, Email, Phone, Address, Gender, DateOfBirth) VALUES
('Aisha',    'Khan',     'aisha.khan@email.com',     '0300-1111111', 'Karachi',     'Female', '2002-03-15'),
('Bilal',    'Ahmed',    'bilal.ahmed@email.com',    '0300-2222222', 'Lahore',      'Male',   '2001-07-22'),
('Sara',     'Malik',    'sara.malik@email.com',     '0300-3333333', 'Islamabad',   'Female', '2003-01-10'),
('Usman',    'Ali',      'usman.ali@email.com',      '0300-4444444', 'Peshawar',    'Male',   '2000-09-05'),
('Nadia',    'Hussain',  'nadia.hussain@email.com',  '0300-5555555', 'Quetta',      'Female', '1999-12-30'),
('Hamza',    'Raza',     'hamza.raza@email.com',     '0300-6666666', 'Karachi',     'Male',   '2002-04-18'),
('Zainab',   'Shah',     'zainab.shah@email.com',    '0300-7777777', 'Lahore',      'Female', '2001-11-25'),
('Farhan',   'Qureshi',  'farhan.qureshi@email.com', '0300-8888888', 'Islamabad',   'Male',   '2000-06-14'),
('Maryam',   'Baig',     'maryam.baig@email.com',    '0300-9999999', 'Karachi',     'Female', '2003-08-07'),
('Tariq',    'Siddiqui', 'tariq.siddiqui@email.com', '0301-1111111', 'Lahore',      'Male',   '1998-02-20'),
('Sana',     'Iqbal',    'sana.iqbal@email.com',     '0301-2222222', 'Islamabad',   'Female', '2002-05-15'),
('Kamran',   'Butt',     'kamran.butt@email.com',    '0301-3333333', 'Karachi',     'Male',   '2001-03-08'),
('Fatima',   'Nawaz',    'fatima.nawaz@email.com',   '0301-4444444', 'Lahore',      'Female', '2003-10-22'),
('Asad',     'Javed',    'asad.javed@email.com',     '0301-5555555', 'Islamabad',   'Male',   '2000-07-17'),
('Rabia',    'Zahid',    'rabia.zahid@email.com',    '0301-6666666', 'Karachi',     'Female', '1999-04-03'),
('Omar',     'Farooq',   'omar.farooq@email.com',    '0301-7777777', 'Peshawar',    'Male',   '2002-12-11'),
('Hira',     'Rashid',   'hira.rashid@email.com',    '0301-8888888', 'Lahore',      'Female', '2001-06-28'),
('Saad',     'Mirza',    'saad.mirza@email.com',     '0301-9999999', 'Islamabad',   'Male',   '2003-02-14'),
('Amna',     'Chaudhry', 'amna.chaudhry@email.com',  '0302-1111111', 'Karachi',     'Female', '2000-09-19'),
('Zubair',   'Ghani',    'zubair.ghani@email.com',   '0302-2222222', 'Lahore',      'Male',   '1998-11-05');

-- Member (PersonID 1–15 become members)
INSERT INTO Member (PersonID, MembershipType, MembershipStart, MembershipEnd, MaxBorrowLimit) VALUES
(1,  'Student',  '2026-01-01', '2027-01-01', 3),
(2,  'Faculty',  '2026-01-01', '2027-01-01', 7),
(3,  'Student',  '2026-02-01', '2027-02-01', 3),
(4,  'Public',   '2026-01-15', '2027-01-15', 2),
(5,  'Student',  '2026-01-01', '2027-01-01', 3),
(6,  'Faculty',  '2026-03-01', '2027-03-01', 7),
(7,  'Student',  '2026-01-10', '2027-01-10', 3),
(8,  'Public',   '2026-02-15', '2027-02-15', 2),
(9,  'Student',  '2026-01-01', '2027-01-01', 3),
(10, 'Faculty',  '2026-01-01', '2027-01-01', 7),
(11, 'Student',  '2026-04-01', '2027-04-01', 3),
(12, 'Public',   '2026-03-10', '2027-03-10', 2),
(13, 'Student',  '2026-01-20', '2027-01-20', 3),
(14, 'Faculty',  '2026-02-01', '2027-02-01', 7),
(15, 'Student',  '2026-01-05', '2027-01-05', 3);

-- Staff (PersonID 16–20 become staff)
INSERT INTO Staff (PersonID, Role, Department, Salary, HireDate) VALUES
(16, 'Librarian',  'Main Library',      55000.00, '2020-03-01'),
(17, 'Assistant',  'Reference Section', 35000.00, '2021-07-15'),
(18, 'Admin',      'Administration',    65000.00, '2019-01-10'),
(19, 'Librarian',  'Digital Section',   55000.00, '2022-05-20'),
(20, 'Assistant',  'Periodicals',       35000.00, '2023-02-01');

-- Category
INSERT INTO Category (CategoryName, Description) VALUES
('Computer Science',    'Programming, algorithms, databases, networking'),
('Mathematics',         'Pure and applied mathematics, statistics'),
('Physics',             'Classical and modern physics'),
('Literature',          'Fiction, poetry, drama, and criticism'),
('History',             'World and regional historical accounts'),
('Biology',             'Life sciences, genetics, ecology'),
('Economics',           'Micro, macro, and development economics'),
('Philosophy',          'Logic, ethics, metaphysics'),
('Engineering',         'Civil, mechanical, electrical engineering'),
('Psychology',          'Human behaviour and mental health'),
('Islamic Studies',     'Quran, Hadith, Fiqh'),
('Urdu Literature',     'Urdu prose and poetry'),
('Business Management', 'Marketing, HRM, finance'),
('Chemistry',           'Organic, inorganic, physical chemistry'),
('Geography',           'Physical and human geography');

-- Publisher
INSERT INTO Publisher (PublisherName, Country, Website) VALUES
('Pearson Education',       'USA',   'www.pearson.com'),
('McGraw-Hill',             'USA',   'www.mcgrawhill.com'),
('Oxford University Press', 'UK',    'www.oup.com'),
('Cambridge University Press','UK',  'www.cambridge.org'),
('Springer',                'Germany','www.springer.com'),
('Wiley',                   'USA',   'www.wiley.com'),
('O Reilly Media',          'USA',   'www.oreilly.com'),
('Addison-Wesley',          'USA',   'www.aw.com'),
('Penguin Books',           'UK',    'www.penguin.com'),
('HarperCollins',           'USA',   'www.harpercollins.com'),
('Sang-e-Meel Publications','Pakistan','www.sangemeel.com'),
('Ferozsons',               'Pakistan','www.ferozsons.com'),
('Maktaba Jadeed',          'Pakistan','www.maktabajadeed.com'),
('National Book Foundation','Pakistan','www.nbf.org.pk'),
('Ilmi Kitab Khana',        'Pakistan','www.ilmikitabkhana.pk');

-- Author
INSERT INTO Author (FirstName, LastName, Nationality, BirthYear) VALUES
('Abraham',    'Silberschatz',   'American',   1950),
('Henry',      'Korth',          'American',   1955),
('S.',         'Sudarshan',      'Indian',     1960),
('Donald',     'Knuth',          'American',   1938),
('Thomas',     'Cormen',         'American',   1956),
('Charles',    'Leiserson',      'American',   1953),
('Ronald',     'Rivest',         'American',   1947),
('Clifford',   'Stein',          'American',   1965),
('Mirza',      'Ghalib',         'Pakistani',  1797),
('Allama',     'Iqbal',          'Pakistani',  1877),
('James',      'Kurose',         'American',   1956),
('Keith',      'Ross',           'American',   1960),
('Andrew',     'Tanenbaum',      'Dutch',      1944),
('William',    'Stallings',      'American',   1945),
('Behrouz',    'Forouzan',       'Iranian',    1950),
('Ramez',      'Elmasri',        'American',   1952),
('Shamkant',   'Navathe',        'Indian',     1952),
('Syed',       'Ahmad',          'Pakistani',  1965),
('George',     'Orwell',         'British',    1903),
('Franz',      'Kafka',          'Czech',      1883);

-- Book
INSERT INTO Book (ISBN, Title, CategoryID, PublisherID, PublishYear, Edition, Language, TotalCopies, ShelfLocation) VALUES
('978-0-07-352332-3', 'Database System Concepts',              1,  2,  2020, '7th', 'English', 5, 'A1-01'),
('978-0-262-03384-8', 'Introduction to Algorithms',            1,  8,  2022, '4th', 'English', 4, 'A1-02'),
('978-0-13-359162-0', 'Computer Networks',                     1,  1,  2021, '6th', 'English', 3, 'A1-03'),
('978-0-13-468599-1', 'Operating System Concepts',             1,  1,  2018, '10th','English', 4, 'A1-04'),
('978-1-491-95016-0', 'Learning Python',                       1,  7,  2019, '5th', 'English', 3, 'A1-05'),
('978-0-07-338074-1', 'Discrete Mathematics',                  2,  2,  2018, '8th', 'English', 4, 'B1-01'),
('978-0-13-110362-7', 'The C Programming Language',            1,  1,  2017, '2nd', 'English', 3, 'A1-06'),
('978-0-19-852663-6', 'University Physics',                    3,  3,  2020, '15th','English', 3, 'C1-01'),
('978-0-06-112008-4', 'To Kill a Mockingbird',                 4, 10,  2002, '1st', 'English', 5, 'D1-01'),
('978-0-14-028329-7', 'Nineteen Eighty-Four',                  4,  9,  1949, '1st', 'English', 4, 'D1-02'),
('978-0-19-569576-0', 'Kulliyat-e-Ghalib',                    12, 12, 2015, '1st', 'Urdu',    3, 'L1-01'),
('978-0-19-547763-4', 'Bang-e-Dara',                          12, 12, 2010, '1st', 'Urdu',    3, 'L1-02'),
('978-0-07-340187-2', 'Principles of Economics',               7,  2,  2019, '8th', 'English', 4, 'E1-01'),
('978-1-119-32089-7', 'Fundamentals of Data Engineering',      1,  6,  2022, '1st', 'English', 2, 'A1-07'),
('978-0-13-235088-4', 'Artificial Intelligence: A Modern Approach', 1, 1, 2020, '4th','English',3,'A1-08'),
('978-0-07-811807-5', 'Database Management Systems',           1,  2,  2017, '3rd', 'English', 4, 'A1-09'),
('978-0-13-604920-5', 'Clean Code',                            1,  1,  2008, '1st', 'English', 3, 'A1-10'),
('978-0-596-51774-8', 'JavaScript: The Good Parts',            1,  7,  2008, '1st', 'English', 3, 'A1-11'),
('978-0-201-63361-0', 'Design Patterns',                       1,  8,  1994, '1st', 'English', 2, 'A1-12'),
('978-0-07-249983-6', 'Data Structures and Algorithms',        1,  2,  2014, '4th', 'English', 4, 'A1-13');

-- BookAuthor
INSERT INTO BookAuthor (BookID, AuthorID, Role) VALUES
(1,  1,  'Primary'), (1,  2,  'Co-Author'), (1, 3, 'Co-Author'),
(2,  5,  'Primary'), (2,  6,  'Co-Author'), (2, 7, 'Co-Author'), (2, 8, 'Co-Author'),
(3,  11, 'Primary'), (3,  12, 'Co-Author'),
(4,  1,  'Primary'),
(5,  4,  'Primary'),
(6,  4,  'Primary'),
(7,  5,  'Primary'),
(8,  14, 'Primary'),
(9,  19, 'Primary'),
(10, 19, 'Primary'),
(11, 9,  'Primary'),
(12, 10, 'Primary'),
(13, 5,  'Primary'),
(14, 16, 'Primary'), (14, 17, 'Co-Author'),
(15, 5,  'Primary'),
(16, 16, 'Primary'), (16, 17, 'Co-Author'),
(17, 14, 'Primary'),
(18, 15, 'Primary'),
(19, 13, 'Primary'),
(20, 4,  'Primary');

-- BookCopy (2-5 copies per book)
INSERT INTO BookCopy (BookID, CopyNumber, Condition, IsAvailable) VALUES
(1,1,'Good',1),(1,2,'Good',1),(1,3,'New',1),(1,4,'Fair',1),(1,5,'Good',1),
(2,1,'New',1),(2,2,'Good',1),(2,3,'Good',1),(2,4,'Fair',1),
(3,1,'Good',1),(3,2,'Good',1),(3,3,'Fair',1),
(4,1,'Good',1),(4,2,'New',1),(4,3,'Good',1),(4,4,'Fair',1),
(5,1,'New',1),(5,2,'Good',1),(5,3,'Good',1),
(6,1,'Good',1),(6,2,'Fair',1),(6,3,'Good',1),(6,4,'New',1),
(7,1,'Fair',1),(7,2,'Good',1),(7,3,'Damaged',1),
(8,1,'Good',1),(8,2,'Good',1),(8,3,'New',1),
(9,1,'Good',1),(9,2,'New',1),(9,3,'Good',1),(9,4,'Fair',1),(9,5,'Good',1),
(10,1,'Good',1),(10,2,'Fair',1),(10,3,'New',1),(10,4,'Good',1),
(11,1,'Good',1),(11,2,'Fair',1),(11,3,'Good',1),
(12,1,'Good',1),(12,2,'New',1),(12,3,'Fair',1),
(13,1,'New',1),(13,2,'Good',1),(13,3,'Good',1),(13,4,'Fair',1),
(14,1,'New',1),(14,2,'Good',1),
(15,1,'New',1),(15,2,'Good',1),(15,3,'Fair',1),
(16,1,'Good',1),(16,2,'Fair',1),(16,3,'Good',1),(16,4,'New',1),
(17,1,'Good',1),(17,2,'Good',1),(17,3,'New',1),
(18,1,'Good',1),(18,2,'Fair',1),(18,3,'Good',1),
(19,1,'Fair',1),(19,2,'Good',1),
(20,1,'Good',1),(20,2,'New',1),(20,3,'Good',1),(20,4,'Fair',1);

-- BorrowTransaction (triggers will manage copy availability automatically)
-- Disable triggers temporarily for clean data population
DISABLE TRIGGER trg_CheckBorrowLimit   ON BorrowTransaction;
DISABLE TRIGGER trg_MarkCopyUnavailable ON BorrowTransaction;
DISABLE TRIGGER trg_AuditBorrow         ON BorrowTransaction;

INSERT INTO BorrowTransaction (MemberID, CopyID, StaffID, BorrowDate, DueDate, ReturnDate, Status) VALUES
(1,  1,  1, '2026-04-01', '2026-04-15', '2026-04-14', 'Returned'),
(2,  6,  2, '2026-04-05', '2026-04-26', '2026-04-25', 'Returned'),
(3,  11, 1, '2026-04-10', '2026-04-24', NULL,          'Active'),
(4,  21, 3, '2026-04-12', '2026-04-26', NULL,          'Active'),
(5,  26, 2, '2026-03-20', '2026-04-03', '2026-04-10',  'Returned'),
(6,  31, 1, '2026-04-15', '2026-05-06', NULL,           'Active'),
(7,  36, 4, '2026-04-02', '2026-04-16', '2026-04-15', 'Returned'),
(8,  41, 3, '2026-03-15', '2026-03-29', '2026-04-05',  'Returned'),
(9,  2,  2, '2026-05-01', '2026-05-15', NULL,           'Active'),
(10, 7,  1, '2026-05-03', '2026-05-24', NULL,           'Active'),
(11, 12, 4, '2026-04-20', '2026-05-04', '2026-05-03', 'Returned'),
(12, 22, 3, '2026-04-25', '2026-05-09', NULL,           'Active'),
(13, 27, 2, '2026-04-18', '2026-05-02', '2026-05-02', 'Returned'),
(14, 32, 1, '2026-05-05', '2026-05-26', NULL,           'Active'),
(15, 37, 5, '2026-04-28', '2026-05-12', '2026-05-11', 'Returned'),
(1,  3,  2, '2026-05-10', '2026-05-24', NULL,           'Active'),
(2,  8,  1, '2026-05-12', '2026-06-02', NULL,           'Active'),
(3,  13, 3, '2026-03-01', '2026-03-15', '2026-03-28',  'Returned'),
(4,  23, 4, '2026-05-20', '2026-06-03', NULL,           'Active'),
(5,  42, 5, '2026-05-22', '2026-06-05', NULL,           'Active');

ENABLE TRIGGER trg_CheckBorrowLimit   ON BorrowTransaction;
ENABLE TRIGGER trg_MarkCopyUnavailable ON BorrowTransaction;
ENABLE TRIGGER trg_AuditBorrow         ON BorrowTransaction;

-- Update availability for active transactions
UPDATE BookCopy SET IsAvailable = 0
WHERE CopyID IN (
    SELECT CopyID FROM BorrowTransaction WHERE Status = 'Active'
);

-- Reservation
INSERT INTO Reservation (MemberID, BookID, ReservedOn, ExpiresOn, ReservStatus) VALUES
(1,  2,  '2026-05-01 10:00', '2026-05-08 10:00', 'Pending'),
(3,  5,  '2026-05-03 11:00', '2026-05-10 11:00', 'Pending'),
(5,  15, '2026-04-25 09:00', '2026-05-02 09:00', 'Expired'),
(7,  1,  '2026-05-10 14:00', '2026-05-17 14:00', 'Fulfilled'),
(9,  7,  '2026-05-12 16:00', '2026-05-19 16:00', 'Pending'),
(11, 3,  '2026-04-20 09:30', '2026-04-27 09:30', 'Cancelled'),
(13, 10, '2026-05-15 11:00', '2026-05-22 11:00', 'Pending'),
(2,  14, '2026-05-18 13:00', '2026-05-25 13:00', 'Pending'),
(4,  19, '2026-05-20 10:00', '2026-05-27 10:00', 'Pending'),
(6,  6,  '2026-05-22 15:00', '2026-05-29 15:00', 'Pending'),
(8,  8,  '2026-05-05 12:00', '2026-05-12 12:00', 'Expired'),
(10, 11, '2026-05-25 09:00', '2026-06-01 09:00', 'Pending'),
(12, 12, '2026-05-28 11:00', '2026-06-04 11:00', 'Pending'),
(14, 4,  '2026-05-30 14:00', '2026-06-06 14:00', 'Pending'),
(15, 17, '2026-06-01 10:00', '2026-06-08 10:00', 'Pending');

-- Fine (for overdue returned transactions: TransactionIDs 5, 8, 18)
INSERT INTO Fine (TransactionID, FineAmount, Reason, IssuedOn, IsPaid) VALUES
(5,  70.00, 'Overdue Return', '2026-04-10', 1),
(8,  70.00, 'Overdue Return', '2026-04-05', 0),
(18, 130.00,'Overdue Return', '2026-03-28', 0);

-- FinePayment (for paid fine)
INSERT INTO FinePayment (FineID, AmountPaid, PaidOn, Method) VALUES
(1, 70.00, '2026-04-11 10:30', 'Cash');

-- ============================================================
-- SECTION 5 : ADVANCED SQL QUERIES
-- ============================================================

-- ── QUERY 1 : 3-Table JOIN — Books borrowed by Faculty members
SELECT
    b.Title,
    b.ISBN,
    CONCAT(p.FirstName, ' ', p.LastName) AS FacultyName,
    bt.BorrowDate,
    bt.DueDate,
    bt.Status
FROM BorrowTransaction bt
JOIN Member m    ON bt.MemberID  = m.MemberID
JOIN Person p    ON m.PersonID   = p.PersonID
JOIN BookCopy bc ON bt.CopyID    = bc.CopyID
JOIN Book b      ON bc.BookID    = b.BookID
WHERE m.MembershipType = 'Faculty'
ORDER BY bt.BorrowDate DESC;

-- ── QUERY 2 : 4-Table JOIN — Staff who issued books with fine details
SELECT
    CONCAT(sp.FirstName, ' ', sp.LastName)  AS IssuingStaff,
    s.Role,
    CONCAT(mp.FirstName, ' ', mp.LastName)  AS MemberName,
    b.Title                                  AS BookTitle,
    f.FineAmount,
    f.Reason,
    CASE WHEN f.IsPaid = 1 THEN 'Paid' ELSE 'Unpaid' END AS FineStatus
FROM BorrowTransaction bt
JOIN Staff  s    ON bt.StaffID   = s.StaffID
JOIN Person sp   ON s.PersonID   = sp.PersonID
JOIN Member m    ON bt.MemberID  = m.MemberID
JOIN Person mp   ON m.PersonID   = mp.PersonID
JOIN BookCopy bc ON bt.CopyID    = bc.CopyID
JOIN Book b      ON bc.BookID    = b.BookID
JOIN Fine f      ON bt.TransactionID = f.TransactionID;

-- ── QUERY 3 : GROUP BY + HAVING — Categories with more than 3 books
SELECT
    c.CategoryName,
    COUNT(b.BookID)          AS TotalBooks,
    SUM(b.TotalCopies)       AS TotalCopies,
    AVG(b.PublishYear)       AS AvgPublishYear,
    MAX(b.PublishYear)       AS NewestBook,
    MIN(b.PublishYear)       AS OldestBook
FROM Category c
JOIN Book b ON c.CategoryID = b.CategoryID
GROUP BY c.CategoryName
HAVING COUNT(b.BookID) > 3
ORDER BY TotalBooks DESC;

-- ── QUERY 4 : GROUP BY — Most active borrowers
SELECT
    CONCAT(p.FirstName, ' ', p.LastName) AS MemberName,
    m.MembershipType,
    COUNT(bt.TransactionID)              AS TotalBorrows,
    SUM(CASE WHEN bt.Status='Active'   THEN 1 ELSE 0 END) AS CurrentlyBorrowed,
    SUM(CASE WHEN bt.Status='Returned' THEN 1 ELSE 0 END) AS Returned
FROM Member m
JOIN Person p ON m.PersonID = p.PersonID
LEFT JOIN BorrowTransaction bt ON m.MemberID = bt.MemberID
GROUP BY m.MemberID, p.FirstName, p.LastName, m.MembershipType
ORDER BY TotalBorrows DESC;

-- ── QUERY 5 : Subquery with IN — Members who have NEVER borrowed
SELECT
    CONCAT(p.FirstName, ' ', p.LastName) AS MemberName,
    p.Email,
    m.MembershipType,
    m.MembershipStart
FROM Member m
JOIN Person p ON m.PersonID = p.PersonID
WHERE m.MemberID NOT IN (
    SELECT DISTINCT MemberID FROM BorrowTransaction
);

-- ── QUERY 6 : Subquery with EXISTS — Books that have active reservations
SELECT b.Title, b.ISBN, c.CategoryName,
    (SELECT COUNT(*) FROM Reservation r
     WHERE r.BookID = b.BookID AND r.ReservStatus = 'Pending') AS PendingReservations
FROM Book b
JOIN Category c ON b.CategoryID = c.CategoryID
WHERE EXISTS (
    SELECT 1 FROM Reservation r
    WHERE r.BookID = b.BookID AND r.ReservStatus = 'Pending'
)
ORDER BY PendingReservations DESC;

-- ── QUERY 7 : Correlated Subquery — Books borrowed more than average
SELECT b.Title, b.ISBN, BorrowCount
FROM (
    SELECT bc.BookID, COUNT(*) AS BorrowCount
    FROM BorrowTransaction bt
    JOIN BookCopy bc ON bt.CopyID = bc.CopyID
    GROUP BY bc.BookID
) AS BookBorrows
JOIN Book b ON BookBorrows.BookID = b.BookID
WHERE BorrowCount > (
    SELECT AVG(cnt) FROM (
        SELECT COUNT(*) AS cnt
        FROM BorrowTransaction bt2
        JOIN BookCopy bc2 ON bt2.CopyID = bc2.CopyID
        GROUP BY bc2.BookID
    ) AS Avg_CTE
)
ORDER BY BorrowCount DESC;

-- ── QUERY 8 : Subquery with ANY — Members whose fine is higher than any student fine
SELECT DISTINCT
    CONCAT(p.FirstName, ' ', p.LastName) AS MemberName,
    m.MembershipType,
    f.FineAmount
FROM Fine f
JOIN BorrowTransaction bt ON f.TransactionID = bt.TransactionID
JOIN Member m  ON bt.MemberID = m.MemberID
JOIN Person p  ON m.PersonID  = p.PersonID
WHERE f.FineAmount > ANY (
    SELECT f2.FineAmount
    FROM Fine f2
    JOIN BorrowTransaction bt2 ON f2.TransactionID = bt2.TransactionID
    JOIN Member m2 ON bt2.MemberID = m2.MemberID
    WHERE m2.MembershipType = 'Student'
);

-- ============================================================
-- END OF SCRIPT
-- ============================================================
