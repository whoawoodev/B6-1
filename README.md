# 도서 대여 DB

도서 대여점의 회원·책·대여 기록을 관리하는 SQLite 실습입니다.

도서 대여 DB ERD 다이어그램입니다.

![도서 대여 DB ERD](erd.png)

## 테이블 설계

### 테이블을 나눈 이유 (정규화)

대여 기록 한 줄에 회원 이름·이메일·책 제목·저자·분류 이름을 같이 적으면, 김하나가 4번 빌렸을 때 김하나의 이메일이 4줄에 반복됩니다. 이메일이 바뀌면 4줄을 다 고쳐야 하고, 하나라도 빠뜨리면 같은 사람의 이메일이 줄마다 달라집니다.

그래서 정보를 주제별로 나눴습니다.

- `category`(분류) · `member`(회원) · `book`(책) · `rental`(대여 기록) 4개
- `rental`에는 회원 이름·책 제목 대신 `member_id`·`book_id` 번호만 적고, 필요할 때 JOIN으로 붙입니다.

### 관계와 실제 의미

| 관계 | FK | 실제 의미 | 샘플 데이터 예 |
|---|---|---|---|
| category 1 : N book | `book.category_id → category.id` | 분류 하나에 책이 여러 권 | 소설 분류에 데미안·어린왕자 등 6권 |
| member 1 : N rental | `rental.member_id → member.id` | 회원 한 명이 여러 번 대여 | 김하나가 4번 대여 |
| book 1 : N rental | `rental.book_id → book.id` | 책 한 권이 여러 번 대여됨 | 사피엔스가 2번 대여됨 |

`rental`이 `member`와 `book`을 둘 다 가리키므로, 회원과 책은 `rental`을 사이에 두고 N : M 관계가 됩니다. (회원 한 명이 여러 책을, 책 한 권이 여러 회원에게 대여됨)

### PK와 FK

- PK(기본키)는 행 하나를 구분하는 식별자입니다. FK(외래키)는 다른 테이블의 PK를 가리키는 참조입니다.
- 모든 테이블의 PK를 의미 없는 번호 `id`로 둔 이유
  - 이름·책 제목은 겹칠 수 있어서 식별자로 못 씁니다.
  - 이메일은 겹치지 않지만 바뀔 수 있습니다. PK가 바뀌면 그걸 가리키는 `rental` 줄도 다 바꿔야 합니다.
  - SQLite에서 `INTEGER PRIMARY KEY`는 내부 행 번호(rowid)와 같은 칸이라 따로 공간을 쓰지 않습니다.
- FK 칸에는 모두 `NOT NULL`을 걸어서, 분류 없는 책·회원이나 책 없는 대여 기록이 생기지 않게 했습니다.

### 컬럼 타입을 고른 이유

| 타입 | 쓴 칸 | 이유 |
|---|---|---|
| `INTEGER` | 모든 `id`, FK, `fee` | 번호와 금액(원 단위, 소수 없음)은 정수입니다. 정수로 둬야 `SUM`·`AVG` 계산과 크기 비교가 숫자로 됩니다. |
| `TEXT` | 이름·이메일·제목·저자·`status` | SQLite는 `VARCHAR(n)`의 길이를 검사하지 않아서(`VARCHAR(3)`에 7글자가 들어감), 길이 제한이 있는 것처럼 보이지 않게 `TEXT`로 썼습니다. `status`는 `CHECK`로 값을 제한했습니다. |
| `DATE` | `joined_at`·`rented_at`·`due_at`·`returned_at` | 날짜라는 의미를 드러내려고 썼습니다. SQLite에는 날짜 전용 저장 형식이 없어서 `'2026-11-28'` 같은 글자로 저장됩니다. `YYYY-MM-DD` 형식이라 글자 비교만으로 날짜 순서가 맞고, `date()` 함수도 쓸 수 있습니다. |

### 샘플 데이터 기준

기준일은 2026-11-28입니다. 쿼리 결과가 비지 않고 경계 사례가 드러나도록 아래 데이터를 일부러 넣었습니다.

