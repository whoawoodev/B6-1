-- [SQLite 전용] FK 검사 켜기 (접속마다 필요)
PRAGMA foreign_keys = ON;


-- ---------------- 기본 조회 ----------------

-- [Q01] 아직 반납하지 않은(대여중) 기록을 최근 대여일 순으로 보기 — WHERE, ORDER BY
SELECT id, member_id, book_id, rented_at, due_at
FROM rental
WHERE status = '대여중'
ORDER BY rented_at DESC;

-- [Q02] 가장 최근 대여 5건 보기 — ORDER BY, LIMIT
SELECT id, member_id, book_id, rented_at
FROM rental
ORDER BY rented_at DESC
LIMIT 5;

-- [Q03] 11월 대여 중 대여료 1000원 이상인 기록을 대여료 높은 순으로 보기 — WHERE(AND, BETWEEN), ORDER BY 2개 기준
SELECT id, member_id, book_id, rented_at, fee
FROM rental
WHERE rented_at BETWEEN '2026-11-01' AND '2026-11-30'
  AND fee >= 1000
ORDER BY fee DESC, rented_at;

-- [Q04] 제목에 '의'가 들어간 책 검색 — WHERE LIKE
SELECT id, title, author
FROM book
WHERE title LIKE '%의%'
ORDER BY title;


-- ---------------- 조인 ----------------

-- [Q05] 대여 기록에 회원 이름과 책 제목을 붙여 보기 — INNER JOIN 2번 (rental-member, rental-book)
SELECT rental.id, member.name, book.title, rental.rented_at, rental.status
FROM rental
INNER JOIN member ON rental.member_id = member.id
INNER JOIN book   ON rental.book_id   = book.id
ORDER BY rental.rented_at DESC;

-- [Q06] 책마다 분류 이름을 붙여 보기 — INNER JOIN (book-category)
SELECT book.id, book.title, book.author, category.name AS category
FROM book
INNER JOIN category ON book.category_id = category.id
ORDER BY category.name, book.title;

-- [Q07] 한 번도 대여하지 않은 회원 찾기 — LEFT JOIN + IS NULL
SELECT member.id, member.name, member.email
FROM member
LEFT JOIN rental ON rental.member_id = member.id
WHERE rental.id IS NULL;

-- [Q08] 책별 대여 횟수 (한 번도 안 빌려간 책도 0으로 표시) — LEFT JOIN + GROUP BY
SELECT book.title, COUNT(rental.id) AS rental_count
FROM book
LEFT JOIN rental ON rental.book_id = book.id
GROUP BY book.id, book.title
ORDER BY rental_count DESC, book.title;


-- ---------------- 집계 ----------------

-- [Q09] 회원별 대여 횟수와 대여료 합계 — COUNT, SUM, GROUP BY
SELECT member.name,
       COUNT(*)        AS rental_count,
       SUM(rental.fee) AS total_fee
FROM rental
INNER JOIN member ON rental.member_id = member.id
GROUP BY member.id, member.name
ORDER BY rental_count DESC, total_fee DESC;

-- [Q10] 분류별 대여 횟수와 평균 대여료 — COUNT, AVG, GROUP BY
SELECT category.name,
       COUNT(*)                 AS rental_count,
       ROUND(AVG(rental.fee), 1) AS avg_fee
FROM rental
INNER JOIN book     ON rental.book_id   = book.id
INNER JOIN category ON book.category_id = category.id
GROUP BY category.id, category.name
ORDER BY rental_count DESC, category.name;

-- [Q11] 2번 이상 빌린 회원만 보기 — COUNT, GROUP BY + HAVING
SELECT member_id, COUNT(*) AS rental_count
FROM rental
GROUP BY member_id
HAVING COUNT(*) >= 2
ORDER BY rental_count DESC, member_id;


-- ---------------- 서브쿼리 ----------------

-- [Q12] 한 번도 대여되지 않은 책 찾기 — WHERE NOT IN (서브쿼리)
SELECT id, title, author
FROM book
WHERE id NOT IN (SELECT book_id FROM rental);


-- ---------------- 수정·삭제 ----------------

-- [Q13] 반납 예정일이 지났는데 반납 안 한 대여를 '연체'로 바꾸기 — UPDATE
UPDATE rental
SET status = '연체'
WHERE returned_at IS NULL
  AND due_at < '2026-11-28';
-- 확인: 연체로 바뀐 기록
SELECT id, member_id, book_id, rented_at, due_at, status
FROM rental
WHERE status = '연체';

-- [Q14] 대여 기록이 없는 10번 회원 탈퇴 처리 — DELETE
DELETE FROM member
WHERE id = 10;
-- 확인: 남은 회원 수와 10번 회원 존재 여부
SELECT COUNT(*) AS member_count,
       SUM(CASE WHEN id = 10 THEN 1 ELSE 0 END) AS id10_exists
