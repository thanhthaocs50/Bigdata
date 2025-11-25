-- Phần I chuẩn bị dữ liệu cho ETL
-- Tạo bảng student performance
CREATE TABLE student_performance (
    student_id BIGINT,
    age INT,
    gender VARCHAR(50),
    major VARCHAR(100),
    study_hours_per_day NUMERIC,
    social_media_hours NUMERIC,
    netflix_hours NUMERIC,
    part_time_job VARCHAR(10),
    attendance_percentage NUMERIC,
    sleep_hours NUMERIC,
    diet_quality VARCHAR(50),
    exercise_frequency INT,
    parental_education_level VARCHAR(100),
    internet_quality VARCHAR(50),
    mental_health_rating NUMERIC,
    extracurricular_participation VARCHAR(10),
    previous_gpa NUMERIC,
    semester INT,
    stress_level NUMERIC,
    dropout_risk VARCHAR(10),
    social_activity INT,
    screen_time NUMERIC,
    study_environment VARCHAR(100),
    access_to_tutoring VARCHAR(10),
    family_income_range VARCHAR(50),
    parental_support_level INT,
    motivation_level INT,
    exam_anxiety_score INT,
    learning_style VARCHAR(50),
    time_management_score NUMERIC,
    exam_score INT
)
-- Thêm constraint cho cột
ALTER TABLE student_performance
    ADD CONSTRAINT pk_student PRIMARY KEY (student_id),

    ADD CONSTRAINT chk_age CHECK (age BETWEEN 16 AND 28),
    ADD CONSTRAINT chk_gender CHECK (gender IN ('Male', 'Female', 'Other')),
    ADD CONSTRAINT chk_major CHECK (major IN ('Arts', 'Biology', 'Business', 'Engineering', 'Psychology', 'Computer Science')),
    ADD CONSTRAINT chk_study_hours CHECK (study_hours_per_day BETWEEN 0 AND 12),
    ADD CONSTRAINT chk_social_media_hours CHECK (social_media_hours BETWEEN 0 AND 12),
    ADD CONSTRAINT chk_netflix_hours CHECK (netflix_hours BETWEEN 0 AND 12),
    ADD CONSTRAINT chk_part_time_job CHECK (part_time_job IN ('Yes','No')),
    ADD CONSTRAINT chk_attendance CHECK (attendance_percentage BETWEEN 0 AND 100),
    ADD CONSTRAINT chk_sleep CHECK (sleep_hours BETWEEN 0 AND 12),
    ADD CONSTRAINT chk_diet CHECK (diet_quality IN ('Poor','Fair','Good')),
    ADD CONSTRAINT chk_exercise CHECK (exercise_frequency BETWEEN 0 AND 12),
    ADD CONSTRAINT chk_parent_edu CHECK (parental_education_level IN ('High School','Bachelor','Master','PhD','Some College')),
    ADD CONSTRAINT chk_internet CHECK (internet_quality IN ('High','Medium','Low')),
    ADD CONSTRAINT chk_mental CHECK (mental_health_rating BETWEEN 1 AND 10),
    ADD CONSTRAINT chk_extra CHECK (extracurricular_participation IN ('Yes','No')),
    ADD CONSTRAINT chk_gpa CHECK (previous_gpa BETWEEN 0 AND 4),
    ADD CONSTRAINT chk_semester CHECK (semester BETWEEN 1 AND 10),
    ADD CONSTRAINT chk_stress CHECK (stress_level BETWEEN 1 AND 10),
    ADD CONSTRAINT chk_dropout CHECK (dropout_risk IN ('Yes','No')),
    ADD CONSTRAINT chk_social_activity CHECK (social_activity BETWEEN 0 AND 10),
    ADD CONSTRAINT chk_env CHECK (study_environment IN ('Co-Learning Group','Dorm','Cafe','Quiet Room','Library')),
    ADD CONSTRAINT chk_tutoring CHECK (access_to_tutoring IN ('Yes','No')),
    ADD CONSTRAINT chk_income CHECK (family_income_range IN ('High','Medium','Low')),
    ADD CONSTRAINT chk_parent_support CHECK (parental_support_level BETWEEN 1 AND 10),
    ADD CONSTRAINT chk_motivation CHECK (motivation_level BETWEEN 1 AND 10),
    ADD CONSTRAINT chk_anxiety CHECK (exam_anxiety_score BETWEEN 1 AND 10),
    ADD CONSTRAINT chk_learning CHECK (learning_style IN ('Auditory','Kinesthetic','Reading','Visual')),
    ADD CONSTRAINT chk_time_mgmt CHECK (time_management_score BETWEEN 1 AND 10),
    ADD CONSTRAINT chk_exam CHECK (exam_score BETWEEN 0 AND 100)
