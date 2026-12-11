-- Запрос 1. Записи, поступления, возвраты и чистая выручка по курсам и месяцам.
-- Записи и оплаты агрегируются отдельно, чтобы соединение не задвоило суммы.
WITH enrollments AS (
    SELECT course_id,
           date_trunc('month', enrolled_on)::date AS month,
           count(*) AS enrollment_cnt
    FROM enrollment
    GROUP BY 1, 2
),
payments AS (
    SELECT e.course_id,
           date_trunc('month', p.paid_on)::date AS month,
           sum(p.amount_kzt) AS received_kzt,
           coalesce(sum(p.amount_kzt) FILTER (WHERE p.status = 'Возвращена'), 0) AS refunded_kzt
    FROM payment p
    JOIN enrollment e USING (enrollment_id)
    GROUP BY 1, 2
)
SELECT c.title,
       to_char(month, 'YYYY-MM')                                    AS month,
       coalesce(en.enrollment_cnt, 0)                               AS enrollments,
       coalesce(p.received_kzt, 0)                                  AS received_kzt,
       coalesce(p.refunded_kzt, 0)                                  AS refunded_kzt,
       coalesce(p.received_kzt, 0) - coalesce(p.refunded_kzt, 0)    AS net_revenue_kzt
FROM enrollments en
FULL JOIN payments p USING (course_id, month)
JOIN course c USING (course_id)
ORDER BY month, c.title;

-- Запрос 2. Контроль расхождений между оплатами и записями.
WITH paid AS (
    SELECT enrollment_id, sum(amount_kzt) AS paid_kzt
    FROM payment
    WHERE status = 'Успешна'
    GROUP BY enrollment_id
)
SELECT e.enrollment_id,
       c.title,
       e.status                  AS enrollment_status,
       coalesce(p.paid_kzt, 0)   AS paid_kzt,
       CASE
           WHEN e.status = 'Активна' THEN 'Доступ открыт, оплаты нет'
           WHEN e.status = 'Создана' THEN 'Оплачено, доступ не открыт'
           ELSE 'Запись отменена, деньги не возвращены'
       END                       AS issue
FROM enrollment e
JOIN course c USING (course_id)
LEFT JOIN paid p USING (enrollment_id)
WHERE (e.status = 'Активна' AND p.paid_kzt IS NULL)
   OR (e.status IN ('Создана', 'Отменена') AND p.paid_kzt IS NOT NULL)
ORDER BY e.enrollment_id;

-- Запрос 3. Доля сдавших экзамен: у каждого студента берётся лучшая попытка.
WITH best AS (
    SELECT exam_id, student_id, max(score) AS best_score, count(*) AS attempts
    FROM exam_result
    GROUP BY exam_id, student_id
)
SELECT c.title,
       x.exam_id,
       count(*)                                                AS students,
       count(*) FILTER (WHERE b.best_score >= x.passing_score) AS passed,
       round(100.0 * count(*) FILTER (WHERE b.best_score >= x.passing_score) / count(*), 1) AS pass_rate_pct,
       round(avg(b.attempts), 1)                               AS avg_attempts
FROM best b
JOIN exam x USING (exam_id)
JOIN course c USING (course_id)
GROUP BY c.title, x.exam_id
ORDER BY c.title, x.exam_id;
