CREATE USER 'simon'@'localhost' IDENTIFIED BY 'simon';
GRANT ALL ON XYZ_Company_Project.* TO 'simon'@'localhost';
FLUSH PRIVILEGES;


create database XYZ_Company_Project;
show databases;
use XYZ_Company_Project;
-- 1
CREATE TABLE DEPARTMENT (
	departmentID INT PRIMARY KEY AUTO_INCREMENT,
	`name` VARCHAR(50) NOT NULL
); 

-- 2
CREATE TABLE PEOPLE (
	personID INT PRIMARY KEY AUTO_INCREMENT,
	lastname VARCHAR(50),
	firstname VARCHAR(50),
	age INT CHECK (age < 65),
	gender ENUM('Male', 'Female', 'Other') NOT NULL,
	addressline1 VARCHAR(255) NOT NULL,
	addressline2 VARCHAR(255),
	city VARCHAR(100) NOT NULL,
	state VARCHAR(100),
	zipcode VARCHAR(20) NOT NULL,
	status ENUM('retired', 'non-retired') DEFAULT 'non-retired'
);

DELIMITER $$

CREATE TRIGGER set_retired_status
BEFORE INSERT ON PEOPLE
FOR EACH ROW
BEGIN
    IF NEW.age >= 65 THEN
        SET NEW.status = 'retired';
    END IF;
END$$

DELIMITER ;

CREATE TABLE PHONE_NUMBER (
    personID INT NOT NULL,
    phoneNumber VARCHAR(55) NOT NULL,
    PRIMARY KEY (personID, phoneNumber),
    FOREIGN KEY (personID) REFERENCES PEOPLE(personID) ON DELETE CASCADE
);

-- 3
CREATE TABLE EMPLOYEE (
	employeeID INT PRIMARY KEY,
    `rank` VARCHAR(100) NOT NULL,
    `title` ENUM('CEO', 'Principal', 'Partner') NOT NULL,
    departmentID INT,
	FOREIGN KEY (employeeID) REFERENCES PEOPLE(personID) ON DELETE CASCADE,
	FOREIGN KEY (departmentID) REFERENCES DEPARTMENT(departmentID) ON DELETE SET NULL
);

CREATE TABLE SUPERVISION (
    superviseeID INT PRIMARY KEY,
    supervisorID INT NOT NULL,
    FOREIGN KEY (superviseeID) REFERENCES EMPLOYEE(employeeID) ON DELETE CASCADE,
    FOREIGN KEY (supervisorID) REFERENCES EMPLOYEE(employeeID) ON DELETE CASCADE
);


CREATE TABLE CUSTOMERS (
	customerID INT PRIMARY KEY,
	preferred_sales INT,
	FOREIGN KEY (preferred_sales) REFERENCES EMPLOYEE(employeeID) ON DELETE CASCADE,
	FOREIGN KEY (customerID) REFERENCES PEOPLE(personID) ON DELETE CASCADE
);

CREATE TABLE POTENTIAL_EMPLOYEES (
	potentialemployeeID INT PRIMARY KEY,
	FOREIGN KEY (potentialemployeeID) REFERENCES PEOPLE(personID) ON DELETE CASCADE
);

CREATE TABLE WORK_FOR (
    workForID INT PRIMARY KEY AUTO_INCREMENT,
    employeeID INT NOT NULL,
    departmentID INT NOT NULL,
    startTime DATETIME NOT NULL,
    endTime DATETIME,
    FOREIGN KEY (employeeID) REFERENCES EMPLOYEE(employeeID) ON DELETE CASCADE,
    FOREIGN KEY (departmentID) REFERENCES DEPARTMENT(departmentID) ON DELETE CASCADE
);

-- Trigger to make sure at any given time, employee can only be assigned to one department.
DELIMITER $$

CREATE TRIGGER prevent_shift_overlap
BEFORE INSERT ON WORK_FOR
FOR EACH ROW
BEGIN
    DECLARE overlap_count INT;

    SELECT COUNT(*) INTO overlap_count
    FROM WORK_FOR
    WHERE employeeID = NEW.employeeID
      AND (
          (NEW.endTime IS NULL AND endTime IS NULL) OR
          (NEW.endTime IS NULL AND endTime > NEW.startTime) OR
          (NEW.startTime < endTime AND (NEW.endTime IS NULL OR startTime < NEW.endTime))
      );

    IF overlap_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Employee already has an overlapping department assignment.';
    END IF;
END$$

DELIMITER ;