-- Import dữ liệu từ csv

-- Kiểm tra dữ liệu sau khi import
SELECT 
    (SELECT COUNT(*) FROM student_performance) AS total_rows,
    (SELECT COUNT(*) 
     FROM information_schema.columns 
     WHERE table_name = 'student_performance' AND table_schema = 'public') AS total_columns;

SELECT * FROM student_performance LIMIT 10

-- Thêm cột metadata (giúp tracking nguồn và thời gian)
ALTER TABLE student_performance 
ADD COLUMN IF NOT EXISTS data_source VARCHAR(50) DEFAULT 'CSV_IMPORT',
ADD COLUMN IF NOT EXISTS created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;

-- Cập nhật created_at cho dữ liệu cũ nếu cần (chạy sau import)
UPDATE student_performance SET created_at = CURRENT_TIMESTAMP WHERE created_at IS NULL;

SELECT COUNT(*) FROM student_performance 
WHERE created_at >= CURRENT_DATE - INTERVAL '12 days';
-- Tạo Index tối ưu hóa
-- Index cho filter theo tuổi (ETL theo nhóm tuổi)
CREATE INDEX IF NOT EXISTS idx_age ON student_performance (age);
-- Index cho lọc high-risk (ETL xử lý riêng dropout)
CREATE INDEX IF NOT EXISTS idx_dropout_risk ON student_performance (dropout_risk);
-- Index composite mới: Nhanh hơn cho query tuổi + risk (ví dụ: ETL phân tích nhóm)
CREATE INDEX IF NOT EXISTS idx_age_dropout ON student_performance (age, dropout_risk);

-- Kiểm tra Index
SELECT indexname, indexdef 
FROM pg_indexes 
WHERE tablename = 'student_performance';

-- Test hiệu suất của index
EXPLAIN ANALYZE SELECT * FROM student_performance WHERE age BETWEEN 18 AND 22 AND dropout_risk = 'Yes';
-- function và trigger tự động cập nhật updated_at 
CREATE OR REPLACE FUNCTION student_performance_update_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_student_performance_updated
BEFORE UPDATE ON student_performance
FOR EACH ROW
EXECUTE FUNCTION student_performance_update_timestamp()

-- Test trigger
-- Xem giá trị cũ (giả sử student_id=100008 tồn tại)
SELECT student_id, updated_at FROM student_performance WHERE student_id = 100008

-- Update 1 dòng
UPDATE student_performance
SET exam_score = exam_score - 1
WHERE student_id = 100008;

-- Xem lại updated_at (phải thay đổi)
SELECT student_id, updated_at FROM student_performance WHERE student_id = 100008;
-- Test check constaints
-- Thử insert vi phạm age -> Phải lỗi
BEGIN;
INSERT INTO student_performance (student_id, age, gender, major, study_hours_per_day, social_media_hours, netflix_hours, part_time_job, attendance_percentage, sleep_hours, diet_quality, exercise_frequency, parental_education_level, internet_quality, mental_health_rating, extracurricular_participation, previous_gpa, semester, stress_level, dropout_risk, social_activity, screen_time, study_environment, access_to_tutoring, family_income_range, parental_support_level, motivation_level, exam_anxiety_score, learning_style, time_management_score, exam_score)
VALUES (999999, 15, 'Male', 'Engineering', 5.0, 2.0, 1.0, 'No', 90.0, 7.0, 'Good', 3, 'Bachelor', 'High', 8.0, 'Yes', 3.5, 2, 5.0, 'No', 5, 8.0, 'Library', 'Yes', 'Medium', 7, 8, 4, 'Visual', 7.5, 85);
-- Kết quả: ERROR: new row for relation "student_performance" violates check constraint "student_performance_age_check"
ROLLBACK;  -- Hủy insert để không ảnh hưởng data

