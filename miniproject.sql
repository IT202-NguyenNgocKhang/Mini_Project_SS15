CREATE DATABASE final_review;
USE final_review;

/* PHAN 1 */
-- BANG 1
CREATE TABLE teams (
	team_id INT PRIMARY KEY AUTO_INCREMENT,
    team_name VARCHAR(100) NOT NULL,
    hq_country VARCHAR(50) NOT NULL,
    budget_cap DECIMAL(15,2) NOT NULL,
    current_rank INT DEFAULT 0
);

-- BANG 2
CREATE TABLE drivers (
	driver_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    driver_number INT NOT NULL UNIQUE,
    nationality VARCHAR(50) NOT NULL,
    annual_salary DECIMAL(12,2),
    team_id INT,
    FOREIGN KEY (team_id) REFERENCES teams(team_id)
);

-- BANG 3
CREATE TABLE constructors_championship (
	championship_id INT PRIMARY KEY AUTO_INCREMENT,
    season_year YEAR NOT NULL,
    team_id INT,
    total_points DECIMAL (5,1) DEFAULT 0.0,
	FOREIGN KEY (team_id) REFERENCES teams(team_id)
);

-- BANG 4
CREATE TABLE races (
	race_id INT PRIMARY KEY AUTO_INCREMENT,
    race_name VARCHAR(100) NOT NULL,
    circuit_name VARCHAR(100) NOT NULL,
    race_date DATETIME NOT NULL,
    race_status VARCHAR(30) DEFAULT 'Scheduled'
);

-- BANG 5
CREATE TABLE race_results (
	result_id INT PRIMARY KEY AUTO_INCREMENT,
    driver_id INT,
    race_id INT,
    grid_position INT NOT NULL,
    finish_position INT NOT NULL,
    points_earned DECIMAL(4,1) DEFAULT 0.0,
    fastest_lap_speed DECIMAL(5,2) DEFAULT 0.00,
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id),
    FOREIGN KEY (race_id) REFERENCES races(race_id)
); 

/* PHAN 2 */
-- CAU 1
INSERT INTO teams (team_name, hq_country, budget_cap, current_rank)
VALUES ('Red Bull Racing','Austria',500000000,1),
       ('Mercedes','Germany',480000000,2),
       ('Ferrari','Italy',470000000,3),
       ('McLaren','UK',400000000,4),
       ('Aston Martin','UK',350000000,5);

INSERT INTO drivers (full_name, driver_number, nationality, annual_salary, team_id)
VALUES ('Max Verstappen',1,'Dutch',25000000,1),
       ('Lewis Hamilton',44,'British',30000000,2),
       ('Charles Leclerc',16,'Monaco',20000000,3),
       ('Lando Norris',4,'British',15000000,4),
       ('Fernando Alonso',14,'Spanish',12000000,5);

INSERT INTO constructors_championship (season_year, team_id, total_points)
VALUES (2026,1,250.5),
       (2026,2,200.0),
       (2026,3,180.0),
       (2026,4,150.0),
       (2026,5,120.0);

INSERT INTO races (race_name, circuit_name, race_date, race_status)
VALUES ('Bahrain GP','Sakhir Circuit','2026-03-10 15:00:00','Finished'),
       ('Monaco GP','Monte Carlo','2026-05-20 14:00:00','Scheduled'),
       ('Silverstone GP','Silverstone Circuit','2026-07-15 16:00:00','Scheduled'),
       ('Suzuka GP','Suzuka Circuit','2026-09-25 13:00:00','Scheduled'),
       ('Monza GP','Monza Circuit','2026-10-10 14:00:00','Scheduled');

INSERT INTO race_results (driver_id,race_id,grid_position,finish_position,points_earned,fastest_lap_speed)
VALUES (1,1,1,1,26.0,241.50),
       (2,1,2,2,18.0,239.00),
       (3,1,3,3,15.0,238.00),
       (4,1,4,4,0.0,0.00),
       (5,1,5,4,12.0,240.00);

-- CAU 2
-- UPDATE
SET SQL_SAFE_UPDATES = 0;
UPDATE drivers
SET annual_salary = annual_salary * 1.1
WHERE nationality = 'British' AND driver_id IN (
	SELECT driver_id
    FROM (
		SELECT driver_id
		FROM race_results
		GROUP BY driver_id
		HAVING AVG(points_earned) > 15.0
    ) AS temp_tbl
);

DELETE FROM race_results WHERE finish_position > 20;

/* PHAN 3 */
-- CAU 1
SELECT  full_name, driver_number, nationality
FROM drivers
WHERE annual_salary > 20000000 OR nationality = 'Dutch';

-- CAU 2
SELECT team_name, hq_country
FROM teams
WHERE current_rank BETWEEN 1 AND 3 AND (hq_country LIKE 'M%' OR hq_country LIKE 'G%'); 

-- CAU 3
SELECT race_id, race_name, race_date
FROM races
ORDER BY race_date DESC
LIMIT 2
OFFSET 2;

/* PHAN 4 */
-- CAU 1
SELECT d.full_name, t.team_name, SUM(rr.points_earned) AS total_point, MAX(rr.fastest_lap_speed) AS max_fastest_lap_speed
FROM drivers d
INNER JOIN teams t ON t.team_id = d.team_id
INNER JOIN race_results rr ON d.driver_id = rr.driver_id
GROUP BY d.driver_id, t.team_name;

-- CAU 2
SELECT t.team_name, SUM(rr.points_earned) AS total_team_points
FROM teams t
INNER JOIN drivers d ON t.team_id = d.team_id
INNER JOIN race_results rr ON d.driver_id = rr.driver_id
GROUP BY t.team_id, t.team_name
HAVING SUM(rr.points_earned) > 50.0;