-- 4 
CREATE TABLE JOB_POSITION (
	jobID INT PRIMARY KEY AUTO_INCREMENT,
	departmentID INT NOT NULL,
	`description` TEXT NOT NULL,
	post_date DATE NOT NULL,
	FOREIGN KEY (departmentID) REFERENCES DEPARTMENT(departmentID) ON DELETE CASCADE
);

-- 5
CREATE TABLE APPLY (
    applicationID INT PRIMARY KEY AUTO_INCREMENT,
    applicantID INT NOT NULL,
    jobID INT NOT NULL,
    application_date DATE NOT NULL,
    status ENUM('Pending', 'Reviewed', 'Rejected', 'Accepted') DEFAULT 'Pending',
    FOREIGN KEY (jobID) REFERENCES JOB_POSITION(jobID),
    FOREIGN KEY (applicantID) REFERENCES PEOPLE(personID)
);

-- Trigger to make sure only Employee and Potential Employee can APPLY
DELIMITER $$

CREATE TRIGGER check_valid_applicant
BEFORE INSERT ON APPLY
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM EMPLOYEE WHERE employeeID = NEW.applicantID)
       AND NOT EXISTS (SELECT 1 FROM POTENTIAL_EMPLOYEES WHERE potentialemployeeID = NEW.applicantID) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Only employees or potential employees can apply.';
    END IF;
END $$

DELIMITER ;

-- 6 & 7
CREATE TABLE INTERVIEW (
    interviewID INT PRIMARY KEY AUTO_INCREMENT,
    applicationID INT NOT NULL,
    intervieweeID INT NOT NULL, 
    interviewerID INT NOT NULL,
    jobID INT NOT NULL,
    round INT NOT NULL CHECK (round BETWEEN 1 AND 5),
    interview_time DATETIME NOT NULL,
    grade INT NOT NULL CHECK (grade BETWEEN 0 AND 100),
    
    FOREIGN KEY (applicationID) REFERENCES APPLY(applicationID),
    FOREIGN KEY (intervieweeID) REFERENCES PEOPLE(personID),
    FOREIGN KEY (interviewerID) REFERENCES EMPLOYEE(employeeID),
    FOREIGN KEY (jobID) REFERENCES JOB_POSITION(jobID)
);

-- Trigger to update status to 'Accepted' and move candidate to employee table if pass.
DELIMITER $$

CREATE TRIGGER check_candidate_selection
AFTER INSERT ON INTERVIEW
FOR EACH ROW
BEGIN
    DECLARE pass_count INT DEFAULT 0;
    DECLARE avg_grade FLOAT DEFAULT 0;
    DECLARE applicant_id INT;

    -- Get the applicant ID from the APPLY table
    SELECT applicantID INTO applicant_id
    FROM APPLY
    WHERE applicationID = NEW.applicationID;

    -- Count interviews with grade > 60
    SELECT COUNT(*) INTO pass_count
    FROM INTERVIEW
    WHERE applicationID = NEW.applicationID AND grade > 60;

    -- Compute average grade
    SELECT AVG(grade) INTO avg_grade
    FROM INTERVIEW
    WHERE applicationID = NEW.applicationID;

    -- If the candidate passes
    IF pass_count >= 5 AND avg_grade > 70 THEN
        -- Update their application status
        UPDATE APPLY
        SET status = 'Accepted'
        WHERE applicationID = NEW.applicationID;

        -- Check if the applicant is a potential employee
        IF EXISTS (SELECT 1 FROM POTENTIAL_EMPLOYEES WHERE potentialemployeeID = applicant_id) THEN
            -- Insert into EMPLOYEE table (no supervisorID)
            INSERT INTO EMPLOYEE (employeeID, `rank`, `title`, departmentID)
            VALUES (
                applicant_id,
                'Fresher',
                'Partner',
                NULL
            );

            -- Remove from POTENTIAL_EMPLOYEES
            DELETE FROM POTENTIAL_EMPLOYEES
            WHERE potentialemployeeID = applicant_id;
        END IF;
    END IF;
END$$

DELIMITER ;



-- 8  
CREATE TABLE PRODUCT (
    productID INT PRIMARY KEY AUTO_INCREMENT,
    productType VARCHAR(55) NOT NULL,
    size VARCHAR(20) NOT NULL,
    listPrice DECIMAL(10, 2) NOT NULL,
    weight DECIMAL(8, 3) NOT NULL,
    style VARCHAR(50) NOT NULL,
    departmentID INT,
    FOREIGN KEY (departmentID) REFERENCES DEPARTMENT(departmentID) ON DELETE CASCADE
);

-- 9
CREATE TABLE MARKETING_SITES (
    siteID INT PRIMARY KEY AUTO_INCREMENT,
    siteName VARCHAR(100) NOT NULL,
    siteLocation VARCHAR(100) NOT NULL
);

