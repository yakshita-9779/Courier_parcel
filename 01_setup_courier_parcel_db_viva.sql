-- STEP 1 of 2: run this whole file once, on a server that has no courier_parcel_db_viva_viva yet.
-- To start again from scratch, uncomment the next line. It ERASES that database.
-- DROP DATABASE IF EXISTS courier_parcel_db_viva;


-- ================= Phase 2: 13 tables and 7 triggers =================
-- Courier & Parcel Delivery Management System
-- Roll No. 2510993684 | Yakshita | Section G12
-- MySQL 8.0.16+ (CHECK constraints are enforced from 8.0.16)

CREATE DATABASE IF NOT EXISTS courier_parcel_db_viva;
USE courier_parcel_db_viva;

CREATE TABLE customer (
  customer_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  full_name VARCHAR(100) NOT NULL,
  phone_no VARCHAR(15) NOT NULL,
  email VARCHAR(120),
  house_no VARCHAR(30) NOT NULL,
  street VARCHAR(100) NOT NULL,
  city VARCHAR(60) NOT NULL,
  state VARCHAR(60) NOT NULL,
  pincode CHAR(6) NOT NULL,
  CONSTRAINT pk_customer PRIMARY KEY (customer_id),
  CONSTRAINT uq_customer_phone UNIQUE (phone_no),
  CONSTRAINT uq_customer_email UNIQUE (email),
  CONSTRAINT chk_customer_phone CHECK (phone_no REGEXP '^[0-9]{10,15}$'),
  CONSTRAINT chk_customer_pincode CHECK (pincode REGEXP '^[0-9]{6}$')
) ENGINE=InnoDB;

CREATE TABLE service_type (
  service_type_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  service_name VARCHAR(20) NOT NULL,
  base_rate DECIMAL(8,2) NOT NULL,
  expected_days TINYINT UNSIGNED NOT NULL,
  CONSTRAINT pk_service_type PRIMARY KEY (service_type_id),
  CONSTRAINT uq_service_name UNIQUE (service_name),
  CONSTRAINT chk_service_name CHECK (service_name IN ('Standard','Express','SameDay')),
  CONSTRAINT chk_service_rate CHECK (base_rate > 0)
) ENGINE=InnoDB;

CREATE TABLE branch (
  branch_code VARCHAR(10) NOT NULL,
  branch_name VARCHAR(100) NOT NULL,
  house_no VARCHAR(30) NOT NULL,
  street VARCHAR(100) NOT NULL,
  city VARCHAR(60) NOT NULL,
  state VARCHAR(60) NOT NULL,
  pincode CHAR(6) NOT NULL,
  branch_type VARCHAR(10) NOT NULL,
  CONSTRAINT pk_branch PRIMARY KEY (branch_code),
  CONSTRAINT chk_branch_pincode CHECK (pincode REGEXP '^[0-9]{6}$'),
  CONSTRAINT chk_branch_type CHECK (branch_type IN ('Origin','Transit','Delivery'))
) ENGINE=InnoDB;

CREATE TABLE branch_contact (
  branch_code VARCHAR(10) NOT NULL,
  contact_no VARCHAR(15) NOT NULL,
  CONSTRAINT pk_branch_contact PRIMARY KEY (branch_code, contact_no),
  CONSTRAINT fk_branch_contact_branch FOREIGN KEY (branch_code) REFERENCES branch (branch_code) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_branch_contact_no CHECK (contact_no REGEXP '^[0-9]{10,15}$')
) ENGINE=InnoDB;

CREATE TABLE employee (
  employee_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  full_name VARCHAR(100) NOT NULL,
  designation VARCHAR(10) NOT NULL,
  phone_no VARCHAR(15) NOT NULL,

  date_of_joining DATE NOT NULL,
  branch_code VARCHAR(10) NOT NULL,
  CONSTRAINT pk_employee PRIMARY KEY (employee_id),
  CONSTRAINT uq_employee_phone UNIQUE (phone_no),
  CONSTRAINT fk_employee_branch FOREIGN KEY (branch_code) REFERENCES branch (branch_code) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_employee_designation CHECK (designation IN ('Clerk','Courier','Manager','Sorter')),
  CONSTRAINT chk_employee_phone CHECK (phone_no REGEXP '^[0-9]{10,15}$')
) ENGINE=InnoDB;
CREATE TABLE vehicle (
  vehicle_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  registration_no VARCHAR(20) NOT NULL,
  vehicle_type VARCHAR(20) NOT NULL,
  capacity_kg DECIMAL(8,2) NOT NULL,
  branch_code VARCHAR(10) NOT NULL,
  CONSTRAINT pk_vehicle PRIMARY KEY (vehicle_id),
  CONSTRAINT uq_vehicle_registration UNIQUE (registration_no),
  CONSTRAINT fk_vehicle_branch FOREIGN KEY (branch_code) REFERENCES branch (branch_code) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_vehicle_capacity CHECK (capacity_kg > 0)
) ENGINE=InnoDB;