- 책이 없는 분류: 시·만화·아동 → LEFT JOIN·집계에서 빠지는지 확인
- 대여 기록이 없는 회원: 9번·10번 → Q07에서 찾고, Q14에서 FK에 막히지 않고 삭제되는지 확인
- 한 번도 대여되지 않은 책: 13번 → Q08에서 0회, Q12에서 서브쿼리로 확인
- 늦게 반납한 대여: 4번·7번 / 예정일이 지났는데 반납 안 한 대여: 9번·10번 → Q13 연체 처리, Q24 연체율
- 반납 예정일은 모두 대여일 + 14일

## DB와 엑셀 비교

| | 엑셀 | DB (이 프로젝트) |
|---|---|---|
| 관계 표현 | 시트 한 장에 회원·책 정보를 줄마다 반복해서 적음 | 테이블을 나누고 FK 번호로 연결, 필요할 때 JOIN |
| 수정 | 김하나 이메일이 바뀌면 김하나가 나오는 줄을 다 고쳐야 함 | `member` 한 줄만 고치면 됨 |
| 무결성 | 없는 회원 번호, 빈 이름, 중복 이메일을 사람이 조심해야 함 | FK·`NOT NULL`·`UNIQUE`·`CHECK`로 DB가 입력을 거부 (Q19·Q20) |
| 장점 | 바로 열어 보고 손으로 고치기 쉬움 | 데이터가 많아도 일관성이 유지되고, 조건 검색·집계를 쿼리로 반복 실행 |

## 쿼리 목록

| 번호 | 유형 | 확인하는 것 | 사용 문법 |
|---|---|---|---|
| [Q01](results/Q01.txt) | 기본 조회 | 아직 반납하지 않은(대여중) 기록을 최근 대여일 순으로 보기 | WHERE, ORDER BY |
| [Q02](results/Q02.txt) | 기본 조회 | 가장 최근 대여 5건 보기 | ORDER BY, LIMIT |
| [Q03](results/Q03.txt) | 기본 조회 | 11월 대여 중 대여료 1000원 이상인 기록을 대여료 높은 순으로 보기 | WHERE(AND, BETWEEN), ORDER BY 2개 기준 |
| [Q04](results/Q04.txt) | 기본 조회 | 제목에 '의'가 들어간 책 검색 | WHERE LIKE |
| [Q05](results/Q05.txt) | 조인 | 대여 기록에 회원 이름과 책 제목을 붙여 보기 | INNER JOIN 2번 (rental-member, rental-book) |
| [Q06](results/Q06.txt) | 조인 | 책마다 분류 이름을 붙여 보기 | INNER JOIN (book-category) |
| [Q07](results/Q07.txt) | 조인 | 한 번도 대여하지 않은 회원 찾기 | LEFT JOIN + IS NULL |
| [Q08](results/Q08.txt) | 조인 | 책별 대여 횟수 (한 번도 안 빌려간 책도 0으로 표시) | LEFT JOIN + GROUP BY |
| [Q09](results/Q09.txt) | 집계 | 회원별 대여 횟수와 대여료 합계 | COUNT, SUM, GROUP BY |
| [Q10](results/Q10.txt) | 집계 | 분류별 대여 횟수와 평균 대여료 | COUNT, AVG, GROUP BY |
| [Q11](results/Q11.txt) | 집계 | 2번 이상 빌린 회원만 보기 | COUNT, GROUP BY + HAVING |
| [Q12](results/Q12.txt) | 서브쿼리 | 한 번도 대여되지 않은 책 찾기 | WHERE NOT IN (서브쿼리) |
| [Q13](results/Q13.txt) | 수정·삭제 | 반납 예정일이 지났는데 반납 안 한 대여를 '연체'로 바꾸기 | UPDATE |
| [Q14](results/Q14.txt) | 수정·삭제 | 대여 기록이 없는 10번 회원 탈퇴 처리 | DELETE |
| [Q15](results/Q15.txt) | 인덱스 | rental.member_id에 인덱스 만들기 | CREATE INDEX |
| [Q16](results/Q16.txt) | JOIN과 서브쿼리 비교 | 한 번이라도 대여한 회원 찾기 | INNER JOIN + DISTINCT |
| [Q17](results/Q17.txt) | JOIN과 서브쿼리 비교 | 같은 요구를 서브쿼리로 | WHERE IN |
| [Q18](results/Q18.txt) | JOIN과 서브쿼리 비교 | 같은 요구를 서브쿼리로 | WHERE EXISTS |
| [Q19](results/Q19.txt) | FK 에러 확인 | 없는 회원(99번)의 대여 기록 넣기 | FK 에러 |
| [Q20](results/Q20.txt) | FK 에러 확인 | 대여 기록이 있는 회원(1번) 삭제 | FK 에러 |
| [Q21](results/Q21.txt) | FK 에러 확인 | 99번 회원을 먼저 넣고 대여 기록 넣기 | 성공 후 되돌리기 |
| [Q22](results/Q22.txt) | 지표 | 월별 대여 건수와 대여료 합계 | SUBSTR, GROUP BY |
| [Q23](results/Q23.txt) | 지표 | 가장 많이 빌려간 책 TOP 5 | GROUP BY, ORDER BY, LIMIT |
| [Q24](results/Q24.txt) | 지표 | 회원별 연체 횟수와 연체율 | CASE, SUM, GROUP BY |