CREATE TABLE WORK_AT (
    employeeID INT NOT NULL,
    siteID INT NOT NULL, 
    PRIMARY KEY (employeeID, siteID),
    FOREIGN KEY (employeeID) REFERENCES EMPLOYEE(employeeID) ON DELETE CASCADE,
    FOREIGN KEY (siteID) REFERENCES MARKETING_SITES(siteID) ON DELETE CASCADE
); 

-- 10
CREATE TABLE SALE_HISTORY (
    saleID INT PRIMARY KEY AUTO_INCREMENT,
    salesmen INT NOT NULL,
    customerID INT NOT NULL,
    productID INT NOT NULL,
    siteID INT NOT NULL,
    sale_time DATETIME NOT NULL,
    FOREIGN KEY (salesmen) REFERENCES EMPLOYEE(employeeID) ON DELETE CASCADE,
    FOREIGN KEY (customerID) REFERENCES CUSTOMERS(customerID) ON DELETE CASCADE,
    FOREIGN KEY (productID) REFERENCES PRODUCT(productID) ON DELETE CASCADE,
    FOREIGN KEY (siteID) REFERENCES MARKETING_SITES(siteID) ON DELETE CASCADE
);


-- 11
CREATE TABLE VENDOR (
    vendorID INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    address VARCHAR(255) NOT NULL,
    accountNumber VARCHAR(50) NOT NULL UNIQUE,
    creditRating INT CHECK (creditRating BETWEEN 1 AND 10),
    purchasingWebServiceURL VARCHAR(255)
);

-- 12
CREATE TABLE PART_TYPE (
    partTypeID INT PRIMARY KEY AUTO_INCREMENT,
    partName VARCHAR(100) NOT NULL
);

CREATE TABLE SUPPLY (
    vendorID INT NOT NULL,
    partTypeID INT NOT NULL,
    unitPrice DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (vendorID, partTypeID),
    FOREIGN KEY (vendorID) REFERENCES VENDOR(vendorID) ON DELETE CASCADE,
    FOREIGN KEY (partTypeID) REFERENCES PART_TYPE(partTypeID) ON DELETE CASCADE
);

CREATE TABLE PRODUCT_PART (
    productID INT NOT NULL,
    partTypeID INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (productID, partTypeID),
    FOREIGN KEY (productID) REFERENCES PRODUCT(productID) ON DELETE CASCADE,
    FOREIGN KEY (partTypeID) REFERENCES PART_TYPE(partTypeID) ON DELETE CASCADE
);

DELIMITER $$

CREATE TRIGGER validate_part_supply
BEFORE INSERT ON PRODUCT_PART
FOR EACH ROW
BEGIN
    DECLARE is_supplied INT;

    SELECT COUNT(*) INTO is_supplied
    FROM SUPPLY
    WHERE partTypeID = NEW.partTypeID;

    IF is_supplied = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'This part type is not supplied by any vendor.';
    END IF;
END $$

DELIMITER ;

-- 13
CREATE TABLE EMPLOYEE_SALARY (
    employeeID INT NOT NULL,
    transactionNumber VARCHAR(50) NOT NULL,
    payDate DATE NOT NULL,
    amount DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (employeeID, transactionNumber),
    FOREIGN KEY (employeeID) REFERENCES EMPLOYEE(employeeID) ON DELETE CASCADE
);

-- Each department must have one working employee 
DELIMITER $$
CREATE TRIGGER enforce_department_staff
AFTER DELETE ON WORK_FOR
FOR EACH ROW
BEGIN
    DECLARE remaining_staff INT;

    SELECT COUNT(*) INTO remaining_staff
    FROM WORK_FOR
    WHERE departmentID = OLD.departmentID
      AND (endTime IS NULL OR endTime > NOW());

    IF remaining_staff = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot remove last employee from the department.';
    END IF;
END$$

DELIMITER ;

-- An employee cannot be their own supervisor 
DELIMITER $$

CREATE TRIGGER no_self_supervision
BEFORE INSERT ON SUPERVISION
FOR EACH ROW
BEGIN
    IF NEW.superviseeID = NEW.supervisorID THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'An employee cannot supervise themselves.';
    END IF;
END$$

DELIMITER ;


-- Each person must have at least one phone number
DELIMITER $$

CREATE TRIGGER prevent_no_phone
BEFORE DELETE ON PHONE_NUMBER
FOR EACH ROW
BEGIN
    DECLARE remaining INT;

    SELECT COUNT(*) INTO remaining
    FROM PHONE_NUMBER
    WHERE personID = OLD.personID AND phoneNumber != OLD.phoneNumber;

    IF remaining = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Each person must have at least one phone number.';
    END IF;