CREATE TABLE vehicle_maintenance (
  vehicle_id INT UNSIGNED NOT NULL,
  service_no INT UNSIGNED NOT NULL DEFAULT 0,
  service_date DATE NOT NULL,
  service_type VARCHAR(40) NOT NULL,
  cost DECIMAL(10,2) NOT NULL,
  next_due_date DATE GENERATED ALWAYS AS (service_date + INTERVAL 180 DAY) STORED,
  CONSTRAINT pk_vehicle_maintenance PRIMARY KEY (vehicle_id, service_no),
  CONSTRAINT fk_maintenance_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle (vehicle_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_maintenance_cost CHECK (cost >= 0)
) ENGINE=InnoDB;

CREATE TABLE route (
  route_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  from_branch VARCHAR(10) NOT NULL,
  to_branch VARCHAR(10) NOT NULL,
  distance_km DECIMAL(7,2) NOT NULL,
  estimated_hours DECIMAL(6,2) GENERATED ALWAYS AS (ROUND(distance_km / 40, 2)) STORED,
  CONSTRAINT pk_route PRIMARY KEY (route_id),
  CONSTRAINT uq_route_pair UNIQUE (from_branch, to_branch),
  CONSTRAINT fk_route_from FOREIGN KEY (from_branch) REFERENCES branch (branch_code),
  CONSTRAINT fk_route_to FOREIGN KEY (to_branch) REFERENCES branch (branch_code),
  CONSTRAINT chk_route_distance CHECK (distance_km > 0),
  CONSTRAINT chk_route_pair CHECK (from_branch < to_branch)
) ENGINE=InnoDB;

CREATE TABLE trip (
  vehicle_id INT UNSIGNED NOT NULL,
  route_id INT UNSIGNED NOT NULL,
  trip_date DATE NOT NULL,
  departure_time TIME NOT NULL,
  CONSTRAINT pk_trip PRIMARY KEY (vehicle_id, route_id, trip_date, departure_time),
  CONSTRAINT fk_trip_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle (vehicle_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_trip_route FOREIGN KEY (route_id) REFERENCES route (route_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE parcel (
  parcel_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  sender_id INT UNSIGNED NOT NULL,
  receiver_id INT UNSIGNED NOT NULL,
  service_type_id INT UNSIGNED NOT NULL,
  courier_id INT UNSIGNED,
  assigned_date DATE,
  booking_date DATE NOT NULL DEFAULT (CURRENT_DATE),
  weight_kg DECIMAL(8,2) NOT NULL,

  dimensions VARCHAR(30),
  declared_value DECIMAL(12,2) NOT NULL DEFAULT 0,
  is_fragile TINYINT(1) NOT NULL DEFAULT 0,
  current_status VARCHAR(20) NOT NULL DEFAULT 'Booked',
  delivery_date DATE,
  CONSTRAINT pk_parcel PRIMARY KEY (parcel_id),
  CONSTRAINT fk_parcel_sender FOREIGN KEY (sender_id) REFERENCES customer (customer_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_parcel_receiver FOREIGN KEY (receiver_id) REFERENCES customer (customer_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_parcel_service FOREIGN KEY (service_type_id) REFERENCES service_type (service_type_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_parcel_courier FOREIGN KEY (courier_id) REFERENCES employee (employee_id),
  CONSTRAINT chk_parcel_weight CHECK (weight_kg > 0),
  CONSTRAINT chk_parcel_value CHECK (declared_value >= 0),
  CONSTRAINT chk_parcel_fragile CHECK (is_fragile IN (0, 1)),
  CONSTRAINT chk_parcel_status CHECK (current_status IN ('Booked','In-Transit','Out-for-Delivery','Delivered','Returned')),
  CONSTRAINT chk_parcel_courier_pair CHECK ((courier_id IS NULL) = (assigned_date IS NULL)),
  CONSTRAINT chk_parcel_courier_stage CHECK (current_status NOT IN ('Out-for-Delivery','Delivered') OR courier_id IS NOT NULL),
  CONSTRAINT chk_parcel_delivery_date CHECK ((current_status = 'Delivered' AND delivery_date IS NOT NULL) OR (current_status <> 'Delivered' AND delivery_date IS NULL))
) ENGINE=InnoDB;

CREATE TABLE tracking_event (
  parcel_id INT UNSIGNED NOT NULL,
  event_no INT UNSIGNED NOT NULL DEFAULT 0,
  branch_code VARCHAR(10) NOT NULL,
  scan_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  event_type VARCHAR(20) NOT NULL,
  remarks VARCHAR(255),
  pod_receiver_name VARCHAR(100),
  CONSTRAINT pk_tracking_event PRIMARY KEY (parcel_id, event_no),
  CONSTRAINT fk_event_parcel FOREIGN KEY (parcel_id) REFERENCES parcel (parcel_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_event_branch FOREIGN KEY (branch_code) REFERENCES branch (branch_code) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_event_type CHECK (event_type IN ('Booked','Arrived','Dispatched','Out-for-Delivery','Delivered')),
  CONSTRAINT chk_event_pod CHECK (event_type <> 'Delivered' OR pod_receiver_name IS NOT NULL)
) ENGINE=InnoDB;

CREATE TABLE payment (
  payment_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  parcel_id INT UNSIGNED NOT NULL,
  amount DECIMAL(10,2) NOT NULL,
  payment_mode VARCHAR(10) NOT NULL,
  payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  payment_status VARCHAR(10) NOT NULL DEFAULT 'Pending',
  CONSTRAINT pk_payment PRIMARY KEY (payment_id),
  CONSTRAINT uq_payment_parcel UNIQUE (parcel_id),
  CONSTRAINT fk_payment_parcel FOREIGN KEY (parcel_id) REFERENCES parcel (parcel_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_payment_amount CHECK (amount > 0),
  CONSTRAINT chk_payment_mode CHECK (payment_mode IN ('Cash','Card','UPI','COD')),
  CONSTRAINT chk_payment_status CHECK (payment_status IN ('Pending','Paid','Failed','Refunded'))
) ENGINE=InnoDB;

CREATE TABLE complaint (
  complaint_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id INT UNSIGNED NOT NULL,
  parcel_id INT UNSIGNED NOT NULL,
  employee_id INT UNSIGNED,
  complaint_date DATE NOT NULL DEFAULT (CURRENT_DATE),
  description VARCHAR(500) NOT NULL,
  status VARCHAR(12) NOT NULL DEFAULT 'Open',
  resolution_date DATE,
  resolution_notes VARCHAR(500),
  CONSTRAINT pk_complaint PRIMARY KEY (complaint_id),
  CONSTRAINT fk_complaint_customer FOREIGN KEY (customer_id) REFERENCES customer (customer_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_complaint_parcel FOREIGN KEY (parcel_id) REFERENCES parcel (parcel_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_complaint_employee FOREIGN KEY (employee_id) REFERENCES employee (employee_id),
  CONSTRAINT chk_complaint_status CHECK (status IN ('Open','In-Progress','Resolved')),
  CONSTRAINT chk_complaint_owner CHECK ((status = 'Open' AND employee_id IS NULL) OR (status <> 'Open' AND employee_id IS NOT NULL)),

  CONSTRAINT chk_complaint_resolved CHECK ((status = 'Resolved' AND resolution_date IS NOT NULL AND resolution_notes IS NOT NULL) OR (status <> 'Resolved' AND
      resolution_date IS NULL)),
  CONSTRAINT chk_complaint_dates CHECK (resolution_date IS NULL OR resolution_date >= complaint_date)
) ENGINE=InnoDB;

-- Triggers
DELIMITER $$

-- Numbers maintenance records per vehicle (weak entity partial key).
CREATE TRIGGER trg_maintenance_service_no BEFORE INSERT ON vehicle_maintenance
FOR EACH ROW
BEGIN
  IF NEW.service_no = 0 THEN
    SET NEW.service_no = (SELECT IFNULL(MAX(service_no), 0) + 1 FROM vehicle_maintenance WHERE vehicle_id = NEW.vehicle_id);
  END IF;
END$$
-- Rule 6: only an employee whose designation is 'Courier' may be assigned to a parcel.
CREATE TRIGGER trg_parcel_courier_ins BEFORE INSERT ON parcel
FOR EACH ROW
BEGIN
  IF NEW.courier_id IS NOT NULL AND (SELECT designation FROM employee WHERE employee_id = NEW.courier_id) <> 'Courier' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an employee with designation Courier can deliver a parcel (Rule 6)';
  END IF;
END$$

CREATE TRIGGER trg_parcel_courier_upd BEFORE UPDATE ON parcel
FOR EACH ROW
BEGIN
  IF NEW.courier_id IS NOT NULL AND (SELECT designation FROM employee WHERE employee_id = NEW.courier_id) <> 'Courier' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an employee with designation Courier can deliver a parcel (Rule 6)';
  END IF;
END$$

-- Numbers tracking events per parcel; Rule 16: Delivered needs a completed (Paid) payment.
-- The proof-of-delivery part of Rule 16 is the CHECK chk_event_pod.
CREATE TRIGGER trg_event_before_ins BEFORE INSERT ON tracking_event
FOR EACH ROW
BEGIN
  IF NEW.event_no = 0 THEN
    SET NEW.event_no = (SELECT IFNULL(MAX(event_no), 0) + 1 FROM tracking_event WHERE parcel_id = NEW.parcel_id);
  END IF;
  IF NEW.event_type = 'Delivered'
      AND NOT EXISTS (SELECT 1 FROM payment WHERE parcel_id = NEW.parcel_id AND payment_status = 'Paid') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Parcel cannot be Delivered before its payment is Paid (Rule 16)';
  END IF;
END$$

-- Rule 15: current_status (and delivery_date) follow the most recent tracking event.
CREATE TRIGGER trg_event_after_ins AFTER INSERT ON tracking_event
FOR EACH ROW
BEGIN
  UPDATE parcel
      SET current_status = CASE NEW.event_type
                             WHEN 'Booked'          THEN 'Booked'
                             WHEN 'Arrived'         THEN 'In-Transit'
                             WHEN 'Dispatched'      THEN 'In-Transit'
                             WHEN 'Out-for-Delivery' THEN 'Out-for-Delivery'
                             WHEN 'Delivered'       THEN 'Delivered'
                           END,
          delivery_date = CASE WHEN NEW.event_type = 'Delivered' THEN DATE(NEW.scan_time) ELSE NULL END
   WHERE parcel_id = NEW.parcel_id;
END$$

-- Rule 13: a customer may complain only about a parcel they sent or received.
CREATE TRIGGER trg_complaint_party BEFORE INSERT ON complaint

FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM parcel WHERE parcel_id = NEW.parcel_id AND NEW.customer_id IN (sender_id, receiver_id)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Complaint must come from the sender or receiver of the parcel (Rule 13)';
  END IF;
END$$

-- Derived attribute: resolution_date is stamped when the status becomes Resolved.
CREATE TRIGGER trg_complaint_resolution_date BEFORE UPDATE ON complaint
FOR EACH ROW
BEGIN
  IF NEW.status = 'Resolved' AND OLD.status <> 'Resolved' AND NEW.resolution_date IS NULL THEN
    SET NEW.resolution_date = CURRENT_DATE;
  END IF;
END$$

DELIMITER ;

-- ================= Phase 4: helper tables =================
  CREATE TABLE IF NOT EXISTS branch_revenue_report (
      report_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
      branch_code VARCHAR(10) NOT NULL,
      branch_name VARCHAR(100) NOT NULL,
      parcels_handled INT UNSIGNED NOT NULL,
      total_revenue DECIMAL(12,2) NOT NULL,
      generated_on DATE NOT NULL,
      CONSTRAINT fk_rev_branch FOREIGN KEY (branch_code)
          REFERENCES branch (branch_code) ON DELETE CASCADE ON UPDATE CASCADE
  ) ENGINE=InnoDB;

  CREATE TABLE IF NOT EXISTS maintenance_alert_log (
      alert_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
      vehicle_id INT UNSIGNED NOT NULL,
      registration_no VARCHAR(20) NOT NULL,
      last_service_date DATE NOT NULL,
      next_due_date DATE NOT NULL,
      alert_status VARCHAR(30) NOT NULL,
      logged_on DATE NOT NULL,
      CONSTRAINT fk_alert_vehicle FOREIGN KEY (vehicle_id)
          REFERENCES vehicle (vehicle_id) ON DELETE CASCADE ON UPDATE CASCADE
  ) ENGINE=InnoDB;

  CREATE TABLE IF NOT EXISTS payment_audit_log (
      audit_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
      payment_id INT UNSIGNED NOT NULL,
      parcel_id INT UNSIGNED NOT NULL,
      old_status VARCHAR(10) NOT NULL,
      new_status VARCHAR(10) NOT NULL,
      changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
      CONSTRAINT fk_audit_payment FOREIGN KEY (payment_id)
          REFERENCES payment (payment_id) ON DELETE CASCADE ON UPDATE CASCADE
  ) ENGINE=InnoDB;

-- ================= Phase 4: functions, procedures, cursors =================
DELIMITER $$

  CREATE FUNCTION fn_calculate_shipping_cost(
      p_service_type_id INT UNSIGNED,
      p_weight_kg DECIMAL(8,2),
      p_is_fragile TINYINT(1)
  )
  RETURNS DECIMAL(10,2)
  READS SQL DATA
  BEGIN
      DECLARE v_base_rate DECIMAL(8,2) DEFAULT NULL;
      DECLARE v_extra_weight DECIMAL(8,2) DEFAULT 0.00;
      DECLARE v_fragile_fee DECIMAL(8,2) DEFAULT 0.00;
      DECLARE v_total DECIMAL(10,2) DEFAULT 0.00;

       IF p_weight_kg IS NULL OR p_weight_kg <= 0 THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Parcel weight must be greater than 0 kg';
       END IF;

       IF p_is_fragile NOT IN (0, 1) THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Fragile flag must be 0 or 1';
       END IF;

       SELECT base_rate INTO v_base_rate
       FROM service_type
       WHERE service_type_id = p_service_type_id;

       IF v_base_rate IS NULL THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Invalid service_type_id supplied';
       END IF;

       IF p_weight_kg > 1.00 THEN
           SET v_extra_weight = (p_weight_kg - 1.00) * 45.00;
       END IF;

       IF p_is_fragile = 1 THEN
           SET v_fragile_fee = 75.00;
       END IF;

      SET v_total = ROUND(v_base_rate + v_extra_weight + v_fragile_fee, 2);
      RETURN v_total;
  END$$

  CREATE FUNCTION fn_is_courier_available(
      p_employee_id INT UNSIGNED
  )
  RETURNS TINYINT(1)
  READS SQL DATA
  BEGIN
      DECLARE v_designation VARCHAR(10) DEFAULT NULL;
      DECLARE v_active_load INT UNSIGNED DEFAULT 0;

       IF p_employee_id IS NULL THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Employee ID cannot be NULL';
       END IF;

       SELECT designation INTO v_designation
       FROM employee
       WHERE employee_id = p_employee_id;

       IF v_designation IS NULL THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Employee record not found';
       END IF;

       IF v_designation <> 'Courier' THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Employee does not hold Courier designation (Rule 6)';
       END IF;

       SELECT COUNT(*) INTO v_active_load
       FROM parcel
       WHERE courier_id = p_employee_id
         AND current_status = 'Out-for-Delivery';

      IF v_active_load < 5 THEN
          RETURN 1;
      ELSE
          RETURN 0;
      END IF;
  END$$

  CREATE PROCEDURE sp_book_parcel(
      IN p_sender_id INT UNSIGNED,
      IN p_receiver_id INT UNSIGNED,
      IN p_service_type_id INT UNSIGNED,
      IN p_origin_branch VARCHAR(10),
      IN p_weight_kg DECIMAL(8,2),
      IN p_dimensions VARCHAR(30),
      IN p_declared_value DECIMAL(12,2),
      IN p_is_fragile TINYINT(1),
      IN p_payment_mode VARCHAR(10),
      OUT p_parcel_id INT UNSIGNED,
      OUT p_amount DECIMAL(10,2),
      OUT p_message VARCHAR(255)
  )
  BEGIN
      DECLARE v_msg VARCHAR(255);
      DECLARE v_pay_status VARCHAR(10);

       DECLARE EXIT HANDLER FOR SQLEXCEPTION
       BEGIN
           GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
           ROLLBACK;
           SET p_parcel_id = NULL;
           SET p_amount = NULL;
           SET p_message = CONCAT('Booking Failed: ', v_msg);
       END;

       START TRANSACTION;

       IF p_sender_id = p_receiver_id THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Sender and receiver cannot be the same customer';
       END IF;

       IF NOT EXISTS (SELECT 1 FROM customer WHERE customer_id = p_sender_id) THEN
           SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sender customer_id does not exist';
       END IF;

       IF NOT EXISTS (SELECT 1 FROM customer WHERE customer_id = p_receiver_id) THEN
           SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Receiver customer_id does not exist';
       END IF;

       IF NOT EXISTS (SELECT 1 FROM branch WHERE branch_code = p_origin_branch) THEN
           SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid origin branch code';
       END IF;

       IF p_payment_mode NOT IN ('Cash', 'Card', 'UPI', 'COD') THEN
           SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid payment mode';
       END IF;

      -- Derive shipping charge via Function 1
      SET p_amount = fn_calculate_shipping_cost(p_service_type_id, p_weight_kg,
  p_is_fragile);

       -- Rule 12: COD stays Pending until delivery; prepaid modes are Paid immediately
       IF p_payment_mode = 'COD' THEN
           SET v_pay_status = 'Pending';
       -- >>> RESTORED: the Phase 4 PDF cuts off here. Compare with your original code. <<<
       ELSE
           SET v_pay_status = 'Paid';
       END IF;

       INSERT INTO parcel (sender_id, receiver_id, service_type_id, weight_kg,
                           dimensions, declared_value, is_fragile)
       VALUES (p_sender_id, p_receiver_id, p_service_type_id, p_weight_kg,
               p_dimensions, p_declared_value, p_is_fragile);
       SET p_parcel_id = LAST_INSERT_ID();

       INSERT INTO tracking_event (parcel_id, branch_code, event_type, remarks)
       VALUES (p_parcel_id, p_origin_branch, 'Booked', 'Booked at origin branch');

       INSERT INTO payment (parcel_id, amount, payment_mode, payment_status)
       VALUES (p_parcel_id, p_amount, p_payment_mode, v_pay_status);

       COMMIT;
       SET p_message = CONCAT('Parcel #', p_parcel_id,
                              ' booked successfully (Payment: ', v_pay_status, ')');
  END$$

  CREATE PROCEDURE sp_assign_courier_dispatch(
      IN p_parcel_id INT UNSIGNED,
      IN p_courier_id INT UNSIGNED,
      IN p_branch_code VARCHAR(10),
      OUT p_message VARCHAR(255)
  )
  BEGIN
      DECLARE v_status VARCHAR(20);
      DECLARE v_msg VARCHAR(255);

       DECLARE EXIT HANDLER FOR SQLEXCEPTION
       BEGIN
           GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
           ROLLBACK;
           SET p_message = CONCAT('Dispatch Failed: ', v_msg);
       END;

       START TRANSACTION;

       SELECT current_status INTO v_status
       FROM parcel
       WHERE parcel_id = p_parcel_id
       FOR UPDATE;

       IF v_status IS NULL THEN
           SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Parcel ID not found';
       END IF;

      IF v_status IN ('Delivered', 'Returned') THEN
          SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Cannot dispatch a parcel that is already Delivered or Returned';
      END IF;

      -- Validate courier role and workload via Function 2
      IF fn_is_courier_available(p_courier_id) = 0 THEN
          SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Selected courier has reached maximum active delivery limit (5)';
      END IF;

       -- Step 1: Assign courier and date (satisfies chk_parcel_courier_stage)
       UPDATE parcel
       SET courier_id = p_courier_id,
           assigned_date = CURDATE()
       WHERE parcel_id = p_parcel_id;

      -- Step 2: Insert Out-for-Delivery event (trg_event_after_ins updates parcel.current_status)
      INSERT INTO tracking_event (parcel_id, branch_code, event_type, remarks)
      VALUES (p_parcel_id, p_branch_code, 'Out-for-Delivery',
              CONCAT('Assigned to Courier ID ', p_courier_id, ' for final-mile delivery'));

      COMMIT;
      SET p_message = CONCAT('Parcel #', p_parcel_id, ' dispatched with Courier #',
  p_courier_id);
  END$$

  CREATE PROCEDURE sp_branch_revenue_report(
      OUT p_branches_processed INT,
      OUT p_network_revenue DECIMAL(14,2),
      OUT p_message VARCHAR(255)
  )
  BEGIN
      DECLARE v_bcode VARCHAR(10);
      DECLARE v_bname VARCHAR(100);
      DECLARE v_count INT UNSIGNED;
      DECLARE v_rev DECIMAL(12,2);
      DECLARE v_msg VARCHAR(255);
      DECLARE done INT DEFAULT 0;

       DECLARE cur_branches CURSOR FOR
           SELECT branch_code, branch_name
           FROM branch
           ORDER BY branch_code;

       DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

       DECLARE EXIT HANDLER FOR SQLEXCEPTION
       BEGIN
           GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
           ROLLBACK;
           SET p_branches_processed = -1;
           SET p_network_revenue = NULL;
           SET p_message = CONCAT('Report Failed: ', v_msg);
       END;

       SET p_branches_processed = 0;
       SET p_network_revenue = 0.00;

       START TRANSACTION;

       DELETE FROM branch_revenue_report WHERE generated_on = CURDATE();

       OPEN cur_branches;

       branch_loop: LOOP
           FETCH cur_branches INTO v_bcode, v_bname;
           IF done = 1 THEN
               LEAVE branch_loop;
           END IF;

            SELECT COUNT(DISTINCT te.parcel_id),
                   COALESCE(SUM(pay.amount), 0.00)
            INTO v_count, v_rev
            FROM tracking_event te
            LEFT JOIN payment pay
                   ON te.parcel_id = pay.parcel_id AND pay.payment_status = 'Paid'
            WHERE te.branch_code = v_bcode
              AND te.event_type = 'Booked';

            INSERT INTO branch_revenue_report (
                branch_code, branch_name, parcels_handled, total_revenue, generated_on
            ) VALUES (
                v_bcode, v_bname, v_count, v_rev, CURDATE()
       -- >>> RESTORED: the Phase 4 PDF cuts off here. Compare with your original code. <<<
            );

            SET p_branches_processed = p_branches_processed + 1;
            SET p_network_revenue = p_network_revenue + v_rev;
       END LOOP;

       CLOSE cur_branches;
       COMMIT;
       SET p_message = CONCAT('Revenue snapshot generated for ',
                              p_branches_processed, ' branch(es)');
  END$$

  CREATE PROCEDURE sp_flag_maintenance_due(
      IN p_days_ahead INT,
      OUT p_alerts_created INT,
      OUT p_message VARCHAR(255)
  )
  BEGIN
      DECLARE v_vid INT UNSIGNED;
      DECLARE v_reg VARCHAR(20);
      DECLARE v_last_date DATE;
      DECLARE v_due_date DATE;
      DECLARE v_status VARCHAR(30);
      DECLARE v_msg VARCHAR(255);
      DECLARE done INT DEFAULT 0;

       DECLARE cur_fleet CURSOR FOR
           SELECT v.vehicle_id, v.registration_no,
                  MAX(vm.service_date) AS last_service,
                  MAX(vm.next_due_date) AS next_due
           FROM vehicle v
           JOIN vehicle_maintenance vm ON v.vehicle_id = vm.vehicle_id
           GROUP BY v.vehicle_id, v.registration_no
           ORDER BY v.vehicle_id;

       DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

       DECLARE EXIT HANDLER FOR SQLEXCEPTION
       BEGIN
           GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
           ROLLBACK;
           SET p_alerts_created = -1;
           SET p_message = CONCAT('Fleet Scan Failed: ', v_msg);
       END;

       IF p_days_ahead IS NULL OR p_days_ahead < 0 THEN
           SIGNAL SQLSTATE '45000'
               SET MESSAGE_TEXT = 'Lookahead days must be zero or positive';
       END IF;

       SET p_alerts_created = 0;

       START TRANSACTION;

       DELETE FROM maintenance_alert_log WHERE logged_on = CURDATE();

       OPEN cur_fleet;

       fleet_loop: LOOP
           FETCH cur_fleet INTO v_vid, v_reg, v_last_date, v_due_date;
           IF done = 1 THEN
               LEAVE fleet_loop;
           END IF;

          IF v_due_date < CURDATE() THEN
              SET v_status = 'OVERDUE';
              INSERT INTO maintenance_alert_log (
                  vehicle_id, registration_no, last_service_date, next_due_date,
  alert_status, logged_on
       -- >>> RESTORED: the Phase 4 PDF cuts off here. Compare with your original code. <<<
              ) VALUES (
                  v_vid, v_reg, v_last_date, v_due_date, v_status, CURDATE()
              );
              SET p_alerts_created = p_alerts_created + 1;
          ELSEIF v_due_date <= CURDATE() + INTERVAL p_days_ahead DAY THEN
              SET v_status = 'DUE SOON';
              INSERT INTO maintenance_alert_log (
                  vehicle_id, registration_no, last_service_date, next_due_date,
                  alert_status, logged_on
              ) VALUES (
                  v_vid, v_reg, v_last_date, v_due_date, v_status, CURDATE()
              );
              SET p_alerts_created = p_alerts_created + 1;
          END IF;
       END LOOP;

       CLOSE cur_fleet;
       COMMIT;
       SET p_message = CONCAT(p_alerts_created,
           ' vehicle maintenance alert(s) logged (window: ', p_days_ahead, ' days)');
  END$$

DELIMITER ;

-- ================= Phase 4: triggers =================
DELIMITER $$

  CREATE TRIGGER trg_parcel_prevent_delivered_edit
  BEFORE UPDATE ON parcel
  FOR EACH ROW FOLLOWS trg_parcel_courier_upd
  BEGIN
      IF OLD.current_status IN ('Delivered', 'Returned') THEN
          IF NEW.weight_kg <> OLD.weight_kg
             OR NEW.service_type_id <> OLD.service_type_id
             OR NEW.sender_id <> OLD.sender_id
             OR NEW.receiver_id <> OLD.receiver_id
             OR NEW.is_fragile <> OLD.is_fragile THEN
              SIGNAL SQLSTATE '45000'
                  SET MESSAGE_TEXT = 'Core details of a Delivered or Returned parcel cannot be modified';
          END IF;
      END IF;
  END$$

  CREATE TRIGGER trg_payment_cod_audit_au
  AFTER UPDATE ON payment
  FOR EACH ROW
  BEGIN
      IF OLD.payment_status <> NEW.payment_status THEN
          -- Prevent reverting a Paid payment back to Pending
          IF OLD.payment_status = 'Paid' AND NEW.payment_status = 'Pending' THEN
               SIGNAL SQLSTATE '45000'
                   SET MESSAGE_TEXT = 'A Paid payment cannot be reverted to Pending';
          END IF;

          -- Record status transition in payment_audit_log
          INSERT INTO payment_audit_log (payment_id, parcel_id, old_status, new_status)
          VALUES (NEW.payment_id, NEW.parcel_id, OLD.payment_status, NEW.payment_status);
      END IF;
  END$$

DELIMITER ;

-- ---------------- Sample data (chosen to reproduce the Phase 4 outputs) ----------------
INSERT INTO customer (customer_id, full_name, phone_no, email, house_no, street, city, state, pincode) VALUES
 (1,'Aarav Mehta','9810000001','aarav@example.com','12','MG Road','New Delhi','Delhi','110001'),
 (2,'Priya Iyer','9820000002','priya@example.com','45','Link Road','Mumbai','Maharashtra','400053'),
 (3,'Ananya Verma','9880000003','ananya@example.com','7','4th Block','Bengaluru','Karnataka','560011');

INSERT INTO service_type (service_type_id, service_name, base_rate, expected_days) VALUES
 (1,'Standard',100.00,5), (2,'Express',200.00,2), (3,'SameDay',350.00,0);

INSERT INTO branch (branch_code, branch_name, house_no, street, city, state, pincode, branch_type) VALUES
 ('DEL01','Delhi Main Hub','1','Connaught Place','New Delhi','Delhi','110001','Origin'),
 ('BOM01','Mumbai Central Hub','2','Dr Ambedkar Road','Mumbai','Maharashtra','400008','Transit'),
 ('BLR01','Bengaluru South','3','Jayanagar Main Road','Bengaluru','Karnataka','560041','Delivery');

INSERT INTO branch_contact VALUES
 ('DEL01','01140000001'), ('BOM01','02240000002'), ('BLR01','08040000003');

INSERT INTO employee (employee_id, full_name, designation, phone_no, date_of_joining, branch_code) VALUES
 (1,'Neha Gupta','Clerk','9000000001','2023-04-10','DEL01'),
 (2,'Rohan Sharma','Courier','9000000002','2023-06-01','DEL01'),
 (3,'Suresh Rao','Manager','9000000003','2022-01-15','BLR01'),
 (4,'Vikram Nair','Courier','9000000004','2024-02-20','BOM01');

INSERT INTO vehicle (vehicle_id, registration_no, vehicle_type, capacity_kg, branch_code) VALUES
 (1,'DL01AB1234','Van',800,'DEL01'),
 (2,'MH02CD5678','Truck',2000,'BOM01'),
 (3,'KA05EF9012','Bike',40,'BLR01');

INSERT INTO vehicle_maintenance (vehicle_id, service_date, service_type, cost) VALUES
 (1,'2026-05-15','General service',3500.00),
 (2,'2026-06-25','Brake check',5200.00),
 (3,'2026-10-01','Oil change',600.00);

-- from_branch must sort before to_branch (chk_route_pair)
INSERT INTO route (route_id, from_branch, to_branch, distance_km) VALUES
 (1,'BOM01','DEL01',1400), (2,'BLR01','BOM01',980);

INSERT INTO trip VALUES (2,1,'2026-12-02','06:00:00');

-- Parcel 1: full journey, ends Delivered
INSERT INTO parcel (parcel_id, sender_id, receiver_id, service_type_id, booking_date, weight_kg, dimensions, declared_value, is_fragile)
VALUES (1,1,2,2,'2026-12-01',2.50,'30x20x20 cm',5000,1);
INSERT INTO payment (payment_id, parcel_id, amount, payment_mode, payment_status) VALUES (1,1,342.50,'UPI','Paid');
INSERT INTO tracking_event (parcel_id, branch_code, scan_time, event_type) VALUES
 (1,'DEL01','2026-12-01 10:00:00','Booked'),
 (1,'DEL01','2026-12-01 18:00:00','Dispatched'),
 (1,'BOM01','2026-12-03 07:00:00','Arrived');
UPDATE parcel SET courier_id = 4, assigned_date = '2026-12-03' WHERE parcel_id = 1;
INSERT INTO tracking_event (parcel_id, branch_code, scan_time, event_type, pod_receiver_name) VALUES
 (1,'BOM01','2026-12-03 09:00:00','Out-for-Delivery',NULL),
 (1,'BOM01','2026-12-03 13:00:00','Delivered','Priya Iyer');

-- Parcels 2 and 3: booked only
INSERT INTO parcel (parcel_id, sender_id, receiver_id, service_type_id, booking_date, weight_kg, dimensions, declared_value, is_fragile) VALUES
 (2,2,3,1,'2026-12-07',0.75,'20x15x5 cm',900,0),
 (3,3,1,3,'2026-12-08',1.20,'25x20x10 cm',2500,0);
INSERT INTO payment (payment_id, parcel_id, amount, payment_mode, payment_status) VALUES
 (2,2,100.00,'Cash','Paid'), (3,3,359.00,'Card','Paid');
INSERT INTO tracking_event (parcel_id, branch_code, event_type) VALUES
 (2,'BOM01','Booked'), (3,'BLR01','Booked');

INSERT INTO complaint (customer_id, parcel_id, description) VALUES (2,1,'Outer box was slightly dented');

-- ================= Check: expect 16 tables, 9 triggers, 6 routines =================
SELECT
 (SELECT COUNT(*) FROM information_schema.tables   WHERE table_schema   = 'courier_parcel_db_viva') AS tables_found,
 (SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema = 'courier_parcel_db_viva') AS triggers_found,
 (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema = 'courier_parcel_db_viva') AS routines_found;