Q22~Q24 지표 3개는 [미니 리포트](report.md)에 무엇을 보는 지표인지, 결과와 해석까지 같이 정리했습니다.

## JOIN과 GROUP BY

### INNER JOIN과 LEFT JOIN

- INNER JOIN: 양쪽에 짝이 있는 행만 남깁니다. Q05는 대여 기록에 회원·책을 붙여서, 대여한 적 없는 장유나·임건우는 결과에 나오지 않습니다.
- LEFT JOIN: 왼쪽(`FROM`) 테이블 행은 짝이 없어도 전부 남기고, 짝이 없는 칸은 NULL로 채웁니다.
  - Q07은 `member LEFT JOIN rental` 후 `rental.id IS NULL`인 행만 골라서 장유나·임건우를 찾습니다.
  - Q08은 `book LEFT JOIN rental`이라 한 번도 대여되지 않은 82년생 김지영도 0회로 나옵니다. INNER JOIN이었다면 이 책은 빠집니다.

### GROUP BY

`GROUP BY`는 지정한 칸 값이 같은 행끼리 한 묶음으로 모으고, 묶음마다 한 줄씩 결과를 냅니다. `COUNT`·`SUM`·`AVG`는 묶음 안에서 계산됩니다.

- Q09: `GROUP BY member.id` → 회원별 묶음. 김하나 묶음은 4행이라 `COUNT(*)` = 4, 대여료 합 4500
- Q11: `HAVING`은 묶은 뒤의 결과(대여 횟수)로 거릅니다. `WHERE`는 묶기 전 행을 거르기 때문에 대여 횟수 조건에는 쓸 수 없습니다.

## 인덱스

- `rental.member_id`에 인덱스를 만들었습니다(Q15). 회원별 대여 조회와 `member` JOIN에 계속 쓰이는 칸입니다.
- 실행 계획이 `SCAN rental`(전체 훑기)에서 `SEARCH rental USING INDEX idx_rental_member_id`(인덱스로 바로 찾기)로 바뀌는 것을 확인했습니다.
- 복합 인덱스 검토
  - 여러 조건이 같이 쓰이는 쿼리는 Q01(`WHERE status = '대여중'` + `ORDER BY rented_at`)입니다.
  - `(status, rented_at)` 복합 인덱스를 시험해 보면 실행 계획이 `SCAN rental` + `USE TEMP B-TREE FOR ORDER BY`(전체 훑기 + 따로 정렬)에서 `SEARCH rental USING INDEX (status=?)`로 바뀌어, 정렬 단계도 없어집니다.
  - 다만 데이터가 18행뿐이고 Q01 한 곳에서만 쓰이며, 인덱스가 늘면 INSERT·UPDATE 때마다 인덱스도 같이 고쳐야 해서 이 프로젝트에는 만들지 않았습니다. 대여 기록이 많아져 Q01을 자주 쓰게 되면 추가할 후보입니다.