FROM member;


-- ---------------- 인덱스 ----------------

-- [Q15] rental.member_id에 인덱스 만들기 — CREATE INDEX
-- 이유: 회원별 대여 조회와 member JOIN에 member_id가 자주 쓰여서, rental 전체를 훑지 않고 바로 찾게 하려고
SELECT '인덱스 만들기 전' AS step;
-- [SQLite 전용] EXPLAIN QUERY PLAN
EXPLAIN QUERY PLAN SELECT * FROM rental WHERE member_id = 1;
CREATE INDEX IF NOT EXISTS idx_rental_member_id ON rental(member_id);
SELECT '인덱스 만든 후' AS step;
-- [SQLite 전용] EXPLAIN QUERY PLAN
EXPLAIN QUERY PLAN SELECT * FROM rental WHERE member_id = 1;


-- ---------------- JOIN과 서브쿼리 비교 ----------------

-- [Q16] 한 번이라도 대여한 회원 찾기 — INNER JOIN + DISTINCT
SELECT DISTINCT member.id, member.name
FROM member
INNER JOIN rental ON rental.member_id = member.id
ORDER BY member.id;

-- [Q17] 같은 요구를 서브쿼리로 — WHERE IN
SELECT id, name
FROM member
WHERE id IN (SELECT member_id FROM rental)
ORDER BY id;

-- [Q18] 같은 요구를 서브쿼리로 — WHERE EXISTS
SELECT id, name
FROM member
WHERE EXISTS (
    SELECT 1 FROM rental WHERE rental.member_id = member.id
)
ORDER BY id;


-- ---------------- FK 에러 확인 ----------------

-- [Q19] 없는 회원(99번)의 대여 기록 넣기 — FK 에러
INSERT INTO rental (id, member_id, book_id, rented_at, due_at, returned_at, status, fee)
VALUES (100, 99, 1, '2026-11-28', '2026-12-12', NULL, '대여중', 1000);

-- [Q20] 대여 기록이 있는 회원(1번) 삭제 — FK 에러
DELETE FROM member WHERE id = 1;

-- [Q21] 99번 회원을 먼저 넣고 대여 기록 넣기 — 성공 후 되돌리기
INSERT INTO member (id, name, email, joined_at)
VALUES (99, '신규회원', 'new@mail.com', '2026-11-28');
INSERT INTO rental (id, member_id, book_id, rented_at, due_at, returned_at, status, fee)
VALUES (100, 99, 13, '2026-11-28', '2026-12-12', NULL, '대여중', 1000);
SELECT rental.id, member.name, book.title, rental.rented_at
FROM rental
INNER JOIN member ON rental.member_id = member.id
INNER JOIN book   ON rental.book_id   = book.id
WHERE rental.id = 100;
DELETE FROM rental WHERE id = 100;
DELETE FROM member WHERE id = 99;


-- ---------------- 지표 ----------------

-- [Q22] 월별 대여 건수와 대여료 합계 — SUBSTR, GROUP BY
SELECT SUBSTR(rented_at, 1, 7) AS month,
       COUNT(*)                AS rental_count,
       SUM(fee)                AS total_fee
FROM rental
GROUP BY SUBSTR(rented_at, 1, 7)
ORDER BY month;

-- [Q23] 가장 많이 빌려간 책 TOP 5 — GROUP BY, ORDER BY, LIMIT
SELECT book.title,
       category.name AS category,
       COUNT(*)      AS rental_count
FROM rental
INNER JOIN book     ON rental.book_id   = book.id
INNER JOIN category ON book.category_id = category.id
GROUP BY book.id, book.title, category.name
ORDER BY rental_count DESC, book.title
LIMIT 5;

-- [Q24] 회원별 연체 횟수와 연체율 — CASE, SUM, GROUP BY
SELECT member.name,
       COUNT(*) AS rental_count,
       SUM(CASE
             WHEN rental.returned_at > rental.due_at THEN 1
             WHEN rental.returned_at IS NULL AND rental.due_at < '2026-11-28' THEN 1
             ELSE 0
           END) AS late_count,
       ROUND(100.0 * SUM(CASE
             WHEN rental.returned_at > rental.due_at THEN 1
             WHEN rental.returned_at IS NULL AND rental.due_at < '2026-11-28' THEN 1
             ELSE 0
           END) / COUNT(*), 1) AS late_rate_percent
FROM rental
INNER JOIN member ON rental.member_id = member.id
GROUP BY member.id, member.name
ORDER BY late_count DESC, late_rate_percent DESC, member.name;