-- Test insert hợp lệ (nên thành công)
BEGIN;
INSERT INTO student_performance (student_id, age, gender, major, study_hours_per_day, social_media_hours, netflix_hours, part_time_job, attendance_percentage, sleep_hours, diet_quality, exercise_frequency, parental_education_level, internet_quality, mental_health_rating, extracurricular_participation, previous_gpa, semester, stress_level, dropout_risk, social_activity, screen_time, study_environment, access_to_tutoring, family_income_range, parental_support_level, motivation_level, exam_anxiety_score, learning_style, time_management_score, exam_score)
VALUES (999998, 20, 'Female', 'Biology', 6.0, 1.5, 0.5, 'Yes', 95.0, 8.0, 'Fair', 4, 'Master', 'Medium', 7.0, 'No', 3.8, 3, 6.0, 'Yes', 6, 10.0, 'Quiet Room', 'No', 'High', 9, 7, 5, 'Auditory', 8.0, 92);
COMMIT;  -- Commit để giữ data test
-- Xem data test
SELECT * FROM student_performance WHERE student_id = 100008;

SELECT indexname, indexdef 
FROM pg_indexes 
WHERE tablename = 'student_performance'
ORDER BY indexname;
-- Test hiệu suát với query mẫu
-- Query 1: Filter theo major + semester (dùng composite index)
EXPLAIN ANALYZE 
SELECT COUNT(*), AVG(exam_score) 
FROM student_performance 
WHERE major = 'Computer Science' AND semester = 5;

-- Query 2: Filter gender + age (dùng idx_gender + idx_age)
EXPLAIN ANALYZE 
SELECT * FROM student_performance 
WHERE gender = 'Female' AND age BETWEEN 18 AND 22 
LIMIT 100;

-- Query 3: Group by major (dùng idx_major)
EXPLAIN ANALYZE 
SELECT major, AVG(attendance_percentage), COUNT(*) 
FROM student_performance 
GROUP BY major;
------------------------------------
-- PHẦN 2: Apache Airflow (ETL)
------------------------------------
-- BƯỚC 0: Setup audit log
-- Tạo audit table nếu chưa (log ETL runs) lưu trữ lại log của từng lần chạy ETL
CREATE TABLE IF NOT EXISTS etl_audit_log (
    etl_run_id SERIAL PRIMARY KEY,
    stage VARCHAR(50),
    row_count INT,
    status VARCHAR(20),  -- 'SUCCESS', 'WARNING', 'ERROR'
    message TEXT,
    run_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
)

-- Log start
INSERT INTO etl_audit_log (stage, row_count, status, message) 
VALUES ('ETL_START', 0, 'INFO', 'Bắt đầu ETL pipeline - ' || CURRENT_TIMESTAMP);

-- Lấy last_etl_time động (max run_timestamp từ audit, fallback '2025-01-01 00:00:00')
DO $$
DECLARE
    last_time TIMESTAMP;
BEGIN
    SELECT COALESCE(MAX(run_timestamp), '2025-01-01 00:00:00'::TIMESTAMP) 
    INTO last_time 
    FROM etl_audit_log 
    WHERE stage = 'ETL_START' 
      AND etl_run_id < (SELECT MAX(etl_run_id) FROM etl_audit_log WHERE stage = 'ETL_START');
    
    -- Set global variable cho script
    PERFORM set_config('my.last_etl_time', last_time::TEXT, FALSE);