END$$

DELIMITER ;

-- One person cannot apply for the same job twice 
DELIMITER $$

CREATE TRIGGER prevent_duplicate_application
BEFORE INSERT ON APPLY
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1 FROM APPLY
        WHERE applicantID = NEW.applicantID AND jobID = NEW.jobID
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Applicant has already applied for this job.';
    END IF;
END$$

DELIMITER ;


-- All products must belong to a department 
DELIMITER $$

CREATE TRIGGER prevent_orphaned_product_sale
BEFORE INSERT ON SALE_HISTORY
FOR EACH ROW
BEGIN
    DECLARE deptCheck INT;

    SELECT COUNT(*) INTO deptCheck
    FROM PRODUCT
    WHERE productID = NEW.productID AND departmentID IS NOT NULL;

    IF deptCheck = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot sell a product not assigned to a department.';
    END IF;
END$$

DELIMITER ;

CREATE VIEW View1 AS
SELECT 
    e.employeeID,
    p.firstname,
    p.lastname,
    ROUND(AVG(s.amount), 2) AS avg_monthly_salary
FROM EMPLOYEE e
JOIN PEOPLE p ON e.employeeID = p.personID
JOIN EMPLOYEE_SALARY s ON e.employeeID = s.employeeID
GROUP BY e.employeeID, p.firstname, p.lastname;


CREATE VIEW View2 AS
SELECT 
    intervieweeID,
    jobID,
    COUNT(*) AS passed_rounds
FROM INTERVIEW
WHERE grade > 60
GROUP BY intervieweeID, jobID;

CREATE VIEW View3 AS
SELECT 
    p.productType,
    COUNT(sh.productID) AS items_sold
FROM SALE_HISTORY sh
JOIN PRODUCT p ON sh.productID = p.productID
GROUP BY p.productType;


CREATE VIEW View4 AS
SELECT 
    pp.productID,
    SUM(pp.quantity * s.unitPrice) AS total_part_cost
FROM PRODUCT_PART pp
JOIN (
    SELECT partTypeID, MIN(unitPrice) AS unitPrice
    FROM SUPPLY
    GROUP BY partTypeID
) s ON pp.partTypeID = s.partTypeID
GROUP BY pp.productID;

INSERT INTO DEPARTMENT (departmentID, name) VALUES
(1, 'Engineering'),
(2, 'Marketing'),
(3, 'HR'),
(4, 'Sales');

INSERT INTO PEOPLE (personID, lastname, firstname, age, gender, addressline1, addressline2, city, state, zipcode, status) VALUES
(1, 'Cole', 'Hellen', 30, 'Female', '123 Main St', '', 'Dallas', 'TX', '75001', 'non-retired'),
(2, 'Smith', 'John', 45, 'Male', '456 Oak Ave', '', 'Plano', 'TX', '75002', 'non-retired'),
(3, 'Lee', 'Anna', 25, 'Female', '789 Pine Rd', '', 'Frisco', 'TX', '75003', 'non-retired'),
(4, 'Brown', 'James', 50, 'Male', '321 Cedar Ln', '', 'Allen', 'TX', '75004', 'non-retired'),
(5, 'Nguyen', 'Linh', 22, 'Other', '159 Maple Blvd', '', 'Irving', 'TX', '75005', 'non-retired');

INSERT INTO PHONE_NUMBER (personID, phoneNumber) VALUES
(1, '214-555-1234'),
(2, '469-555-5678'),
(3, '972-555-2468'),
(4, '214-555-1357'),
(5, '469-555-9753');

INSERT INTO EMPLOYEE (employeeID, `rank`, title, departmentID) VALUES
(2, 'Senior', 'Principal', 1),
(3, 'Junior', 'Partner', 2),
(4, 'Senior', 'CEO', 1);

INSERT INTO SUPERVISION (superviseeID, supervisorID) VALUES
(3, 2),
(4, 2);

INSERT INTO CUSTOMERS (customerID, preferred_sales) VALUES
(5, 2);

INSERT INTO POTENTIAL_EMPLOYEES (potentialemployeeID) VALUES
(1);

INSERT INTO WORK_FOR (workForID, employeeID, departmentID, startTime, endTime) VALUES
(1, 2, 1, '2024-04-20 00:15:28', NULL),
(2, 3, 2, '2024-10-02 00:15:28', NULL),
(3, 4, 1, '2025-01-10 00:15:28', NULL);