## FK 동작 확인

SQLite는 FK 검사가 기본으로 꺼져 있어서 파일마다 `PRAGMA foreign_keys = ON;`을 넣었습니다.

| 시도 | 결과 |
|---|---|
| Q19: 없는 회원(99번)의 대여 기록 넣기 | `FOREIGN KEY constraint failed` → 막힘 |
| Q20: 대여 기록이 있는 회원(1번) 삭제 | `FOREIGN KEY constraint failed` → 막힘 (`rental`이 1번을 가리키고 있음) |
| Q21: 99번 회원을 먼저 넣고 대여 기록 넣기 | 성공 → 확인 후 자식(`rental`) → 부모(`member`) 순서로 되돌림 |

## Q24 단계별 풀이

Q24는 회원별 연체 횟수와 연체율을 구합니다. 연체 = 예정일보다 늦게 반납했거나, 예정일이 지났는데 아직 반납하지 않은 대여입니다.

1. `rental INNER JOIN member`: 대여 기록마다 회원 이름을 붙입니다.
2. `CASE`: 행마다 연체면 1, 아니면 0을 매깁니다.

   | 대여 | 회원 | 예정일 | 반납일 | 연체 |
   |---|---|---|---|---|
   | 4 | 김하나 | 2026-10-16 | 2026-10-18 | 1 (늦게 반납) |
   | 1·8·16 | 김하나 | | | 0 |
   | 7 | 최민준 | 2026-11-05 | 2026-11-08 | 1 (늦게 반납) |
   | 9 | 최민준 | 2026-11-15 | (없음) | 1 (기준일 지남) |
   | 10 | 이두리 | 2026-11-19 | (없음) | 1 (기준일 지남) |
   | 2·5 | 이두리 | | | 0 |

3. `GROUP BY member.id`: 회원별로 묶어서 `COUNT(*)`(대여 횟수)와 `SUM(CASE …)`(연체 횟수)를 구합니다.
4. 연체율 = `100.0 * 연체 횟수 / 대여 횟수`를 `ROUND(…, 1)`로 반올림합니다.
5. 결과: 최민준 2회 중 2회(100.0%), 이두리 3회 중 1회(33.3%), 김하나 4회 중 1회(25.0%), 나머지 0%

검증: 연체로 잡힌 대여 4건(4·7·9·10번)은 샘플 데이터에 일부러 넣은 늦은 반납 2건, 미반납 연체 2건과 같습니다.

## 실행 결과 이미지

쿼리마다 실행 결과를 텍스트(`results/Q01.txt` …)와 이미지(`results/Q01.png` …)로 남겼습니다.

![Q15 실행 결과](results/Q15.png)

## 이슈와 해결

| 문제 | 원인 | 해결 |
|---|---|---|
| FK를 걸어도 없는 번호가 들어갈 수 있음 | SQLite는 FK 검사가 기본으로 꺼져 있음 (`PRAGMA foreign_keys` = 0) | 모든 SQL 파일 맨 위에 `PRAGMA foreign_keys = ON;` |
| `VARCHAR(3)` 칸에 7글자를 넣어도 에러가 안 남 | SQLite는 `VARCHAR`의 길이를 검사하지 않음 | 글자 칸을 `TEXT`로 통일 |
| 연체율을 정수끼리 나누면 0이 됨 | 정수끼리 나누면 소수점을 버림 (`1/3` = 0) | `100.0`을 먼저 곱해 소수 계산 (`100.0*1/3` = 33.3…) |
| JOIN과 서브쿼리 비교 쿼리의 결과가 Q07과 다름 | Q14에서 10번 회원을 삭제한 뒤에 실행돼서 결과가 2명 → 1명으로 바뀜 | 비교 쿼리(Q16~Q18)를 삭제에 영향받지 않는 "한 번이라도 대여한 회원"으로 변경 |
| `queries.sql`을 같은 DB에 두 번 실행하면 Q15에서 에러 | 인덱스가 이미 있음 | `CREATE INDEX IF NOT EXISTS`로 변경 |