END $$;
-- Xem 10 lần chạy ETL gần nhất
SELECT etl_run_id, stage, status, row_count, message, run_timestamp
FROM etl_audit_log
ORDER BY run_timestamp DESC
LIMIT 10;
-- Tính execution time của lần ETL gần nhất
SELECT 
    MIN(run_timestamp) AS start_time,
    MAX(run_timestamp) AS end_time,
    MAX(run_timestamp) - MIN(run_timestamp) AS duration
FROM etl_audit_log
WHERE etl_run_id = (SELECT MAX(etl_run_id) FROM etl_audit_log);
-- Bước 1: Extract - Tạo staging table từ raw (incremental)
CREATE TABLE staging_student_performance AS
SELECT *
FROM student_performance
WHERE is_active = TRUE 
AND updated_at >= current_setting('my.last_etl_time')::TIMESTAMP
ORDER BY student_id;


-- Log extract count
INSERT INTO etl_audit_log (stage, row_count, status, message) 
SELECT 'EXTRACT', COUNT(*), 'SUCCESS', 'Extracted ' || COUNT(*) || ' rows to staging'
FROM staging_student_performance;


-- Bước 2: Transform clean - Làm sạch dữ liệu (stored procedure)
CREATE OR REPLACE FUNCTION etl_clean_staging()
RETURNS VOID AS $$
DECLARE
    cleaned_count INT;
    extract_total INT;
BEGIN
    -- Lấy extract total cho threshold
    SELECT COUNT(*) INTO extract_total FROM staging_student_performance;
    
    -- Handle nulls với defaults hợp lý
    UPDATE staging_student_performance 
    SET 
        study_hours_per_day = COALESCE(study_hours_per_day, 4.5),
        social_media_hours = COALESCE(social_media_hours, 2.2),
        netflix_hours = COALESCE(netflix_hours, 1.5),
        attendance_percentage = COALESCE(attendance_percentage, 75.0),
        sleep_hours = COALESCE(sleep_hours, 7.0),
        mental_health_rating = COALESCE(mental_health_rating, 5.5),
        stress_level = COALESCE(stress_level, 5.0),
        previous_gpa = COALESCE(previous_gpa, 3.2),
        time_management_score = COALESCE(time_management_score, 6.0),
        parental_support_level = COALESCE(parental_support_level, 6),
        motivation_level = COALESCE(motivation_level, 7),
        exam_anxiety_score = COALESCE(exam_anxiety_score, 6),
        social_activity = COALESCE(social_activity, 5);
    
    -- Clip outliers (enforce CHECK constraints)
    UPDATE staging_student_performance 
    SET 
        age = LEAST(GREATEST(age, 16), 28),
        study_hours_per_day = LEAST(GREATEST(study_hours_per_day, 0), 12),
        social_media_hours = LEAST(GREATEST(social_media_hours, 0), 12),
        netflix_hours = LEAST(GREATEST(netflix_hours, 0), 12),
        attendance_percentage = LEAST(GREATEST(attendance_percentage, 0), 100),
        sleep_hours = LEAST(GREATEST(sleep_hours, 0), 12),
        mental_health_rating = LEAST(GREATEST(mental_health_rating, 1), 10),
        stress_level = LEAST(GREATEST(stress_level, 1), 10),
        previous_gpa = LEAST(GREATEST(previous_gpa, 0), 4),
        semester = LEAST(GREATEST(semester, 1), 10),
        social_activity = LEAST(GREATEST(social_activity, 0), 10),
        screen_time = LEAST(GREATEST(screen_time, 1), 24),
        parental_support_level = LEAST(GREATEST(parental_support_level, 1), 10),
        motivation_level = LEAST(GREATEST(motivation_level, 1), 10),
        exam_anxiety_score = LEAST(GREATEST(exam_anxiety_score, 1), 10),
        time_management_score = LEAST(GREATEST(time_management_score, 1), 10),
        exam_score = LEAST(GREATEST(exam_score, 0), 100),
        exercise_frequency = LEAST(GREATEST(exercise_frequency, 0), 12);
    
    -- Consistency: Trim và chuẩn hóa categorical
    UPDATE staging_student_performance 
    SET 
        gender = UPPER(TRIM(gender)),
        major = INITCAP(TRIM(major)),
        diet_quality = INITCAP(TRIM(diet_quality)),
        parental_education_level = INITCAP(TRIM(parental_education_level)),
        internet_quality = INITCAP(TRIM(internet_quality)),
        study_environment = INITCAP(TRIM(study_environment)),
        learning_style = INITCAP(TRIM(learning_style)),
        part_time_job = UPPER(TRIM(part_time_job)),
        extracurricular_participation = UPPER(TRIM(extracurricular_participation)),
        access_to_tutoring = UPPER(TRIM(access_to_tutoring)),
        dropout_risk = UPPER(TRIM(dropout_risk)),
        family_income_range = INITCAP(TRIM(family_income_range));
    
    -- Remove duplicates (giữ record latest updated_at)
    DELETE FROM staging_student_performance s1
    USING staging_student_performance s2
    WHERE s1.student_id = s2.student_id 
      AND s1.updated_at < s2.updated_at;
    
    -- Cập nhật count
    SELECT COUNT(*) INTO cleaned_count FROM staging_student_performance;
    INSERT INTO etl_audit_log (stage, row_count, status, message) 
    VALUES ('TRANSFORM_CLEAN', cleaned_count, 'SUCCESS', 'Cleaned ' || cleaned_count || ' rows (dups removed)');
    
    -- Raise nếu quá ít data (threshold: <90% extract)
    IF extract_total > 0 AND cleaned_count < 0.9 * extract_total THEN
        RAISE EXCEPTION 'CLEAN FAILED: Too many rows lost (%))', cleaned_count;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Chạy clean