INSERT INTO JOB_POSITION (jobID, departmentID, description, post_date) VALUES
(11111, 1, 'Software Developer Role', '2024-10-01'),
(22222, 2, 'Marketing Intern', '2024-10-15');

INSERT INTO APPLY (applicationID, applicantID, jobID, application_date, status) VALUES
(1, 1, 11111, '2024-10-05', 'Pending');

INSERT INTO INTERVIEW (interviewID, applicationID, intervieweeID, interviewerID, jobID, round, interview_time, grade) VALUES
(1, 1, 1, 2, 11111, 1, '2024-10-10 10:00:00', 75),
(2, 1, 1, 3, 11111, 2, '2024-10-11 14:00:00', 80),
(3, 1, 1, 4, 11111, 3, '2024-10-12 09:00:00', 85),
(4, 1, 1, 2, 11111, 4, '2024-10-13 11:00:00', 90),
(5, 1, 1, 3, 11111, 5, '2024-10-14 15:00:00', 95);

INSERT INTO PRODUCT (productID, productType, size, listPrice, weight, style, departmentID) VALUES
(1, 'Laptop', '15-inch', 999.99, 2.5, 'Modern', 1),
(2, 'Smartphone', '6-inch', 599.99, 0.3, 'Sleek', 1);

INSERT INTO MARKETING_SITES (siteID, siteName, siteLocation) VALUES
(1, 'Online Store', 'Remote'),
(2, 'Retail Outlet', 'Dallas');

INSERT INTO WORK_AT (employeeID, siteID) VALUES
(2, 1),
(3, 2);

INSERT INTO SALE_HISTORY (saleID, salesmen, customerID, productID, siteID, sale_time) VALUES
(1, 2, 5, 1, 1, '2025-04-10 00:15:28'),
(2, 3, 5, 2, 2, '2025-04-15 00:15:28');

INSERT INTO VENDOR (vendorID, name, address, accountNumber, creditRating, purchasingWebServiceURL) VALUES
(1, 'TechParts Co.', '123 Vendor St', 'AC123', 9, 'http://vendor1.com'),
(2, 'MobileSupplies Inc.', '456 Supply Rd', 'AC456', 8, 'http://vendor2.com');

INSERT INTO PART_TYPE (partTypeID, partName) VALUES
(1, 'Screen'),
(2, 'Battery'),
(3, 'Keyboard');

INSERT INTO SUPPLY (vendorID, partTypeID, unitPrice) VALUES
(1, 1, 45.5),
(1, 2, 20.75),
(2, 1, 47.0),
(2, 3, 30.0);

INSERT INTO PRODUCT_PART (productID, partTypeID, quantity) VALUES
(1, 1, 1),
(1, 2, 1),
(2, 1, 1),
(2, 3, 1);

INSERT INTO EMPLOYEE_SALARY (employeeID, transactionNumber, payDate, amount) VALUES
(2, 'TXN001', '2024-09-30 00:00:00', 7000.0),
(2, 'TXN002', '2024-10-31 00:00:00', 7100.0),
(3, 'TXN003', '2024-10-31 00:00:00', 4500.0),
(4, 'TXN004', '2024-10-31 00:00:00', 8500.0);

INSERT INTO PEOPLE (personID, lastname, firstname, age, gender, addressline1, addressline2, city, state, zipcode, status) VALUES
(7, 'Davis', 'Colin', 21, 'Other', '407 Teresa Lane Apt. 849', '', 'Barbaraland', 'TN', '30372', 'non-retired'),
(8, 'Reid', 'Amanda', 37, 'Male', '76483 Cameron Trail', '', 'East Lydiamouth', 'KY', '09176', 'non-retired'),
(9, 'Mcgee', 'Amber', 34, 'Male', '653 William Course Apt. 122', '', 'Carlsonfurt', 'PA', '61849', 'non-retired'),
(10, 'Gill', 'William', 26, 'Other', '489 Eric Track', '', 'New Stephanie', 'AL', '79005', 'non-retired'),
(11, 'Anderson', 'Thomas', 54, 'Male', '8963 Jennifer Locks', '', 'Samuelhaven', 'DE', '32994', 'non-retired'),
(12, 'Zimmerman', 'Brian', 57, 'Female', '51834 Lewis Curve', '', 'Sanchezfort', 'MT', '25458', 'non-retired'),
(13, 'Chandler', 'Lauren', 22, 'Male', '33872 White Mountain', '', 'Port Sandra', 'OH', '13334', 'non-retired'),
(14, 'Barrera', 'Franklin', 25, 'Male', '4746 Moore Hill', '', 'North Beth', 'AR', '98539', 'non-retired'),
(15, 'Powell', 'Shelly', 34, 'Other', '909 Robert Prairie', '', 'Sarahborough', 'VT', '41681', 'non-retired');