-- CAU 3
SELECT driver_id, full_name, annual_salary
FROM drivers
WHERE annual_salary = (SELECT MAX(annual_salary) FROM drivers);

/* PHAN 5 */
-- CAU 1 - INDEX
CREATE INDEX idx_driver_perf 
ON race_results (finish_position, points_earned);

-- CAU 2 - VIEW
CREATE OR REPLACE VIEW view_team_financials AS
SELECT t.team_name, COUNT(d.driver_id) AS total_drivers, SUM(d.annual_salary) AS total_actual_salary
FROM teams t
INNER JOIN drivers d ON t.team_id = d.team_id
WHERE d.annual_salary > 0 OR d.driver_id IS NULL
GROUP BY t.team_id, t.team_name;

SELECT * FROM view_team_financials;

/* PHAN 6 */
-- CAU 1
DELIMITER //
	CREATE TRIGGER tg_after_insert_race_results
    AFTER INSERT ON race_results
    FOR EACH ROW
    BEGIN
		IF NEW.points_earned > 25 THEN
			UPDATE drivers 
			SET annual_salary = annual_salary + 50000.00
			WHERE driver_id = NEW.driver_id; 
		END IF;
    END //
DELIMITER ;

DELIMITER //
	CREATE TRIGGER tg_after_update_races
    AFTER UPDATE ON races
    FOR EACH ROW
    BEGIN
		DECLARE	winner_team_id INT;
        
        IF NEW.race_status = 'Finished' AND OLD.race_status <> 'Finished' THEN
			SELECT d.team_id INTO winner_team_id 
			FROM drivers d
			INNER JOIN race_results rr ON d.driver_id = rr.driver_id
			WHERE rr.race_id = NEW.race_id AND rr.finish_position = 1
			LIMIT 1;
			
            IF winner_team_id IS NOT NULL THEN
				UPDATE constructors_championship
				SET total_points = total_points + 10.0
				WHERE team_id = winner_team_id AND season_year = YEAR(NEW.race_date);
			END IF;
		END IF;	
    END //
DELIMITER ;

/* PHAN 7 */
-- CAU 1
DELIMITER //
	CREATE PROCEDURE proc_evaluate_driver (IN p_driver_id INT)
	BEGIN
		DECLARE v_total_points DECIMAL(5,1) DEFAULT 0.0;
		DECLARE v_evaluation VARCHAR(50);

		-- Tính tổng điểm
		SELECT COALESCE(SUM(points_earned), 0) INTO v_total_points
		FROM race_results
		WHERE driver_id = p_driver_id;

		-- LOGIC DK
		IF v_total_points > 100 THEN
			SET v_evaluation = 'World Champion Class';
		ELSEIF v_total_points BETWEEN 50 AND 100 THEN
			SET v_evaluation = 'Podium Contender';
		ELSE
			SET v_evaluation = 'Midfield Driver';
		END IF;

		-- TRA KET QUA
		SELECT p_driver_id AS driver_id, v_total_points AS total_points, v_evaluation AS evaluation;
	END //
DELIMITER //

CALL proc_evaluate_driver(3);

-- CAU 2
DELIMITER //
	CREATE PROCEDURE proc_transfer_driver (IN p_driver_id INT, IN p_new_team_id INT)
	BEGIN
		DECLARE v_old_team_id INT;
		DECLARE v_driver_salary DECIMAL(12,2);
		DECLARE v_current_team_spending DECIMAL(15,2);
		DECLARE v_budget_cap DECIMAL(15,2);

		START TRANSACTION;

		-- LAY THONG TIN MA DOI CU VA MUC LUONG CUA TAY DUA HIEN TAI 
		SELECT team_id, annual_salary INTO v_old_team_id, v_driver_salary
		FROM drivers
		WHERE driver_id = p_driver_id;
		
		-- TU DONG TAO BANG LUU LICH SU CHUYEN NHUONG (NEU CO)
		CREATE TABLE IF NOT EXISTS driver_transfer_history (
			history_id INT AUTO_INCREMENT,
			driver_id INT,
			old_team_id INT,
			new_team_id INT,
			transfer_date DATETIME,
			PRIMARY KEY (history_id)
		);

		-- CAP NHAT MA DOI MOI CHO TAI DUA
		UPDATE drivers 
		SET team_id = p_new_team_id
		WHERE driver_id = p_driver_id;

		-- CHEN LOG CHUYEN NHUONG
		INSERT INTO driver_transfer_history (driver_id, old_team_id, new_team_id, transfer_date)
		VALUES (p_driver_id, v_old_team_id, p_new_team_id, NOW());

		-- KIEM TRA QUY LUONG CO VUOT TRAN BUDGET_CAP CUA DOI MOI
		-- LAY TRAN NGAN SACH CUA DOI DUA MOI
		SELECT budget_cap INTO v_budget_cap FROM teams WHERE team_id = p_new_team_id;
		
		-- TINH TONG QUY LUONG CUA DOI DUA MOI SAU KHI NHAN NGUOI
		SELECT COALESCE(SUM(annual_salary), 0) INTO v_current_team_spending 
		FROM drivers 
		WHERE team_id = p_new_team_id;

		-- NEU VUOT NGUONG CHI PHI CHO PHEP -> HOAN TAC
		IF v_current_team_spending > v_budget_cap THEN
			ROLLBACK;
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Đội mới vượt quá giới hạn ngân sách!';
		ELSE
			-- HOP LE -> COMMIT
			COMMIT;
		END IF;
	END //
DELIMITER ;

CALL proc_transfer_driver(3, 5);