SELECT etl_clean_staging();

SELECT * 
FROM etl_audit_log

SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN study_hours_per_day IS NULL THEN 1 ELSE 0 END) AS null_study_hours,
       SUM(CASE WHEN gender IS NULL THEN 1 ELSE 0 END) AS null_gender
FROM staging_student_performance;

-- Bước 3: Validate - Kiểm tra chất lượng dữ liệu
CREATE OR REPLACE FUNCTION etl_validate_staging()
RETURNS TABLE (
    metric_name VARCHAR(50),
    value FLOAT,
    status VARCHAR(20)
) AS $$
DECLARE
    total_rows INT;
    null_age_pct FLOAT;
    null_exam_pct FLOAT;
    null_health_pct FLOAT;
    null_risk_pct FLOAT;
    dup_count INT;
    violation_count INT;
    avg_exam FLOAT;
BEGIN
    SELECT COUNT(*) INTO total_rows FROM staging_student_performance;
    
    -- Null percentages
    SELECT ROUND((COUNT(*)::NUMERIC / total_rows * 100), 2)::FLOAT 
    INTO null_age_pct
    FROM staging_student_performance WHERE age IS NULL;
    
    SELECT ROUND((COUNT(*)::NUMERIC / total_rows * 100), 2)::FLOAT 
    INTO null_exam_pct
    FROM staging_student_performance WHERE exam_score IS NULL;
    
    SELECT ROUND((COUNT(*)::NUMERIC / total_rows * 100), 2)::FLOAT 
    INTO null_health_pct
    FROM staging_student_performance WHERE health_index IS NULL;
    
    SELECT ROUND((COUNT(*)::NUMERIC / total_rows * 100), 2)::FLOAT 
    INTO null_risk_pct
    FROM staging_student_performance WHERE risk_score IS NULL;
    
    -- Duplicates
    SELECT COUNT(*) INTO dup_count FROM (
        SELECT student_id FROM staging_student_performance 
        GROUP BY student_id HAVING COUNT(*) > 1
    ) t;
    
    -- Violations
    SELECT COUNT(*) INTO violation_count FROM staging_student_performance 
    WHERE age < 16 OR age > 28 
       OR gender NOT IN ('MALE', 'FEMALE', 'OTHER')
       OR exam_score < 0 OR exam_score > 100
       OR risk_score < 0 OR risk_score > 10
       OR health_index < 1 OR health_index > 10;
    
    -- Stats sample
    SELECT ROUND(AVG(exam_score)::NUMERIC, 2)::FLOAT 
    INTO avg_exam 
    FROM staging_student_performance;
    
    -- Return metrics (CAST text -> VARCHAR)
    RETURN QUERY SELECT * FROM (VALUES 
        ('total_rows'::VARCHAR, total_rows::FLOAT, CASE WHEN total_rows > 0 THEN 'PASS' ELSE 'FAIL' END::VARCHAR),
        ('null_age_pct'::VARCHAR, null_age_pct, CASE WHEN null_age_pct <= 5 THEN 'PASS' ELSE 'WARNING' END::VARCHAR),
        ('null_exam_pct'::VARCHAR, null_exam_pct, CASE WHEN null_exam_pct <= 5 THEN 'PASS' ELSE 'FAIL' END::VARCHAR),
        ('null_health_pct'::VARCHAR, null_health_pct, CASE WHEN null_health_pct <= 5 THEN 'PASS' ELSE 'WARNING' END::VARCHAR),
        ('null_risk_pct'::VARCHAR, null_risk_pct, CASE WHEN null_risk_pct <= 5 THEN 'PASS' ELSE 'WARNING' END::VARCHAR),
        ('duplicates'::VARCHAR, dup_count::FLOAT, CASE WHEN dup_count = 0 THEN 'PASS' ELSE 'FAIL' END::VARCHAR),
        ('violations'::VARCHAR, violation_count::FLOAT, CASE WHEN violation_count = 0 THEN 'PASS' ELSE 'FAIL' END::VARCHAR),
        ('avg_exam_score'::VARCHAR, avg_exam, 'INFO'::VARCHAR)
    ) AS t(metric_name, value, status);
    
    -- Log
    INSERT INTO etl_audit_log (stage, row_count, status, message) 
    VALUES ('VALIDATE', total_rows, 'SUCCESS', 'Validation passed with ' || total_rows || ' rows');
    
    -- Raise nếu fail thresholds
    IF dup_count > 0 OR violation_count > 0 OR null_exam_pct > 5 OR null_health_pct > 5 THEN
        RAISE EXCEPTION 'VALIDATION FAILED: Dups=%, Violations=%, Null exam=%, Null health=%', 
            dup_count, violation_count, null_exam_pct, null_health_pct;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Chạy validate