INSERT INTO PHONE_NUMBER (personID, phoneNumber) VALUES
(6, '001-402-654-2351'),
(7, '001-413-164-7525x53419'),
(8, '953.767.2423'),
(9, '480.184.5146x27048'),
(10, '701-543-0391x17182'),
(11, '150.983.9301'),
(12, '165-667-0106'),
(13, '8013267736'),
(14, '009-788-2081x21913'),
(15, '462.475.1079');

INSERT INTO EMPLOYEE (employeeID, `rank`, title, departmentID) VALUES
(6, 'Junior', 'Partner', 1),
(7, 'Mid', 'Principal', 2),
(8, 'Senior', 'Partner', 1),
(9, 'Junior', 'Partner', 3),
(10, 'Mid', 'Principal', 4);

INSERT INTO SUPERVISION (superviseeID, supervisorID) VALUES
(6, 2),
(7, 2),
(8, 6),
(9, 3),
(10, 4);

INSERT INTO POTENTIAL_EMPLOYEES (potentialemployeeID) VALUES
(11), 
(12), 
(13), 
(14), 
(15);

INSERT INTO CUSTOMERS (customerID, preferred_sales) VALUES
(6, 3), 
(7, 4), 
(8, 2), 
(9, 3), 
(10, 2);

INSERT INTO WORK_FOR (workForID, employeeID, departmentID, startTime, endTime) VALUES
(4, 6, 1, '2024-10-10 08:00:00', NULL),
(5, 7, 2, '2024-10-11 08:00:00', NULL),
(6, 8, 3, '2024-10-12 08:00:00', NULL),
(7, 9, 4, '2024-10-13 08:00:00', NULL),
(8, 10, 1, '2024-10-14 08:00:00', NULL);

INSERT INTO JOB_POSITION (jobID, departmentID, description, post_date) VALUES
(33333, 1, 'Role 0', '2024-11-10'),
(33334, 2, 'Role 1', '2024-11-11'),
(33335, 3, 'Role 2', '2024-11-12');

INSERT INTO JOB_POSITION (jobID, departmentID, description, post_date) VALUES
(2422, 1, 'Role 0', '2011-01-10'),
(2349, 2, 'Role 1', '2011-01-11');

INSERT INTO APPLY (applicationID, applicantID, jobID, application_date, status) VALUES
(2, 11, 33333, '2024-11-15', 'Pending'),
(3, 12, 33334, '2024-11-15', 'Pending'),
(4, 13, 33335, '2024-11-15', 'Pending'),
(5, 14, 33333, '2024-11-15', 'Pending'),
(6, 15, 33334, '2024-11-15', 'Pending');

INSERT INTO INTERVIEW (interviewID, applicationID, intervieweeID, interviewerID, jobID, round, interview_time, grade) VALUES
(6, 2, 11, 6, 33333, 1, '2024-11-16 10:00:00', 60),
(7, 2, 11, 7, 33334, 2, '2024-11-16 10:00:00', 61),
(8, 2, 11, 8, 33335, 3, '2024-11-16 10:00:00', 62),
(9, 3, 12, 9, 33333, 1, '2024-11-17 10:00:00', 63),
(10, 3, 12, 10, 33334, 2, '2024-11-17 10:00:00', 64),
(11, 3, 12, 6, 33335, 3, '2024-11-17 10:00:00', 65),
(12, 4, 13, 7, 33333, 1, '2024-11-18 10:00:00', 66),
(13, 4, 13, 8, 33334, 2, '2024-11-18 10:00:00', 67),
(14, 4, 13, 9, 33335, 3, '2024-11-18 10:00:00', 68);

INSERT INTO PRODUCT (productID, productType, size, listPrice, weight, style, departmentID) VALUES
(3, 'Gadget0', 'M', 499.99, 0.5, 'Style0', 1),
(4, 'Gadget1', 'M', 509.99, 0.7, 'Style1', 2),
(5, 'Gadget2', 'M', 519.99, 0.9, 'Style2', 3),
(6, 'Gadget3', 'M', 529.99, 1.1, 'Style3', 4),
(7, 'Gadget4', 'M', 539.99, 1.3, 'Style4', 1);
 
INSERT INTO MARKETING_SITES (siteID, siteName, siteLocation) VALUES
(3, 'Site0', 'City0'),
(4, 'Site1', 'City1'),
(5, 'Site2', 'City2');
 
