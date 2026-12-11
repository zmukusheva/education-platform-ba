-- Часть модели данных, нужная для отчёта руководителя. PostgreSQL.
CREATE TABLE course (
    course_id   integer PRIMARY KEY,
    title       text          NOT NULL,
    price_kzt   numeric(12,2) NOT NULL CHECK (price_kzt >= 0),
    status      text          NOT NULL
);

CREATE TABLE student (
    student_id  integer PRIMARY KEY,
    last_name   text NOT NULL,
    first_name  text NOT NULL
);

CREATE TABLE enrollment (
    enrollment_id integer PRIMARY KEY,
    student_id    integer NOT NULL REFERENCES student,
    course_id     integer NOT NULL REFERENCES course,
    enrolled_on   date    NOT NULL,
    status        text    NOT NULL CHECK (status IN ('Создана', 'Активна', 'Отменена'))
);

CREATE TABLE payment (
    payment_id    integer PRIMARY KEY,
    enrollment_id integer       NOT NULL REFERENCES enrollment,
    paid_on       date          NOT NULL,
    amount_kzt    numeric(12,2) NOT NULL CHECK (amount_kzt > 0),
    status        text          NOT NULL CHECK (status IN ('Успешна', 'Возвращена'))
);

CREATE TABLE exam (
    exam_id       integer PRIMARY KEY,
    course_id     integer NOT NULL REFERENCES course,
    passing_score integer NOT NULL
);

CREATE TABLE exam_result (
    result_id   integer PRIMARY KEY,
    exam_id     integer NOT NULL REFERENCES exam,
    student_id  integer NOT NULL REFERENCES student,
    attempt_no  integer NOT NULL,
    score       integer NOT NULL,
    UNIQUE (student_id, exam_id, attempt_no)
);
