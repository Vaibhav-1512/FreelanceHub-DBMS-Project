CREATE DATABASE IF NOT EXISTS freelancehub_phases CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE freelancehub_phases;

CREATE TABLE IF NOT EXISTS category (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    category_description VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS skill (
    skill_id INT AUTO_INCREMENT PRIMARY KEY,
    skill_name VARCHAR(100) NOT NULL UNIQUE,
    skill_group VARCHAR(50)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS client (
    client_id INT AUTO_INCREMENT PRIMARY KEY,
    client_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    street VARCHAR(150),
    city VARCHAR(60),
    state VARCHAR(60),
    pincode CHAR(6),
    registration_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    verification_status VARCHAR(12) NOT NULL DEFAULT 'unverified',
    CHECK (pincode IS NULL OR REGEXP_LIKE(pincode, '^[0-9]{6}$')),
    CHECK (verification_status IN ('unverified', 'verified'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS client_contact (
    client_id INT NOT NULL,
    contact_number VARCHAR(15) NOT NULL,
    PRIMARY KEY (client_id, contact_number),
    FOREIGN KEY (client_id) REFERENCES client (client_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS freelancer (
    freelancer_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50),
    email VARCHAR(150) NOT NULL UNIQUE,
    hourly_rate DECIMAL(8,2) NOT NULL,
    availability_status VARCHAR(12) NOT NULL DEFAULT 'available',
    experience_level VARCHAR(15),
    verification_status VARCHAR(12) NOT NULL DEFAULT 'unverified',
    CHECK (hourly_rate > 0),
    CHECK (availability_status IN ('available', 'busy', 'unavailable')),
    CHECK (experience_level IN ('entry', 'intermediate', 'expert')),
    CHECK (verification_status IN ('unverified', 'verified'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS freelancer_language (
    freelancer_id INT NOT NULL,
    language VARCHAR(40) NOT NULL,
    PRIMARY KEY (freelancer_id, language),
    FOREIGN KEY (freelancer_id) REFERENCES freelancer (freelancer_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS project (
    project_id INT AUTO_INCREMENT PRIMARY KEY,
    client_id INT NOT NULL,
    category_id INT NOT NULL,
    title VARCHAR(150) NOT NULL,
    description TEXT,
    budget_min DECIMAL(10,2) NOT NULL,
    budget_max DECIMAL(10,2) NOT NULL,
    project_type VARCHAR(10) NOT NULL,
    posted_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    deadline DATE NOT NULL,
    project_status VARCHAR(12) NOT NULL DEFAULT 'open',
    FOREIGN KEY (client_id) REFERENCES client (client_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (category_id) REFERENCES category (category_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (budget_min >= 0 AND budget_max >= budget_min),
    CHECK (project_type IN ('fixed', 'hourly')),
    CHECK (deadline > posted_date),
    CHECK (project_status IN ('open', 'in-progress', 'completed', 'cancelled'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS project_skill (
    project_id INT NOT NULL,
    skill_id INT NOT NULL,
    importance_level VARCHAR(10) NOT NULL,
    PRIMARY KEY (project_id, skill_id),
    FOREIGN KEY (project_id) REFERENCES project (project_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (skill_id) REFERENCES skill (skill_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (importance_level IN ('essential', 'preferred'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS freelancer_skill (
    freelancer_id INT NOT NULL,
    skill_id INT NOT NULL,
    proficiency_level VARCHAR(15) NOT NULL,
    years_of_experience DECIMAL(4,1) NOT NULL DEFAULT 0,
    PRIMARY KEY (freelancer_id, skill_id),
    FOREIGN KEY (freelancer_id) REFERENCES freelancer (freelancer_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (skill_id) REFERENCES skill (skill_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (proficiency_level IN ('beginner', 'intermediate', 'advanced', 'expert')),
    CHECK (years_of_experience >= 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS bid (
    bid_id INT AUTO_INCREMENT PRIMARY KEY,
    project_id INT NOT NULL,
    freelancer_id INT NOT NULL,
    proposed_amount DECIMAL(10,2) NOT NULL,
    delivery_days INT NOT NULL,
    cover_note TEXT,
    bid_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    bid_status VARCHAR(10) NOT NULL DEFAULT 'pending',
    UNIQUE (project_id, freelancer_id),
    FOREIGN KEY (project_id) REFERENCES project (project_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (freelancer_id) REFERENCES freelancer (freelancer_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (proposed_amount > 0),
    CHECK (delivery_days > 0),
    CHECK (bid_status IN ('pending', 'accepted', 'rejected'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS contract (
    contract_id INT AUTO_INCREMENT PRIMARY KEY,
    bid_id INT NOT NULL UNIQUE,
    project_id INT NOT NULL UNIQUE,
    client_id INT NOT NULL,
    freelancer_id INT NOT NULL,
    start_date DATE NOT NULL,
    planned_end_date DATE NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL,
    contract_status VARCHAR(12) NOT NULL DEFAULT 'active',
    completed_date DATE,
    FOREIGN KEY (bid_id) REFERENCES bid (bid_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (project_id) REFERENCES project (project_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (client_id) REFERENCES client (client_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (freelancer_id) REFERENCES freelancer (freelancer_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (planned_end_date >= start_date),
    CHECK (total_amount > 0),
    CHECK (contract_status IN ('active', 'completed', 'terminated'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS milestone (
    contract_id INT NOT NULL,
    milestone_number INT NOT NULL,
    milestone_title VARCHAR(150) NOT NULL,
    due_date DATE NOT NULL,
    milestone_amount DECIMAL(12,2) NOT NULL,
    milestone_status VARCHAR(12) NOT NULL DEFAULT 'pending',
    PRIMARY KEY (contract_id, milestone_number),
    FOREIGN KEY (contract_id) REFERENCES contract (contract_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CHECK (milestone_number > 0),
    CHECK (milestone_amount > 0),
    CHECK (milestone_status IN ('pending', 'submitted', 'approved', 'paid'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payment (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    contract_id INT NOT NULL,
    milestone_number INT NOT NULL,
    payment_date DATE NOT NULL,
    amount_paid DECIMAL(12,2) NOT NULL,
    platform_fee DECIMAL(12,2) GENERATED ALWAYS AS (amount_paid * 0.20) STORED,
    payment_method VARCHAR(15) NOT NULL,
    transaction_status VARCHAR(10) NOT NULL DEFAULT 'pending',
    UNIQUE (contract_id, milestone_number),
    FOREIGN KEY (contract_id, milestone_number) REFERENCES milestone (contract_id, milestone_number)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (amount_paid > 0),
    CHECK (payment_method IN ('bank_transfer', 'upi', 'card', 'wallet')),
    CHECK (transaction_status IN ('pending', 'success', 'failed'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS review (
    review_id INT AUTO_INCREMENT PRIMARY KEY,
    contract_id INT NOT NULL,
    reviewer_type VARCHAR(10) NOT NULL,
    rating TINYINT NOT NULL,
    comment TEXT,
    review_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    UNIQUE (contract_id, reviewer_type),
    FOREIGN KEY (contract_id) REFERENCES contract (contract_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (reviewer_type IN ('client', 'freelancer')),
    CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS portfolio_item (
    freelancer_id INT NOT NULL,
    item_number INT NOT NULL,
    item_title VARCHAR(150) NOT NULL,
    item_description TEXT,
    work_link VARCHAR(255),
    upload_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    PRIMARY KEY (freelancer_id, item_number),
    FOREIGN KEY (freelancer_id) REFERENCES freelancer (freelancer_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CHECK (item_number > 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dispute (
    dispute_id INT AUTO_INCREMENT PRIMARY KEY,
    contract_id INT NOT NULL,
    raised_by VARCHAR(10) NOT NULL,
    reason TEXT NOT NULL,
    raised_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    dispute_status VARCHAR(10) NOT NULL DEFAULT 'open',
    resolution_notes TEXT,
    resolved_date DATE,

    unresolved_contract_id INT GENERATED ALWAYS AS (
        CASE WHEN dispute_status IN ('open', 'escalated') THEN contract_id END
    ) VIRTUAL,
    UNIQUE (unresolved_contract_id),
    FOREIGN KEY (contract_id) REFERENCES contract (contract_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CHECK (raised_by IN ('client', 'freelancer')),
    CHECK (dispute_status IN ('open', 'resolved', 'escalated'))
) ENGINE=InnoDB;

CREATE OR REPLACE VIEW v_client_summary AS
SELECT c.client_id, c.client_name,
       (SELECT COUNT(*) FROM project p WHERE p.client_id = c.client_id) AS total_projects_posted,
       (SELECT AVG(r.rating)
        FROM contract ct JOIN review r ON r.contract_id = ct.contract_id
        WHERE ct.client_id = c.client_id AND r.reviewer_type = 'client') AS average_rating_given
FROM client c;

CREATE OR REPLACE VIEW v_freelancer_summary AS
SELECT f.freelancer_id, CONCAT_WS(' ', f.first_name, f.last_name) AS freelancer_name,
       (SELECT AVG(r.rating)
        FROM contract ct JOIN review r ON r.contract_id = ct.contract_id
        WHERE ct.freelancer_id = f.freelancer_id AND r.reviewer_type = 'client') AS average_rating,
       (SELECT COALESCE(SUM(p.amount_paid - p.platform_fee), 0)
        FROM contract ct JOIN payment p ON p.contract_id = ct.contract_id
        WHERE ct.freelancer_id = f.freelancer_id AND p.transaction_status = 'success') AS total_earnings
FROM freelancer f;

DROP TRIGGER IF EXISTS trg_project_before_insert;
DROP TRIGGER IF EXISTS trg_project_skill_before_delete;
DROP TRIGGER IF EXISTS trg_bid_before_insert;
DROP TRIGGER IF EXISTS trg_contract_before_insert;
DROP TRIGGER IF EXISTS trg_contract_before_update;
DROP TRIGGER IF EXISTS trg_milestone_before_insert;
DROP TRIGGER IF EXISTS trg_milestone_before_update;
DROP TRIGGER IF EXISTS trg_milestone_before_delete;
DROP TRIGGER IF EXISTS trg_payment_before_insert;
DROP TRIGGER IF EXISTS trg_review_before_insert;
DROP TRIGGER IF EXISTS trg_portfolio_before_insert;
DROP TRIGGER IF EXISTS trg_dispute_before_insert;
DROP TRIGGER IF EXISTS trg_dispute_before_update;
DROP PROCEDURE IF EXISTS sp_check_milestone_plan;
DROP PROCEDURE IF EXISTS sp_post_project;
DROP PROCEDURE IF EXISTS sp_report_open_project_bids;
DROP PROCEDURE IF EXISTS sp_report_freelancer_net_payouts;
DROP PROCEDURE IF EXISTS sp_accept_bid;
DROP PROCEDURE IF EXISTS sp_approve_milestone;
DROP FUNCTION IF EXISTS fn_net_after_platform_fee;
DROP FUNCTION IF EXISTS fn_bid_within_project_budget;

DELIMITER $$

CREATE PROCEDURE sp_check_milestone_plan(IN p_contract_id INT)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_planned DECIMAL(22,2);

    SELECT total_amount INTO v_total FROM contract WHERE contract_id = p_contract_id;
    SELECT SUM(milestone_amount) INTO v_planned FROM milestone WHERE contract_id = p_contract_id;
    IF v_total IS NULL OR v_planned IS NULL OR v_planned <> v_total THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Milestone amounts must add up to the contract total';
    END IF;
END$$

CREATE TRIGGER trg_project_before_insert
BEFORE INSERT ON project FOR EACH ROW
BEGIN
    DECLARE v_verification VARCHAR(12);
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Client does not exist';

    SELECT verification_status INTO v_verification
    FROM client WHERE client_id = NEW.client_id FOR SHARE;

    IF v_verification <> 'verified' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only verified clients may post projects';
    END IF;
    IF NEW.deadline IS NULL OR NEW.deadline <= CURRENT_DATE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Project deadline must be in the future';
    END IF;
END$$

CREATE PROCEDURE sp_post_project(
    IN p_client_id INT,
    IN p_category_id INT,
    IN p_title VARCHAR(150),
    IN p_description TEXT,
    IN p_budget_min DECIMAL(10,2),
    IN p_budget_max DECIMAL(10,2),
    IN p_project_type VARCHAR(10),
    IN p_deadline DATE,
    IN p_first_skill_id INT,
    OUT p_project_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_project_id = NULL;
        RESIGNAL;
    END;

    SET p_project_id = NULL;
    START TRANSACTION;
    INSERT INTO project (client_id, category_id, title, description, budget_min, budget_max, project_type, deadline)
    VALUES (p_client_id, p_category_id, p_title, p_description, p_budget_min, p_budget_max, p_project_type, p_deadline);
    SET p_project_id = LAST_INSERT_ID();
    INSERT INTO project_skill (project_id, skill_id, importance_level)
    VALUES (p_project_id, p_first_skill_id, 'essential');
    COMMIT;
END$$

CREATE TRIGGER trg_project_skill_before_delete
BEFORE DELETE ON project_skill FOR EACH ROW
BEGIN
    DECLARE v_project_id INT;

    SELECT project_id INTO v_project_id FROM project WHERE project_id = OLD.project_id FOR UPDATE;
    IF (SELECT COUNT(*) FROM project_skill WHERE project_id = v_project_id) = 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A project must keep at least one required skill';
    END IF;
END$$

CREATE TRIGGER trg_bid_before_insert
BEFORE INSERT ON bid FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(12);
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Project does not exist';

    SELECT project_status INTO v_status FROM project WHERE project_id = NEW.project_id FOR UPDATE;
    IF v_status <> 'open' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bids require an open project';
    END IF;
    IF NEW.bid_status <> 'pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'New bids must be pending. Use sp_accept_bid to accept a bid';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM project_skill WHERE project_id = NEW.project_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Add a required project skill before bidding';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM freelancer_skill WHERE freelancer_id = NEW.freelancer_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A freelancer must list at least one skill before bidding';
    END IF;
END$$

CREATE TRIGGER trg_contract_before_insert
BEFORE INSERT ON contract FOR EACH ROW
BEGIN
    DECLARE v_bid_project INT;
    DECLARE v_bid_freelancer INT;
    DECLARE v_bid_status VARCHAR(10);
    DECLARE v_client_id INT;
    DECLARE v_availability VARCHAR(12);
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Contract requires an existing bid, project and freelancer';

    SELECT b.project_id, b.freelancer_id, b.bid_status, p.client_id, f.availability_status
    INTO v_bid_project, v_bid_freelancer, v_bid_status, v_client_id, v_availability
    FROM bid b
    JOIN project p ON p.project_id = b.project_id
    JOIN freelancer f ON f.freelancer_id = b.freelancer_id
    WHERE b.bid_id = NEW.bid_id;
    IF v_bid_status <> 'accepted' OR NEW.project_id <> v_bid_project
       OR NEW.client_id <> v_client_id OR NEW.freelancer_id <> v_bid_freelancer THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Contract parties and project must match the accepted bid';
    END IF;
    IF v_availability = 'unavailable' OR NEW.contract_status <> 'active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A new contract must be active with an available or busy freelancer';
    END IF;
    SET NEW.completed_date = NULL;
END$$

CREATE TRIGGER trg_contract_before_update
BEFORE UPDATE ON contract FOR EACH ROW
BEGIN
    IF NEW.bid_id <> OLD.bid_id OR NEW.project_id <> OLD.project_id
       OR NEW.client_id <> OLD.client_id OR NEW.freelancer_id <> OLD.freelancer_id
       OR NEW.total_amount <> OLD.total_amount THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Contract parties, project, bid and total are fixed at acceptance';
    END IF;
    IF OLD.contract_status <> 'active' AND NEW.contract_status <> OLD.contract_status THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A closed contract cannot change status';
    END IF;
    SET NEW.completed_date = OLD.completed_date;
    IF NEW.contract_status = 'completed' AND OLD.contract_status <> 'completed' THEN
        CALL sp_check_milestone_plan(OLD.contract_id);
        SET NEW.completed_date = CURRENT_DATE;
    END IF;
END$$

CREATE TRIGGER trg_milestone_before_insert
BEFORE INSERT ON milestone FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_status VARCHAR(12);
    SELECT total_amount, contract_status INTO v_total, v_status
    FROM contract WHERE contract_id = NEW.contract_id FOR UPDATE;

    IF v_status IS NULL OR v_status <> 'active' OR NEW.milestone_status <> 'pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'New milestones must be pending on an active contract';
    END IF;
    IF NEW.milestone_amount + (
        SELECT COALESCE(SUM(milestone_amount), 0) FROM milestone WHERE contract_id = NEW.contract_id
    ) > v_total THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Milestone amounts cannot exceed the contract total';
    END IF;
END$$

CREATE TRIGGER trg_milestone_before_update
BEFORE UPDATE ON milestone FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_status VARCHAR(12);
    SELECT total_amount, contract_status INTO v_total, v_status
    FROM contract WHERE contract_id = OLD.contract_id FOR UPDATE;

    IF NEW.contract_id <> OLD.contract_id OR NEW.milestone_number <> OLD.milestone_number
       OR v_status <> 'active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Edit milestones on their original active contract only';
    END IF;
    IF NEW.milestone_amount <> OLD.milestone_amount THEN
        IF EXISTS (SELECT 1 FROM milestone WHERE contract_id = OLD.contract_id AND milestone_status <> 'pending') THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A milestone plan is fixed once work is submitted';
        END IF;
        IF NEW.milestone_amount - OLD.milestone_amount + (
            SELECT SUM(milestone_amount) FROM milestone WHERE contract_id = OLD.contract_id
        ) > v_total THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Milestone amounts cannot exceed the contract total';
        END IF;
    END IF;
    IF NEW.milestone_status <> OLD.milestone_status THEN
        IF NOT ((OLD.milestone_status = 'pending' AND NEW.milestone_status = 'submitted')
            OR (OLD.milestone_status = 'submitted' AND NEW.milestone_status = 'approved')
            OR (OLD.milestone_status = 'approved' AND NEW.milestone_status = 'paid')) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Milestone sequence is pending, submitted, approved, paid';
        END IF;
        IF NEW.milestone_amount <> OLD.milestone_amount THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Change the milestone amount before submitting it';
        END IF;
        CALL sp_check_milestone_plan(OLD.contract_id);
        IF NEW.milestone_status = 'paid' AND NOT EXISTS (
            SELECT 1 FROM payment WHERE contract_id = OLD.contract_id AND milestone_number = OLD.milestone_number
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A payment record is required before marking a milestone paid';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_milestone_before_delete
BEFORE DELETE ON milestone FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(12);
    SELECT contract_status INTO v_status FROM contract WHERE contract_id = OLD.contract_id FOR UPDATE;
    IF v_status <> 'active' OR EXISTS (
        SELECT 1 FROM milestone WHERE contract_id = OLD.contract_id AND milestone_status <> 'pending'
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only a pending milestone plan on an active contract can be edited';
    END IF;
END$$

CREATE TRIGGER trg_payment_before_insert
BEFORE INSERT ON payment FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(12);
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Milestone does not exist';

    SELECT milestone_status INTO v_status FROM milestone
    WHERE contract_id = NEW.contract_id AND milestone_number = NEW.milestone_number FOR UPDATE;
    IF v_status <> 'approved' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment requires an approved milestone';
    END IF;
    IF NEW.amount_paid IS NULL OR NEW.amount_paid <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment amount must be positive';
    END IF;
END$$

CREATE TRIGGER trg_review_before_insert
BEFORE INSERT ON review FOR EACH ROW
BEGIN
    DECLARE v_completed_date DATE;
    SELECT completed_date INTO v_completed_date FROM contract
    WHERE contract_id = NEW.contract_id AND contract_status = 'completed';

    IF v_completed_date IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reviews require a completed contract';
    END IF;
    IF NEW.review_date < v_completed_date OR NEW.review_date > CURRENT_DATE
       OR CURRENT_DATE > DATE_ADD(v_completed_date, INTERVAL 30 DAY) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reviews must be submitted within 30 days of completion';
    END IF;
END$$

CREATE TRIGGER trg_portfolio_before_insert
BEFORE INSERT ON portfolio_item FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM freelancer WHERE freelancer_id = NEW.freelancer_id AND verification_status = 'verified'
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only verified freelancers may upload portfolio items';
    END IF;
END$$

CREATE TRIGGER trg_dispute_before_insert
BEFORE INSERT ON dispute FOR EACH ROW
BEGIN
    IF NEW.dispute_status = 'resolved' THEN
        SET NEW.resolved_date = COALESCE(NEW.resolved_date, CURRENT_DATE);
    ELSE
        SET NEW.resolved_date = NULL;
        SET NEW.resolution_notes = NULL;
    END IF;
END$$

CREATE TRIGGER trg_dispute_before_update
BEFORE UPDATE ON dispute FOR EACH ROW
BEGIN
    IF NEW.dispute_status = 'resolved' AND OLD.dispute_status <> 'resolved' THEN
        SET NEW.resolved_date = CURRENT_DATE;
    ELSEIF NEW.dispute_status = 'resolved' THEN
        SET NEW.resolved_date = OLD.resolved_date;
    ELSE
        SET NEW.resolved_date = NULL;
        SET NEW.resolution_notes = NULL;
    END IF;
END$$

CREATE PROCEDURE sp_report_open_project_bids()
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_open BOOLEAN DEFAULT FALSE;
    DECLARE v_project_id INT;
    DECLARE v_title VARCHAR(150);
    DECLARE v_budget DECIMAL(10,2);
    DECLARE v_count BIGINT;
    DECLARE v_average DECIMAL(10,2);
    DECLARE cur_projects CURSOR FOR
        SELECT p.project_id, p.title, p.budget_max, COUNT(b.bid_id), AVG(b.proposed_amount)
        FROM project p LEFT JOIN bid b ON b.project_id = p.project_id
        WHERE p.project_status = 'open'
        GROUP BY p.project_id, p.title, p.budget_max
        ORDER BY p.project_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_open THEN CLOSE cur_projects; END IF;
        DROP TEMPORARY TABLE IF EXISTS tmp_open_project_bid_report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_open_project_bid_report;
    CREATE TEMPORARY TABLE tmp_open_project_bid_report (
        project_id INT, project_title VARCHAR(150), budget_max DECIMAL(10,2),
        bid_count BIGINT, average_bid DECIMAL(10,2)
    );
    OPEN cur_projects;
    SET v_open = TRUE;
    read_projects: LOOP
        FETCH cur_projects INTO v_project_id, v_title, v_budget, v_count, v_average;
        IF v_done THEN LEAVE read_projects; END IF;
        INSERT INTO tmp_open_project_bid_report VALUES (v_project_id, v_title, v_budget, v_count, v_average);
    END LOOP;
    CLOSE cur_projects;
    SET v_open = FALSE;
    SELECT * FROM tmp_open_project_bid_report ORDER BY project_id;
    DROP TEMPORARY TABLE tmp_open_project_bid_report;
END$$

CREATE PROCEDURE sp_report_freelancer_net_payouts()
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_open BOOLEAN DEFAULT FALSE;
    DECLARE v_freelancer_id INT;
    DECLARE v_name VARCHAR(101);
    DECLARE v_gross DECIMAL(22,2);
    DECLARE v_fees DECIMAL(22,2);
    DECLARE cur_freelancers CURSOR FOR
        SELECT f.freelancer_id, CONCAT_WS(' ', f.first_name, f.last_name),
               COALESCE(SUM(p.amount_paid), 0), COALESCE(SUM(p.platform_fee), 0)
        FROM freelancer f
        LEFT JOIN contract c ON c.freelancer_id = f.freelancer_id
        LEFT JOIN payment p ON p.contract_id = c.contract_id AND p.transaction_status = 'success'
        GROUP BY f.freelancer_id, f.first_name, f.last_name
        ORDER BY f.freelancer_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_open THEN CLOSE cur_freelancers; END IF;
        DROP TEMPORARY TABLE IF EXISTS tmp_freelancer_payout_report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_freelancer_payout_report;
    CREATE TEMPORARY TABLE tmp_freelancer_payout_report (
        freelancer_id INT, freelancer_name VARCHAR(101), gross_paid DECIMAL(22,2),
        platform_fees DECIMAL(22,2), net_payout DECIMAL(22,2)
    );
    OPEN cur_freelancers;
    SET v_open = TRUE;
    read_freelancers: LOOP
        FETCH cur_freelancers INTO v_freelancer_id, v_name, v_gross, v_fees;
        IF v_done THEN LEAVE read_freelancers; END IF;
        INSERT INTO tmp_freelancer_payout_report
        VALUES (v_freelancer_id, v_name, v_gross, v_fees, v_gross - v_fees);
    END LOOP;
    CLOSE cur_freelancers;
    SET v_open = FALSE;
    SELECT * FROM tmp_freelancer_payout_report ORDER BY freelancer_id;
    DROP TEMPORARY TABLE tmp_freelancer_payout_report;
END$$

CREATE PROCEDURE sp_accept_bid(
    IN p_bid_id INT, IN p_start_date DATE, IN p_planned_end_date DATE, OUT p_contract_id INT
)
BEGIN
    DECLARE v_project_id INT;
    DECLARE v_client_id INT;
    DECLARE v_freelancer_id INT;
    DECLARE v_amount DECIMAL(10,2);
    DECLARE v_bid_status VARCHAR(10);
    DECLARE v_project_status VARCHAR(12);
    DECLARE v_availability VARCHAR(12);
    DECLARE EXIT HANDLER FOR NOT FOUND
    BEGIN
        ROLLBACK;
        SET p_contract_id = NULL;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bid or related record does not exist';
    END;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_contract_id = NULL;
        RESIGNAL;
    END;

    SET p_contract_id = NULL;
    START TRANSACTION;
    IF p_start_date IS NULL OR p_planned_end_date IS NULL OR p_planned_end_date < p_start_date THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid contract dates';
    END IF;

    SELECT project_id INTO v_project_id FROM bid WHERE bid_id = p_bid_id;
    SELECT client_id, project_status INTO v_client_id, v_project_status
    FROM project WHERE project_id = v_project_id FOR UPDATE;
    SELECT freelancer_id, proposed_amount, bid_status INTO v_freelancer_id, v_amount, v_bid_status
    FROM bid WHERE bid_id = p_bid_id AND project_id = v_project_id FOR UPDATE;
    SELECT availability_status INTO v_availability
    FROM freelancer WHERE freelancer_id = v_freelancer_id FOR UPDATE;

    IF v_bid_status <> 'pending' OR v_project_status <> 'open' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bid must be pending on an open project';
    END IF;
    IF v_availability = 'unavailable' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Freelancer is unavailable';
    END IF;

    UPDATE bid SET bid_status = 'accepted' WHERE bid_id = p_bid_id;
    UPDATE bid SET bid_status = 'rejected'
    WHERE project_id = v_project_id AND bid_id <> p_bid_id AND bid_status = 'pending';
    INSERT INTO contract (bid_id, project_id, client_id, freelancer_id, start_date, planned_end_date, total_amount)
    VALUES (p_bid_id, v_project_id, v_client_id, v_freelancer_id, p_start_date, p_planned_end_date, v_amount);
    SET p_contract_id = LAST_INSERT_ID();
    UPDATE project SET project_status = 'in-progress' WHERE project_id = v_project_id;
    COMMIT;
END$$

CREATE PROCEDURE sp_approve_milestone(
    IN p_contract_id INT, IN p_milestone_number INT, IN p_payment_method VARCHAR(15), OUT p_payment_id INT
)
BEGIN
    DECLARE v_amount DECIMAL(12,2);
    DECLARE v_status VARCHAR(12);
    DECLARE v_contract_status VARCHAR(12);
    DECLARE EXIT HANDLER FOR NOT FOUND
    BEGIN
        ROLLBACK;
        SET p_payment_id = NULL;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Contract or milestone does not exist';
    END;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_payment_id = NULL;
        RESIGNAL;
    END;

    SET p_payment_id = NULL;
    START TRANSACTION;
    IF p_payment_method IS NULL OR p_payment_method NOT IN ('bank_transfer', 'upi', 'card', 'wallet') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unsupported payment method';
    END IF;
    SELECT contract_status INTO v_contract_status FROM contract WHERE contract_id = p_contract_id FOR UPDATE;
    SELECT milestone_amount, milestone_status INTO v_amount, v_status
    FROM milestone WHERE contract_id = p_contract_id AND milestone_number = p_milestone_number FOR UPDATE;

    IF v_contract_status <> 'active' OR v_status <> 'submitted' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only submitted milestones on an active contract may be approved';
    END IF;

    UPDATE milestone SET milestone_status = 'approved'
    WHERE contract_id = p_contract_id AND milestone_number = p_milestone_number;
    INSERT INTO payment (contract_id, milestone_number, payment_date, amount_paid, payment_method, transaction_status)
    VALUES (p_contract_id, p_milestone_number, CURRENT_DATE, v_amount, p_payment_method, 'pending');
    SET p_payment_id = LAST_INSERT_ID();
    UPDATE milestone SET milestone_status = 'paid'
    WHERE contract_id = p_contract_id AND milestone_number = p_milestone_number;
    COMMIT;
END$$

CREATE FUNCTION fn_net_after_platform_fee(p_amount DECIMAL(12,2))
RETURNS DECIMAL(12,2) DETERMINISTIC NO SQL
BEGIN
    IF p_amount IS NULL OR p_amount < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must be zero or greater';
    END IF;
    RETURN ROUND(p_amount * 0.80, 2);
END$$

CREATE FUNCTION fn_bid_within_project_budget(p_project_id INT, p_amount DECIMAL(10,2))
RETURNS TINYINT NOT DETERMINISTIC READS SQL DATA
BEGIN
    DECLARE v_min DECIMAL(10,2);
    DECLARE v_max DECIMAL(10,2);
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Project does not exist';

    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bid amount must be positive';
    END IF;
    SELECT budget_min, budget_max INTO v_min, v_max FROM project WHERE project_id = p_project_id;
    RETURN p_amount BETWEEN v_min AND v_max;
END$$

DELIMITER ;

DROP PROCEDURE IF EXISTS sp_load_freelancehub_sample;
DELIMITER $$

CREATE PROCEDURE sp_load_freelancehub_sample()
seed: BEGIN
    DECLARE v_category INT;
    DECLARE v_python INT;
    DECLARE v_sql INT;
    DECLARE v_client INT;
    DECLARE v_aarav INT;
    DECLARE v_mira INT;
    DECLARE v_project INT;
    DECLARE v_bid INT;
    DECLARE v_contract INT;
    DECLARE v_dispute INT;
    DECLARE v_deadline DATE DEFAULT (CURRENT_DATE + INTERVAL 30 DAY);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    IF EXISTS (SELECT 1 FROM client WHERE email = 'client@example.test') THEN
        COMMIT;
        LEAVE seed;
    END IF;

    INSERT INTO category (category_name, category_description) VALUES ('Web Development', 'Websites and applications')
    ON DUPLICATE KEY UPDATE category_id = LAST_INSERT_ID(category_id);
    SET v_category = LAST_INSERT_ID();
    INSERT INTO skill (skill_name, skill_group) VALUES ('Python', 'Development')
    ON DUPLICATE KEY UPDATE skill_id = LAST_INSERT_ID(skill_id);
    SET v_python = LAST_INSERT_ID();
    INSERT INTO skill (skill_name, skill_group) VALUES ('SQL', 'Development')
    ON DUPLICATE KEY UPDATE skill_id = LAST_INSERT_ID(skill_id);
    SET v_sql = LAST_INSERT_ID();

    INSERT INTO client (client_name, email, city, state, pincode, verification_status)
    VALUES ('Northstar Studio', 'client@example.test', 'Chandigarh', 'Punjab', '160001', 'verified');
    SET v_client = LAST_INSERT_ID();
    INSERT INTO client_contact VALUES (v_client, '+91-9876500001');

    INSERT INTO freelancer (first_name, last_name, email, hourly_rate, experience_level, verification_status)
    VALUES ('Aarav', 'Mehta', 'freelancer@example.test', 1200, 'intermediate', 'verified');
    SET v_aarav = LAST_INSERT_ID();
    INSERT INTO freelancer (first_name, last_name, email, hourly_rate, experience_level, verification_status)
    VALUES ('Mira', 'Rao', 'mira@example.test', 1000, 'intermediate', 'verified');
    SET v_mira = LAST_INSERT_ID();
    INSERT INTO freelancer_language VALUES (v_aarav, 'English'), (v_mira, 'English');
    INSERT INTO freelancer_skill VALUES (v_aarav, v_python, 'advanced', 3.0),
        (v_aarav, v_sql, 'intermediate', 2.0), (v_mira, v_sql, 'advanced', 3.0);

    INSERT INTO project (client_id, category_id, title, budget_min, budget_max, project_type, deadline)
    VALUES (v_client, v_category, 'Marketplace landing page', 20000, 30000, 'fixed', v_deadline);
    SET v_project = LAST_INSERT_ID();
    INSERT INTO project_skill VALUES (v_project, v_python, 'essential'), (v_project, v_sql, 'preferred');

    INSERT INTO bid (project_id, freelancer_id, proposed_amount, delivery_days) VALUES (v_project, v_aarav, 25000, 20);
    SET v_bid = LAST_INSERT_ID();
    UPDATE bid SET bid_status = 'accepted' WHERE bid_id = v_bid;
    INSERT INTO contract (bid_id, project_id, client_id, freelancer_id, start_date, planned_end_date, total_amount)
    VALUES (v_bid, v_project, v_client, v_aarav, CURRENT_DATE, v_deadline, 25000);
    SET v_contract = LAST_INSERT_ID();
    UPDATE project SET project_status = 'in-progress' WHERE project_id = v_project;

    INSERT INTO milestone (contract_id, milestone_number, milestone_title, due_date, milestone_amount)
    VALUES (v_contract, 1, 'Design and build', v_deadline, 25000);
    UPDATE milestone SET milestone_status = 'submitted' WHERE contract_id = v_contract AND milestone_number = 1;
    UPDATE milestone SET milestone_status = 'approved' WHERE contract_id = v_contract AND milestone_number = 1;
    INSERT INTO payment (contract_id, milestone_number, payment_date, amount_paid, payment_method, transaction_status)
    VALUES (v_contract, 1, CURRENT_DATE, 25000, 'upi', 'success');

    UPDATE contract SET contract_status = 'completed' WHERE contract_id = v_contract;
    UPDATE project SET project_status = 'completed' WHERE project_id = v_project;
    INSERT INTO review (contract_id, reviewer_type, rating, comment)
    VALUES (v_contract, 'client', 5, 'Clear communication and reliable delivery.'),
           (v_contract, 'freelancer', 5, 'Helpful feedback throughout the project.');
    INSERT INTO portfolio_item (freelancer_id, item_number, item_title, item_description, work_link)
    VALUES (v_aarav, 1, 'Marketplace landing page', 'Responsive client project', 'https://example.test/work');
    INSERT INTO dispute (contract_id, raised_by, reason) VALUES (v_contract, 'client', 'Clarification request');
    SET v_dispute = LAST_INSERT_ID();
    UPDATE dispute SET dispute_status = 'resolved', resolution_notes = 'Clarification supplied' WHERE dispute_id = v_dispute;

    INSERT INTO project (client_id, category_id, title, budget_min, budget_max, project_type, deadline)
    VALUES (v_client, v_category, 'Analytics dashboard', 10000, 20000, 'fixed', v_deadline);
    SET v_project = LAST_INSERT_ID();
    INSERT INTO project_skill VALUES (v_project, v_sql, 'essential');
    INSERT INTO bid (project_id, freelancer_id, proposed_amount, delivery_days)
    VALUES (v_project, v_aarav, 15000, 12), (v_project, v_mira, 16000, 10);
    COMMIT;
END$$

DELIMITER ;
CALL sp_load_freelancehub_sample();
DROP PROCEDURE sp_load_freelancehub_sample;

SELECT table_name FROM information_schema.tables
WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE'
ORDER BY table_name;

SELECT p.title, c.client_name, CONCAT_WS(' ', f.first_name, f.last_name) AS freelancer,
       ct.contract_status, m.milestone_status, py.amount_paid, py.platform_fee
FROM project p
JOIN client c ON c.client_id = p.client_id
JOIN contract ct ON ct.project_id = p.project_id
JOIN freelancer f ON f.freelancer_id = ct.freelancer_id
JOIN milestone m ON m.contract_id = ct.contract_id
JOIN payment py ON py.contract_id = m.contract_id AND py.milestone_number = m.milestone_number
ORDER BY p.project_id, m.milestone_number;

SELECT p.title, s.skill_name, ps.importance_level,
       CONCAT_WS(' ', f.first_name, f.last_name) AS freelancer, fs.proficiency_level
FROM project p
JOIN project_skill ps ON ps.project_id = p.project_id
JOIN skill s ON s.skill_id = ps.skill_id
JOIN freelancer_skill fs ON fs.skill_id = s.skill_id
JOIN freelancer f ON f.freelancer_id = fs.freelancer_id
ORDER BY p.project_id, s.skill_name, f.freelancer_id;

SELECT contract_id, COUNT(*) AS review_count FROM review GROUP BY contract_id;
SELECT amount_paid, platform_fee, amount_paid - platform_fee AS freelancer_net FROM payment;
SELECT * FROM v_client_summary ORDER BY client_id;
SELECT * FROM v_freelancer_summary ORDER BY freelancer_id;

CALL sp_report_open_project_bids();
CALL sp_report_freelancer_net_payouts();
SELECT fn_net_after_platform_fee(1000.00) AS net_amount;
SELECT fn_bid_within_project_budget(p.project_id, 15000.00) AS bid_in_budget
FROM project p JOIN client c ON c.client_id = p.client_id
WHERE c.email = 'client@example.test' AND p.title = 'Analytics dashboard';