INSERT INTO WORK_AT (employeeID, siteID) VALUES
(6, 1),
(7, 2),
(8, 3),
(9, 1),
(10, 2);
 
INSERT INTO SALE_HISTORY (saleID, salesmen, customerID, productID, siteID, sale_time) VALUES
(3, 6, 6, 3, 3, '2025-05-10 12:00:00'),
(4, 7, 7, 4, 4, '2025-05-11 12:00:00'),
(5, 8, 8, 5, 5, '2025-05-12 12:00:00'),
(6, 9, 9, 6, 3, '2025-05-13 12:00:00'),
(7, 10, 10, 7, 4, '2025-05-14 12:00:00');
 
INSERT INTO VENDOR (vendorID, name, address, accountNumber, creditRating, purchasingWebServiceURL) VALUES
(3, 'Vendor0', 'Address 0', 'AC100', 10, 'http://vendor0.com'),
(4, 'Vendor1', 'Address 1', 'AC101', 6, 'http://vendor1.com');

INSERT INTO PART_TYPE (partTypeID, partName) VALUES
(4, 'Part0'),
(5, 'Part1'),
(6, 'Part2');
 
INSERT INTO SUPPLY (vendorID, partTypeID, unitPrice) VALUES
(3, 4, 20),
(4, 5, 25),
(3, 6, 30),
(4, 4, 35),
(3, 5, 40);
 
INSERT INTO PRODUCT_PART (productID, partTypeID, quantity) VALUES
(3, 4, 1),
(4, 5, 2),
(5, 6, 3),
(6, 4, 1),
(7, 5, 2);

INSERT INTO MARKETING_SITES (siteID, siteName, siteLocation) VALUES
(10, 'North Dallas Outlet', 'Dallas'),
(11, 'Online Exclusive', 'Remote'),
(12, 'Spring Market', 'Austin');
 
INSERT INTO SALE_HISTORY (saleID, salesmen, customerID, productID, siteID, sale_time) VALUES 
(100, 2, 5, 1, 10, '2011-03-15 10:00:00'),
(101, 3, 5, 2, 11, '2011-04-01 12:00:00');

INSERT INTO EMPLOYEE_SALARY (employeeID, transactionNumber, payDate, amount) VALUES
(6, 'TXN005', '2025-04-30', 5000),
(7, 'TXN006', '2025-04-30', 5300),
(8, 'TXN007', '2025-04-30', 5600),
(9, 'TXN008', '2025-04-30', 5900),
(10, 'TXN009', '2025-04-30', 6200);

select * from information_schema.tables where table_schema = 'XYZ_Company_Project' order by create_time asc;
select distinct table_name, create_time from information_schema.tables where table_schema = 'XYZ_Company_Project' order by create_time asc;
select * from information_schema.columns where table_schema = 'XYZ_Company_Project' order by table_name, column_name asc;
select * from information_schema.triggers where trigger_schema = 'XYZ_Company_Project';
select * from information_schema.TABLE_CONSTRAINTS where table_schema = 'XYZ_Company_Project' order by table_name asc;

-- Part E:
-- 1
SELECT DISTINCT
    e.employeeID,
    p.firstname,
    p.lastname
FROM INTERVIEW i
JOIN PEOPLE p_interviewee ON i.intervieweeID = p_interviewee.personID
JOIN EMPLOYEE e ON i.interviewerID = e.employeeID
JOIN PEOPLE p ON e.employeeID = p.personID
WHERE p_interviewee.firstname = 'Hellen'
  AND p_interviewee.lastname = 'Cole'
  AND i.jobID = 11111;
  
-- 2
SELECT jobPost.jobID
FROM JOB_POSITION jobPost
JOIN DEPARTMENT d ON jobPost.departmentID = d.departmentID
WHERE d.name = 'Marketing'
  AND jobPost.post_date BETWEEN '2011-01-01' AND '2011-12-31';
  
-- 3
SELECT e.employeeID, p.firstname, p.lastname
FROM EMPLOYEE e
JOIN PEOPLE p ON e.employeeID = p.personID
WHERE e.employeeID NOT IN (
    SELECT supervisorID FROM SUPERVISION
);

-- 4
SELECT ms.siteID, ms.siteLocation
FROM MARKETING_SITES ms
WHERE ms.siteID NOT IN (
    SELECT DISTINCT siteID
    FROM SALE_HISTORY
    WHERE sale_time BETWEEN '2011-03-01' AND '2011-03-31'
);

-- 5
SELECT jp.jobID, jp.description
FROM JOB_POSITION jp
LEFT JOIN APPLY a ON jp.jobID = a.jobID 
                   AND a.status = 'Accepted'
                   AND a.application_date <= DATE_ADD(jp.post_date, INTERVAL 1 MONTH)
