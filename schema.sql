-- [SQLite 전용] FK 검사 켜기 (접속마다 필요)
PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS rental;
DROP TABLE IF EXISTS book;
DROP TABLE IF EXISTS member;
DROP TABLE IF EXISTS category;

-- 책 분류
CREATE TABLE category (
    id   INTEGER PRIMARY KEY,
    name TEXT NOT NULL UNIQUE
);

-- 회원
CREATE TABLE member (
    id        INTEGER PRIMARY KEY,
    name      TEXT NOT NULL,
    email     TEXT NOT NULL UNIQUE,
    joined_at DATE NOT NULL
);

-- 책 (category 1:N book)
CREATE TABLE book (
    id          INTEGER PRIMARY KEY,
    title       TEXT    NOT NULL,
    author      TEXT    NOT NULL,
    category_id INTEGER NOT NULL,
    FOREIGN KEY (category_id) REFERENCES category(id)
);

-- 대여 기록 (member 1:N rental, book 1:N rental)
CREATE TABLE rental (
    id          INTEGER PRIMARY KEY,
    member_id   INTEGER     NOT NULL,
    book_id     INTEGER     NOT NULL,
    rented_at   DATE        NOT NULL,
    due_at      DATE        NOT NULL,
    returned_at DATE,
    status      TEXT        NOT NULL DEFAULT '대여중'
                CHECK (status IN ('대여중', '반납', '연체')),
    fee         INTEGER     NOT NULL CHECK (fee >= 0),
    FOREIGN KEY (member_id) REFERENCES member(id),
    FOREIGN KEY (book_id)   REFERENCES book(id),
    CHECK (due_at >= rented_at),
    CHECK (returned_at IS NULL OR returned_at >= rented_at)
);