SELECT * FROM etl_validate_staging();

SELECT * 
FROM etl_audit_log 
WHERE stage = 'VALIDATE'
ORDER BY run_timestamp DESC
LIMIT 5;
-- insert 1 record sai dữ liệu
INSERT INTO staging_student_performance(student_id, age, exam_score, health_index, risk_score)
VALUES (999999, 40, 150, NULL, NULL);

-- chạy lại validate
SELECT * FROM etl_validate_staging();

DELETE FROM staging_student_performance WHERE student_id = 999999;



-- Bước 4: Load - Upsert vào fact mart (incremental)
-- Tạo fact table
CREATE TABLE fact_student_performance (
    student_id BIGINT PRIMARY KEY,
    age INT,
    gender VARCHAR(10),
    major VARCHAR(30),
    study_hours_per_day FLOAT,
    social_media_hours FLOAT,
    netflix_hours FLOAT,
    part_time_job VARCHAR(3),
    attendance_percentage FLOAT,
    sleep_hours FLOAT,
    diet_quality VARCHAR(10),
    exercise_frequency INT,
    parental_education_level VARCHAR(30),
    internet_quality VARCHAR(10),
    mental_health_rating FLOAT,
    extracurricular_participation VARCHAR(3),
    previous_gpa FLOAT,
    semester INT,
    stress_level FLOAT,
    dropout_risk VARCHAR(3),
    social_activity INT,
    screen_time FLOAT,
    study_environment VARCHAR(30),
    access_to_tutoring VARCHAR(3),
    family_income_range VARCHAR(10),
    parental_support_level INT,
    motivation_level INT,
    exam_anxiety_score INT,
    learning_style VARCHAR(20),
    time_management_score FLOAT,
    exam_score INT,
    data_source VARCHAR(50),
    created_at TIMESTAMP,
    updated_at TIMESTAMP,
    is_active BOOLEAN,
    etl_loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- UPSERT incremental
INSERT INTO fact_student_performance (
    student_id, age, gender, major, study_hours_per_day, social_media_hours, netflix_hours,
    part_time_job, attendance_percentage, sleep_hours, diet_quality, exercise_frequency,
    parental_education_level, internet_quality, mental_health_rating, extracurricular_participation,
    previous_gpa, semester, stress_level, dropout_risk, social_activity, screen_time,
    study_environment, access_to_tutoring, family_income_range, parental_support_level,
    motivation_level, exam_anxiety_score, learning_style, time_management_score, exam_score,
    data_source, created_at, updated_at, is_active
)
SELECT 
    student_id, age, gender, major, study_hours_per_day, social_media_hours, netflix_hours,
    part_time_job, attendance_percentage, sleep_hours, diet_quality, exercise_frequency,
    parental_education_level, internet_quality, mental_health_rating, extracurricular_participation,
    previous_gpa, semester, stress_level, dropout_risk, social_activity, screen_time,
    study_environment, access_to_tutoring, family_income_range, parental_support_level,
    motivation_level, exam_anxiety_score, learning_style, time_management_score, exam_score,
    data_source, created_at, updated_at, is_active
FROM staging_student_performance
ON CONFLICT (student_id) 
DO UPDATE SET 
    updated_at = CURRENT_TIMESTAMP,
    is_active = EXCLUDED.is_active,
    etl_loaded_at = CURRENT_TIMESTAMP;

-- Indexes cho ML
CREATE INDEX IF NOT EXISTS idx_fact_major ON fact_student_performance (major);
CREATE INDEX IF NOT EXISTS idx_fact_gender ON fact_student_performance (gender);
CREATE INDEX IF NOT EXISTS idx_fact_risk_score ON fact_student_performance (risk_score);
CREATE INDEX IF NOT EXISTS idx_fact_exam_score ON fact_student_performance (exam_score);
CREATE INDEX IF NOT EXISTS idx_fact_motivation_adjusted ON fact_student_performance (motivation_adjusted_study);

-- Log load
INSERT INTO etl_audit_log (stage, row_count, status, message) 
SELECT 'LOAD', COUNT(*), 'SUCCESS', 'Loaded/Upserted ' || COUNT(*) || ' rows to fact mart (incremental)'
FROM fact_student_performance;


-- Feature distribution
SELECT performance_category, COUNT(*) AS count,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM fact_student_performance 
GROUP BY performance_category 
ORDER BY count DESC;
-- Cleanup staging
DROP TABLE IF EXISTS staging_student_performance;

-- Bước 5: Export - Đóng gói dữ liệu cho Python/ML

-- View ETL Audit Log (10 bước gần nhất)
SELECT 
    etl_run_id,
    stage,
    row_count,
    status,
    message,
    run_timestamp
FROM etl_audit_log
ORDER BY run_timestamp ASC
LIMIT 10;
-- Xem tất cả dữ liệu đã ETL
SELECT * FROM fact_student_performance;

-- Xem số lượng records
SELECT COUNT(*) FROM fact_student_performance;

-- Xem các features mới
SELECT student_id, health_index, risk_score, 
       study_efficiency, performance_category
FROM fact_student_performance
LIMIT 10;