WHERE a.applicationID IS NULL;

-- 6) Salesmen who sold all product types priced above $200 (CHECK)
SELECT e.employeeID, p.firstname, p.lastname
FROM EMPLOYEE e
JOIN PEOPLE p ON e.employeeID = p.personID
WHERE NOT EXISTS (
    SELECT DISTINCT productType FROM PRODUCT
    WHERE listPrice > 200
    EXCEPT
    SELECT DISTINCT pr.productType
    FROM SALE_HISTORY sh
    JOIN PRODUCT pr ON sh.productID = pr.productID
    WHERE sh.salesmen = e.employeeID
);

-- 7) Departments with no job posts during 1/1/2011 and 2/1/2011
SELECT d.departmentID, d.name
FROM DEPARTMENT d
WHERE d.departmentID NOT IN (
    SELECT departmentID FROM JOB_POSITION
    WHERE post_date BETWEEN '2011-01-01' AND '2011-02-01'
);

-- 8) Existing employees who applied for job '12345'
SELECT e.employeeID, p.firstname, p.lastname, e.departmentID
FROM APPLY a
JOIN EMPLOYEE e ON a.applicantID = e.employeeID
JOIN PEOPLE p ON e.employeeID = p.personID
WHERE a.jobID = 12345;

-- 9) Best selling product type (most sold items)
SELECT p.productType, COUNT(*) AS total_sold
FROM SALE_HISTORY sh
JOIN PRODUCT p ON sh.productID = p.productID
GROUP BY p.productType
ORDER BY total_sold DESC
LIMIT 1;

-- 10) Product type with highest net profit (sales - part cost)
SELECT p.productType,
       SUM(p.listPrice) - SUM(pp.quantity * s.unitPrice) AS net_profit
FROM SALE_HISTORY sh
JOIN PRODUCT p ON sh.productID = p.productID
JOIN PRODUCT_PART pp ON p.productID = pp.productID
JOIN (
    SELECT partTypeID, MIN(unitPrice) AS unitPrice
    FROM SUPPLY
    GROUP BY partTypeID
) s ON pp.partTypeID = s.partTypeID
GROUP BY p.productType
ORDER BY net_profit DESC
LIMIT 1;

-- 11) Employees who have worked in all departments
SELECT e.employeeID, p.firstname, p.lastname
FROM EMPLOYEE e
JOIN PEOPLE p ON e.employeeID = p.personID
WHERE NOT EXISTS (
    SELECT departmentID FROM DEPARTMENT
    EXCEPT
    SELECT departmentID FROM WORK_FOR wf
    WHERE wf.employeeID = e.employeeID
);

-- 12) Name and email (assume phoneNumber = email) of interviewees who were selected
SELECT DISTINCT p.personID, p.firstname, p.lastname, pn.phoneNumber AS email
FROM APPLY a
JOIN PEOPLE p ON a.applicantID = p.personID
JOIN PHONE_NUMBER pn ON p.personID = pn.personID
WHERE a.status = 'Accepted';

-- 13) Interviewee name, phone, email for all jobs they were selected for
SELECT DISTINCT p.firstname, p.lastname, pn.phoneNumber AS phone, pn.phoneNumber AS email
FROM APPLY a
JOIN PEOPLE p ON a.applicantID = p.personID
JOIN PHONE_NUMBER pn ON p.personID = pn.personID
WHERE a.status = 'Accepted';

-- 14) Employee with highest avg monthly salary
SELECT e.employeeID, p.firstname, p.lastname, ROUND(AVG(es.amount), 2) AS avg_salary
FROM EMPLOYEE_SALARY es
JOIN EMPLOYEE e ON es.employeeID = e.employeeID
JOIN PEOPLE p ON e.employeeID = p.personID
GROUP BY e.employeeID, p.firstname, p.lastname
ORDER BY avg_salary DESC
LIMIT 1;

-- 15) Vendor who supplies the cheapest 'Cup' part under 4 pounds
SELECT v.vendorID, v.name
FROM VENDOR v
JOIN SUPPLY s ON v.vendorID = s.vendorID
JOIN PART_TYPE pt ON pt.partTypeID = s.partTypeID
WHERE pt.partName = 'Cup'
  AND s.unitPrice = (
      SELECT MIN(s2.unitPrice)
      FROM SUPPLY s2
      JOIN PART_TYPE pt2 ON pt2.partTypeID = s2.partTypeID
      WHERE pt2.partName = 'Cup'
  );


