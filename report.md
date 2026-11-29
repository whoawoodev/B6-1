# 도서 대여 DB 미니 리포트

이 DB로 뽑을 수 있는 핵심 지표 3개를 정하고, 각각을 구하는 SQL을 최종본으로 정리했습니다. 기준일은 2026-11-28이고, 대여 기록은 2026-09-03 ~ 2026-11-25 사이 18건입니다. 같은 쿼리가 `queries.sql`의 Q22~Q24에 있고, 실행 결과는 `results/Q22~Q24`에 있습니다.

## 지표 1. 월별 대여 건수와 대여료 매출

**보는 것**: 달마다 대여가 몇 건 있었고 대여료가 얼마 들어왔는지. 대여점이 얼마나 쓰이는지, 늘고 있는지 줄고 있는지를 봅니다.

```sql
SELECT SUBSTR(rented_at, 1, 7) AS month,
       COUNT(*)                AS rental_count,
       SUM(fee)                AS total_fee
FROM rental
GROUP BY SUBSTR(rented_at, 1, 7)
ORDER BY month;
```

| month | rental_count | total_fee |
|---|---|---|
| 2026-09 | 3 | 3000 |
| 2026-10 | 4 | 4000 |
| 2026-11 | 11 | 12000 |

**읽은 것**: 11월이 11건 · 12,000원으로 9월(3건)과 10월(4건)을 합친 것보다 많습니다. 11월 기록은 기준일 전인 11월 25일까지만 들어 있습니다.

## 지표 2. 가장 많이 빌려간 책 TOP 5

**보는 것**: 대여 횟수가 많은 책. 같은 책을 더 들여놓거나 눈에 띄는 곳에 둘 책을 고를 때 씁니다. 횟수가 같으면 제목순으로 세웁니다.

```sql
SELECT book.title,
       category.name AS category,
       COUNT(*)      AS rental_count
FROM rental
INNER JOIN book     ON rental.book_id   = book.id
INNER JOIN category ON book.category_id = category.id
GROUP BY book.id, book.title, category.name
ORDER BY rental_count DESC, book.title
LIMIT 5;
```

| title | category | rental_count |
|---|---|---|
| 데미안 | 소설 | 2 |
| 사피엔스 | 역사 | 2 |
| 아몬드 | 소설 | 2 |
| 정의란 무엇인가 | 인문 | 2 |
| 채식주의자 | 소설 | 2 |

**읽은 것**: 상위 5권이 모두 2회로 같습니다. 2회 대여된 책은 실제로 6권인데, 제목순으로 5권까지만 잘라서 해리포터와 마법사의 돌이 빠졌습니다. 5권 중 3권이 소설이라, 소설 분류의 대여가 가장 많습니다. 데이터가 18건뿐이라 횟수 차이가 크게 벌어지지 않았습니다.

## 지표 3. 회원별 연체 횟수와 연체율

**보는 것**: 회원마다 대여 중 몇 번이 연체였는지와 그 비율. 연체 = 반납 예정일보다 늦게 반납했거나, 예정일이 지났는데 아직 반납하지 않은 대여입니다. 연체 안내를 보내거나 대여를 제한할 회원을 고를 때 씁니다.

```sql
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
```

| name | rental_count | late_count | late_rate_percent |
|---|---|---|---|
| 최민준 | 2 | 2 | 100.0 |
| 이두리 | 3 | 1 | 33.3 |
| 김하나 | 4 | 1 | 25.0 |
| 강도윤 | 2 | 0 | 0.0 |
| 박세나 | 3 | 0 | 0.0 |
| 윤지호 | 1 | 0 | 0.0 |
| 정서연 | 2 | 0 | 0.0 |
| 조하은 | 1 | 0 | 0.0 |

**읽은 것**: 최민준은 2번 빌려서 2번 다 연체(100%)이고, 그중 1건(11월 1일 대여)은 아직 반납하지 않았습니다. 이두리도 11월 5일 대여분을 아직 반납하지 않았습니다. 나머지 5명은 연체가 없습니다. 연체율은 정수끼리 나누면 소수점이 버려지므로 `100.0`을 먼저 곱해서 계산했습니다.
