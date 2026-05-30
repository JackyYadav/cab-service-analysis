-- CREATING DATABSE
CREATE DATABASE UBER_RIDES ;
USE UBER_RIDES ;

-- CREATING BOOKINGS TABLE
CREATE TABLE bookings (
    Date              DATETIME,
    Time              TIME,
    Booking_ID        VARCHAR(20) PRIMARY KEY,
    Booking_Status    VARCHAR(25),
    Customer_ID       VARCHAR(15),
    Vehicle_Type      VARCHAR(20),
    Pickup_Location   VARCHAR(100),
    Drop_Location     VARCHAR(100),
    V_TAT             FLOAT NULL,
    C_TAT             FLOAT NULL,
    Canceled_Rides_by_Customer  VARCHAR(100) NULL,
    Canceled_Rides_by_Driver    VARCHAR(100) NULL,
    Incomplete_Rides            VARCHAR(5) NULL,
    Incomplete_Rides_Reason     VARCHAR(100) NULL,
    Booking_Value     INT NULL,
    Payment_Method    VARCHAR(20) NULL,
    Ride_Distance     INT NULL,
    Driver_Ratings    FLOAT NULL,
    Customer_Rating   FLOAT NULL
);

-- CHECKING FILE UPLOAD FOLDER
SHOW VARIABLES LIKE 'secure_file_priv';

-- LOADING TABLE.CSV
TRUNCATE TABLE bookings;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Bookings.csv'
INTO TABLE bookings
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(
    Date, 
    Time, 
    Booking_ID, 
    Booking_Status, 
    Customer_ID,
    Vehicle_Type,
    Pickup_Location, 
    Drop_Location,
    @V_TAT, 
    @C_TAT,
    @Canceled_Rides_by_Customer, 
    @Canceled_Rides_by_Driver,
    @Incomplete_Rides, 
    @Incomplete_Rides_Reason,
    @Booking_Value,
    @Payment_Method,
    @Ride_Distance,
    @Driver_Ratings, 
    @Customer_Rating,
    @dummy, 
    @dummy
)
SET
    V_TAT                      = NULLIF(@V_TAT, 'null'),
    C_TAT                      = NULLIF(@C_TAT, 'null'),
    Canceled_Rides_by_Customer = NULLIF(@Canceled_Rides_by_Customer, 'null'),
    Canceled_Rides_by_Driver   = NULLIF(@Canceled_Rides_by_Driver, 'null'),
    Incomplete_Rides           = NULLIF(@Incomplete_Rides, 'null'),
    Incomplete_Rides_Reason    = NULLIF(@Incomplete_Rides_Reason, 'null'),
    Booking_Value              = NULLIF(@Booking_Value, 'null'),
    Payment_Method             = NULLIF(@Payment_Method, 'null'),
    Ride_Distance              = NULLIF(@Ride_Distance, 'null'),
    Driver_Ratings             = NULLIF(@Driver_Ratings, 'null'),
    Customer_Rating            = NULLIF(@Customer_Rating, 'null');
    
    
    SELECT * FROM bookings LIMIT 10;
    
    -- CHECKING NULL DISTRIBUTION
    SELECT
    SUM(CASE WHEN Date                        IS NULL THEN 1 ELSE 0 END) AS null_date,
    SUM(CASE WHEN Time                        IS NULL THEN 1 ELSE 0 END) AS null_time,
    SUM(CASE WHEN Booking_ID                  IS NULL THEN 1 ELSE 0 END) AS null_booking_id,
    SUM(CASE WHEN Booking_Status              IS NULL THEN 1 ELSE 0 END) AS null_booking_status,
    SUM(CASE WHEN Customer_ID                 IS NULL THEN 1 ELSE 0 END) AS null_customer_id,
    SUM(CASE WHEN Vehicle_Type                IS NULL THEN 1 ELSE 0 END) AS null_vehicle_type,
    SUM(CASE WHEN Pickup_Location             IS NULL THEN 1 ELSE 0 END) AS null_pickup_location,
    SUM(CASE WHEN Drop_Location               IS NULL THEN 1 ELSE 0 END) AS null_drop_location,
    SUM(CASE WHEN V_TAT                       IS NULL THEN 1 ELSE 0 END) AS null_vtat,
    SUM(CASE WHEN C_TAT                       IS NULL THEN 1 ELSE 0 END) AS null_ctat,
    SUM(CASE WHEN Canceled_Rides_by_Customer  IS NULL THEN 1 ELSE 0 END) AS null_canceled_by_customer,
    SUM(CASE WHEN Canceled_Rides_by_Driver    IS NULL THEN 1 ELSE 0 END) AS null_canceled_by_driver,
    SUM(CASE WHEN Incomplete_Rides            IS NULL THEN 1 ELSE 0 END) AS null_incomplete_rides,
    SUM(CASE WHEN Incomplete_Rides_Reason     IS NULL THEN 1 ELSE 0 END) AS null_incomplete_reason,
    SUM(CASE WHEN Booking_Value               IS NULL THEN 1 ELSE 0 END) AS null_booking_value,
    SUM(CASE WHEN Payment_Method              IS NULL THEN 1 ELSE 0 END) AS null_payment_method,
    SUM(CASE WHEN Ride_Distance               IS NULL THEN 1 ELSE 0 END) AS null_ride_distance,
    SUM(CASE WHEN Driver_Ratings              IS NULL THEN 1 ELSE 0 END) AS null_driver_ratings,
    SUM(CASE WHEN Customer_Rating             IS NULL THEN 1 ELSE 0 END) AS null_customer_rating
FROM bookings;

-- V_TAT             → 39,057 NULLs
-- C_TAT             → 39,057 NULLs
-- Incomplete_Rides  → 39,057 NULLs
-- Payment_Method    → 39,057 NULLs
-- Driver_Ratings    → 39,057 NULLs
-- Customer_Rating   → 39,057 NULLs

-- HYPOTHESIS: 39,057 rows = Canceled rides (by Customer + by Driver combined)
-- These rides never started → so TAT, Payment, Ratings = NULL
-- This is VALID business logic, not dirty data

-- VERIFY HYPOTHESIS:

SELECT SUM(Booking_Status !="Success") AS TOTAL_NULL
FROM BOOKINGS ;

-- Every single NULL in V_TAT, C_TAT, Payment_Method, Ratings —
-- belongs to these 39,057 non-successful rides. NULLs are 100% valid business logic.

-- Validate Canceled_by_Customer & Canceled_by_Driver NULLs

SELECT
    Booking_Status,
    COUNT(*)                                                    AS total_rides,
    COUNT(Canceled_Rides_by_Customer)                           AS filled_canceled_by_customer,
    COUNT(Canceled_Rides_by_Driver)                             AS filled_canceled_by_driver
FROM bookings
GROUP BY Booking_Status
ORDER BY total_rides DESC;

-- Canceled_by_Customer is filled ONLY when customer canceled — no leakage
-- Canceled_by_Driver is filled ONLY when driver canceled — no leakage
-- Zero cross-contamination between columns
-- Success & Driver Not Found rows correctly have 0 in both


-- STEP 5 : Categorical Columns Unique Value Check
-- "Prime sedan" vs "Prime Sedan" vs "PRIME SEDAN"
-- MySQL treats these as 3 different vehicle types
-- Your GROUP BY results will be wrong
-- Revenue analysis will be split incorrectly

SELECT DISTINCT Vehicle_Type FROM bookings;
SELECT DISTINCT Payment_Method FROM bookings;
SELECT DISTINCT Incomplete_Rides FROM bookings;
SELECT DISTINCT Canceled_Rides_by_Customer FROM bookings;
SELECT DISTINCT Canceled_Rides_by_Driver FROM bookings;
SELECT DISTINCT Incomplete_Rides_Reason FROM bookings;


-- Step 6 — Duplicate Check
SELECT 
    Booking_ID,
    COUNT(*) AS occurrences
FROM bookings
GROUP BY Booking_ID
HAVING COUNT(*) > 1;
-- ZERO DUPLICATES IN BOOKING ID AS EXPECTED PRIMARY KEY


-- CHECKING CUSTOMER REPEATATION/DUPLICATION
SELECT 
    Customer_ID,
    COUNT(*) AS occurrences
FROM bookings
GROUP BY Customer_ID
HAVING COUNT(*) > 4;
-- ONE CUSTOMER USED SERVICE 5 TIMES OTHERS IN A RANGE OF 1-4
-- CHECKING THAT CUSTOMER DETAILS
SELECT
	Customer_ID,
    Pickup_Location,
    Drop_Location,
    Ride_Distance,
    Booking_Value
FROM BOOKINGS
WHERE Customer_ID = "CID954071" ;

-- Step 7 — Ride Distance = 0 Investigation
SELECT 
    Booking_Status,
    COUNT(*) AS total_rides,
    SUM(CASE WHEN Ride_Distance = 0 THEN 1 ELSE 0 END) AS zero_distance_rides
FROM bookings
GROUP BY Booking_Status
ORDER BY total_rides DESC;
-- Every successful ride has distance > 0 — no data issue
-- Every non-successful ride has distance = 0 — ride never started
-- Zero distance is valid business logic, not dirty data


-- Step 8 — Ratings Range Validation
SELECT
    MIN(Driver_Ratings)  AS min_driver_rating,
    MAX(Driver_Ratings)  AS max_driver_rating,
    MIN(Customer_Rating) AS min_customer_rating,
    MAX(Customer_Rating) AS max_customer_rating
FROM bookings;

SELECT Driver_Ratings
FROM BOOKINGS
WHERE Driver_Ratings >2.0;
-- Driver_Ratings  → Min: 3  Max: 5 
-- Customer_Rating → Min: 3  Max: 5


-------------------------------------------------- SUMMARY P1+P2 -----------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------




-- PHASE 3
-- DOMAIN 1: BOOKINGS AND OPERATIONS- BUSINESS QUERIES 
-- Q1 → Total rides by booking status
SELECT BOOKING_STATUS,
	COUNT(*) AS TOTAL_RIDES
FROM BOOKINGS
GROUP BY BOOKING_STATUS
ORDER BY TOTAL_RIDES DESC;

-- Q2 → Success rate overall (%)
SELECT 
    ROUND((SUM(CASE WHEN Booking_Status = 'Success' THEN 1 ELSE 0 END) / COUNT(*)) * 100, 2) AS success_rate_pct
FROM BOOKINGS;

-- Q3 → Total rides by vehicle type
SELECT Vehicle_Type, COUNT(*) AS TOTAL_RIDES
FROM BOOKINGS 
GROUP BY Vehicle_Type
ORDER BY TOTAL_RIDES DESC;

-- Q4 → Success rate by vehicle type
SELECT VEHICLE_TYPE,
    ROUND((SUM(CASE WHEN Booking_Status = 'Success' THEN 1 ELSE 0 END) / COUNT(*)) * 100, 2) AS success_rate_pct
FROM BOOKINGS
GROUP BY VEHICLE_TYPE;

-- Q4.1 → SHARE BY VEHICLE TYPE
SELECT 
    Vehicle_Type,
    COUNT(*) AS total_rides,
    SUM(CASE WHEN Booking_Status = 'Success' THEN 1 ELSE 0 END) AS successful_rides,
    ROUND((SUM(CASE WHEN Booking_Status = 'Success' THEN 1 ELSE 0 END) / COUNT(*)) * 100, 2) AS success_rate_pct,
    ROUND((SUM(CASE WHEN Booking_Status = 'Success' THEN 1 ELSE 0 END) / 
          (SELECT COUNT(*) FROM bookings WHERE Booking_Status = 'Success')) * 100, 2) AS success_share_pct
FROM bookings
GROUP BY Vehicle_Type
ORDER BY success_share_pct DESC;

-- Q5 → Which vehicle type has highest cancellation rate by driver?
SELECT 
    Vehicle_Type,
    COUNT(Canceled_Rides_by_Driver) AS driver_cancellations,
    ROUND((COUNT(Canceled_Rides_by_Driver) / COUNT(*)) * 100, 2) AS driver_cancel_rate_pct
FROM bookings
GROUP BY Vehicle_Type
ORDER BY driver_cancel_rate_pct DESC;

-- Q6 → Which vehicle type has highest cancellation by customer?
SELECT 
    Vehicle_Type,
    COUNT(Canceled_Rides_by_Customer) AS Customer_cancellations,
    ROUND((COUNT(Canceled_Rides_by_Customer) / COUNT(*)) * 100, 2) AS customer_cancel_rate_pct
FROM bookings
GROUP BY Vehicle_Type
ORDER BY customer_cancel_rate_pct DESC;

-- Q7 → Rides with booking value above average
SELECT 
    Booking_ID,
    Vehicle_Type,
    Booking_Status,
    Booking_Value
FROM bookings
WHERE Booking_Value > (SELECT AVG(Booking_Value) FROM bookings)
ORDER BY Booking_Value DESC;

SELECT ROUND(AVG(BOOKING_VALUE),2)
FROM BOOKINGS ;
-- Q8 → Vehicle types with more than 8,000 successful rides
SELECT 
    Vehicle_Type,
    COUNT(*) AS successful_rides
FROM bookings
WHERE Booking_Status = 'Success'
GROUP BY Vehicle_Type
HAVING COUNT(*) > 8000
ORDER BY successful_rides DESC;


-- Domain 2 — Revenue Analysis 
-- Q1  → Total revenue generated (successful rides only)
SELECT SUM(BOOKING_VALUE) AS TOTAL_REVENUE
FROM bookings
WHERE Booking_Status="Success" ;

-- Q2  → Average booking value per vehicle type

SELECT VEHICLE_TYPE, AVG(BOOKING_VALUE) AS AVERAGE_VALUE
FROM BOOKINGS
GROUP BY VEHICLE_TYPE
ORDER BY AVERAGE_VALUE ;

-- Q3  → Revenue contribution by vehicle type (share %)
SELECT 
    Vehicle_Type,
    SUM(Booking_Value) AS total_revenue,
    ROUND((SUM(Booking_Value) / (SELECT SUM(Booking_Value) 
        FROM bookings 
        WHERE Booking_Status = 'Success')) * 100, 2) AS revenue_share_pct
FROM bookings
WHERE Booking_Status = 'Success'
GROUP BY Vehicle_Type
ORDER BY revenue_share_pct DESC;

-- Q4  → Revenue by payment method
SELECT 
    Payment_Method,
    SUM(Booking_Value) AS total_revenue,
    ROUND((SUM(Booking_Value) / (SELECT SUM(Booking_Value) 
        FROM bookings 
        WHERE Booking_Status = 'Success')) * 100, 2) AS revenue_share_pct
FROM bookings
WHERE Booking_Status = 'Success'
GROUP BY Payment_Method
ORDER BY total_revenue DESC;
-- Q5  → Average ride distance by vehicle type
SELECT 
    Vehicle_Type,
    ROUND(AVG(Ride_Distance), 2) AS avg_ride_distance_km
FROM bookings
WHERE Booking_Status = 'Success'
GROUP BY Vehicle_Type
ORDER BY avg_ride_distance_km DESC;

-- Q6  → Revenue per KM by vehicle type
SELECT 
    Vehicle_Type,
    ROUND(SUM(Booking_Value) / SUM(Ride_Distance), 2) AS revenue_per_km
FROM bookings
WHERE Booking_Status = 'Success'
GROUP BY Vehicle_Type
ORDER BY revenue_per_km DESC;

-- Q7  → Booking value segmentation (Low / Medium / High)
SELECT 
    CASE 
        WHEN Booking_Value < 300  THEN 'Low'
        WHEN Booking_Value BETWEEN 300 AND 700 THEN 'Medium'
        WHEN Booking_Value > 700  THEN 'High'
    END AS booking_segment,
    COUNT(*)                                                    AS total_rides,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM bookings 
        WHERE Booking_Status = 'Success') * 100, 2)            AS ride_share_pct,
    SUM(Booking_Value)                                          AS segment_revenue,
    ROUND(AVG(Booking_Value), 2)                               AS avg_fare,
    ROUND(AVG(Ride_Distance), 2)                               AS avg_distance
FROM bookings
WHERE Booking_Status = 'Success'
GROUP BY booking_segment
ORDER BY avg_fare DESC;

-- Q8  → Top 5 highest revenue generating rides
SELECT 
    Booking_ID,
    Customer_ID,
    Vehicle_Type,
    Pickup_Location,
    Drop_Location,
    Ride_Distance,
    Booking_Value,
    Payment_Method
FROM bookings
WHERE Booking_Status = 'Success'
ORDER BY Booking_Value DESC
LIMIT 5;

-----------------------------------------------------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------------------

-- DOMAIN 3: Cancellation Analysis

-- Q1 → Total cancellations by type (Driver / Customer / Not Found)
SELECT 
    Booking_Status,
    COUNT(*) AS total_cancellations
FROM bookings
WHERE Booking_Status != 'Success'
GROUP BY Booking_Status
ORDER BY total_cancellations DESC;

-- Q2 → Cancellation rate by type
-- → divide by total rides (103,024) "what % of ALL rides got canceled"
SELECT 
    Booking_Status,
    COUNT(*) AS total_cancellations,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM bookings) * 100, 2) AS cancellation_rate_pct
FROM bookings
WHERE Booking_Status != 'Success'
GROUP BY Booking_Status
ORDER BY cancellation_rate_pct DESC;

-- divide by total cancellations (39,057) "what % of cancellations are each type"
SELECT 
    Booking_Status,
    COUNT(*) AS total_cancellations,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM bookings WHERE Booking_Status != 'Success')*100,2) AS cancellation_rate_pct
FROM bookings
WHERE Booking_Status != 'Success'
GROUP BY Booking_Status
ORDER BY cancellation_rate_pct DESC;

-- Q3 → Top reasons for driver cancellations
SELECT 
    Canceled_Rides_by_Driver AS cancellation_reason,
    COUNT(*) AS total,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM bookings 
        WHERE Booking_Status = 'Canceled by Driver') * 100, 2) AS reason_pct
FROM bookings
WHERE Booking_Status = 'Canceled by Driver'
GROUP BY Canceled_Rides_by_Driver
ORDER BY total DESC;

-- Q4 → Top reasons for customer cancellations
SELECT
    Canceled_Rides_by_Customer AS cancellation_reason,
    COUNT(*) AS total,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM bookings
        WHERE Booking_Status = 'Canceled by Customer') * 100, 2) AS reason_pct
FROM bookings
WHERE Booking_Status = 'Canceled by Customer'
GROUP BY Canceled_Rides_by_Customer
ORDER BY total DESC;

-- Q5 → Which cancellation reason costs most revenue
SELECT 
    'Driver' AS canceled_by,
    Canceled_Rides_by_Driver AS reason,
    COUNT(*) AS total_rides,
    SUM(Booking_Value) AS potential_revenue_lost,
    ROUND(AVG(Booking_Value), 2) AS avg_fare_lost
FROM bookings
WHERE Booking_Status = 'Canceled by Driver'
GROUP BY Canceled_Rides_by_Driver

UNION ALL

SELECT 
    'Customer' AS canceled_by,
    Canceled_Rides_by_Customer AS reason,
    COUNT(*) AS total_rides,
    SUM(Booking_Value) AS potential_revenue_lost,
    ROUND(AVG(Booking_Value), 2) AS avg_fare_lost
FROM bookings
WHERE Booking_Status = 'Canceled by Customer'
GROUP BY Canceled_Rides_by_Customer

ORDER BY potential_revenue_lost DESC;

-- Q6 → Vehicle type most affected by cancellations
SELECT 
    Vehicle_Type,
    COUNT(*) AS total_rides,
    SUM(CASE WHEN Booking_Status = 'Canceled by Driver' 
        THEN 1 ELSE 0 END)   AS driver_cancellations,
    SUM(CASE WHEN Booking_Status = 'Canceled by Customer' 
        THEN 1 ELSE 0 END)   AS customer_cancellations,
    SUM(CASE WHEN Booking_Status = 'Driver Not Found' 
        THEN 1 ELSE 0 END)   AS driver_not_found,
    SUM(CASE WHEN Booking_Status != 'Success' 
        THEN 1 ELSE 0 END)   AS total_cancellations,
    ROUND(SUM(CASE WHEN Booking_Status != 'Success' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS cancellation_rate_pct
FROM bookings
GROUP BY Vehicle_Type
ORDER BY cancellation_rate_pct DESC;

-- Q7 → Incomplete rides — reasons and count
SELECT 
    Incomplete_Rides_Reason,
    COUNT(*) AS total_rides,
    ROUND(COUNT(*) / (SELECT COUNT(*) 
        FROM bookings 
        WHERE Incomplete_Rides = 'Yes') * 100, 2) AS reason_pct,
    SUM(Booking_Value) AS potential_revenue_lost,
    ROUND(AVG(Booking_Value), 2) AS avg_fare_lost
FROM bookings
WHERE Incomplete_Rides = 'Yes'
GROUP BY Incomplete_Rides_Reason
ORDER BY total_rides DESC;


SELECT 
    Booking_Status,
    COUNT(*) AS total,
    SUM(CASE WHEN Incomplete_Rides = 'Yes' 
        THEN 1 ELSE 0 END) AS incomplete_yes
FROM bookings
GROUP BY Booking_Status;


-- DOMAIN 4 : CUSTOMER ANALYSIS

-- Q1 → Total rides per customer — who books most?
SELECT 
    total_rides,
    COUNT(*) AS number_of_customers
FROM (
    SELECT 
        Customer_ID,
        COUNT(*) AS total_rides
    FROM bookings
    GROUP BY Customer_ID
) AS customer_summary
GROUP BY total_rides
ORDER BY total_rides ASC;

-- Q2 → Top 10 customers by revenue generated
SELECT 
    Customer_ID,
    COUNT(*) AS total_rides,
    SUM(CASE WHEN Booking_Status = 'Success' 
        THEN Booking_Value ELSE 0 END) AS actual_revenue,
    SUM(CASE WHEN Booking_Status = 'Success' 
        THEN 1 ELSE 0 END) AS successful_rides,
    ROUND(AVG(Booking_Value), 2) AS avg_fare
FROM bookings
GROUP BY Customer_ID
ORDER BY actual_revenue DESC
LIMIT 10;

-- Q3 → Repeat customers — who booked more than once?
WITH customer_rides AS (
    SELECT 
        Customer_ID,
        COUNT(*) AS total_rides,
        SUM(CASE WHEN Booking_Status = 'Success' 
            THEN Booking_Value ELSE 0 END) AS actual_revenue,
        ROUND(AVG(Booking_Value), 2) AS avg_fare,
        SUM(CASE WHEN Booking_Status = 'Success' 
            THEN 1 ELSE 0 END) AS successful_rides
    FROM bookings
    GROUP BY Customer_ID
)
SELECT 
    COUNT(*) AS repeat_customers,
    SUM(actual_revenue) AS revenue_from_repeat,
    ROUND(AVG(avg_fare), 2) AS avg_fare_repeat,
    ROUND(AVG(total_rides), 2) AS avg_rides_per_repeat_customer
FROM customer_rides
WHERE total_rides > 1;


-- Q4 → Average rating given by repeat vs one time customers
WITH customer_type AS (
    SELECT 
        Customer_ID,
        COUNT(*) AS total_rides,
        CASE 
            WHEN COUNT(*) > 1 THEN 'Repeat'
            ELSE 'One Time'
        END AS customer_segment
    FROM bookings
    GROUP BY Customer_ID
)
SELECT 
    ct.customer_segment,
    COUNT(*) AS total_rides,
    ROUND(AVG(b.Driver_Ratings), 2) AS avg_driver_rating,
    ROUND(AVG(b.Customer_Rating), 2) AS avg_customer_rating
FROM bookings b
JOIN customer_type ct 
    ON b.Customer_ID = ct.Customer_ID
WHERE b.Booking_Status = 'Success'
GROUP BY ct.customer_segment;

-- Q5 → Customer cancellation behavior — who cancels most?
WITH customer_cancellations AS (
    SELECT 
        Customer_ID,
        COUNT(*) AS total_rides,
        SUM(CASE WHEN Booking_Status = 'Canceled by Customer' 
            THEN 1 ELSE 0 END) AS total_cancellations,
        ROUND(SUM(CASE WHEN Booking_Status = 'Canceled by Customer' 
            THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS cancellation_rate
    FROM bookings
    GROUP BY Customer_ID
)
SELECT 
    Customer_ID,
    total_rides,
    total_cancellations,
    cancellation_rate
FROM customer_cancellations
WHERE total_cancellations > 0
ORDER BY cancellation_rate DESC, total_cancellations DESC
LIMIT 10;


WITH customer_cancellations AS (
    SELECT 
        Customer_ID,
        COUNT(*) AS total_rides,
        SUM(CASE WHEN Booking_Status = 'Canceled by Customer' 
            THEN 1 ELSE 0 END) AS total_cancellations,
        ROUND(SUM(CASE WHEN Booking_Status = 'Canceled by Customer' 
            THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS cancellation_rate
    FROM bookings
    GROUP BY Customer_ID
)
SELECT 
    Customer_ID,
    total_rides,
    total_cancellations,
    cancellation_rate
FROM customer_cancellations
WHERE total_rides >= 3
AND cancellation_rate > 50
ORDER BY cancellation_rate DESC, total_cancellations DESC;


-- Q6 → Most loyal customers — success rate per customer

WITH customer_stats AS (
    SELECT 
        Customer_ID,
        COUNT(*) AS total_rides,
        SUM(CASE WHEN Booking_Status = 'Success' 
            THEN 1 ELSE 0 END) AS successful_rides,
        ROUND(SUM(CASE WHEN Booking_Status = 'Success' 
            THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS success_rate,
        SUM(CASE WHEN Booking_Status = 'Success' 
            THEN Booking_Value ELSE 0 END) AS actual_revenue
    FROM bookings
    GROUP BY Customer_ID
)
SELECT 
    Customer_ID,
    total_rides,
    successful_rides,
    success_rate,
    actual_revenue
FROM customer_stats
WHERE total_rides >= 3
ORDER BY success_rate DESC, 
         actual_revenue DESC
LIMIT 10;

-- Q7 → Actual unconverted potential (the one we bookmarked)
WITH customer_next_booking AS (
    SELECT 
        Booking_ID,
        Customer_ID,
        Date,
        Booking_Status,
        Booking_Value,
        LEAD(Date, 1) OVER (
            PARTITION BY Customer_ID 
            ORDER BY Date
        ) AS next_booking_time,
        LEAD(Booking_Status, 1) OVER (
            PARTITION BY Customer_ID 
            ORDER BY Date
        ) AS next_booking_status
    FROM bookings
),
canceled_rides AS (
    SELECT 
        Booking_ID,
        Customer_ID,
        Date,
        Booking_Status,
        Booking_Value,
        next_booking_time,
        next_booking_status,
        TIMESTAMPDIFF(MINUTE, Date, next_booking_time) AS mins_to_next_booking
    FROM customer_next_booking
    WHERE Booking_Status IN (
        'Canceled by Driver',
        'Canceled by Customer',
        'Driver Not Found'
    )
)

SELECT
	CASE 
        WHEN next_booking_time IS NULL 
            THEN 'Never Rebooked'
        WHEN TIMESTAMPDIFF(MINUTE, Date, next_booking_time) <= 60 
            THEN 'Rebooked Within 60 mins'
        ELSE 'Rebooked Later'
    END AS rebooking_behavior,
    COUNT(*) AS ride_count,
    SUM(Booking_Value) AS booking_value,
    ROUND(AVG(Booking_Value), 2) AS avg_value
FROM canceled_rides
GROUP BY rebooking_behavior
ORDER BY booking_value DESC;

-- Q8 → Customer segmentation — Low / Mid / High value
WITH customer_stats AS (
    SELECT 
        Customer_ID,
        COUNT(*) AS total_rides,
        SUM(CASE WHEN Booking_Status = 'Success' 
            THEN Booking_Value ELSE 0 END) AS actual_revenue,
        ROUND(AVG(Booking_Value), 2) AS avg_fare,
        ROUND(SUM(CASE WHEN Booking_Status = 'Success' 
            THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS success_rate
    FROM bookings
    GROUP BY Customer_ID
),
segmented AS (
    SELECT 
        Customer_ID,
        total_rides,
        actual_revenue,
        avg_fare,
        success_rate,
         CASE 
            WHEN actual_revenue = 0        THEN 'Zero Value'
            WHEN actual_revenue < 500      THEN 'Low Value'
            WHEN actual_revenue BETWEEN 500 AND 1500 THEN 'Mid Value'
            ELSE                                'High Value'
         END AS customer_segment
    FROM customer_stats
)
SELECT 
    customer_segment,
    COUNT(*) AS total_customers,
    ROUND(COUNT(*) / (SELECT COUNT(DISTINCT Customer_ID) 
        FROM bookings) * 100, 2) AS customer_share_pct,
    SUM(actual_revenue) AS total_revenue,
    ROUND(AVG(actual_revenue), 2) AS avg_revenue_per_customer,
    ROUND(AVG(total_rides), 2) AS avg_rides,
    ROUND(AVG(success_rate), 2) AS avg_success_rate
FROM segmented
GROUP BY customer_segment
ORDER BY total_revenue DESC ;


))))



-- DOMAIN 5 : DRIVER AND RATINGS ANALYSIS
-- Q1 → Driver performance score: combining rating + cancellation rate + completion rate
--      into one composite score per driver
--      → Tests: CASE WHEN weighting, CTEs, arithmetic
WITH driver_metrics AS (
    SELECT
        Vehicle_Type,
        ROUND(AVG(Driver_Ratings), 4)                       AS avg_rating,
        ROUND(SUM(CASE WHEN Booking_Status = 'Success'
            THEN 1 ELSE 0 END) / COUNT(*) * 100, 4)         AS completion_rate,
        ROUND(AVG(CASE WHEN Booking_Status = 'Success'
            THEN V_TAT END), 4)                              AS avg_vtat
    FROM bookings
    GROUP BY Vehicle_Type
),
normalized AS (
    SELECT
        Vehicle_Type,
        avg_rating,
        completion_rate,
        avg_vtat,
        ROUND((avg_rating - 3) / 2 * 100, 2)                AS norm_rating,
        ROUND((completion_rate - 60) / 3 * 100, 2)          AS norm_completion,
        ROUND((1 / avg_vtat) * 1000, 2)                     AS norm_speed
    FROM driver_metrics
)
SELECT
    Vehicle_Type,
    avg_rating,
    completion_rate,
    avg_vtat,
    norm_rating,
    norm_completion,
    norm_speed,
    ROUND(
        (norm_rating     * 0.30) +
        (norm_completion * 0.20) +
        (norm_speed      * 0.50)
    , 2) AS performance_score
FROM normalized
ORDER BY performance_score DESC;

-- Q2 → Are high rated drivers faster?: correlation between Driver_Ratings and V_TAT
--      do better drivers arrive quicker?
--      → Tests: AVG, GROUP BY on rating buckets, CASE WHEN
WITH rating_buckets AS (
    SELECT
        Booking_ID,
        Driver_Ratings,
        V_TAT,
        CASE
            WHEN Driver_Ratings >= 4.5 THEN 'Excellent (4.5-5.0)'
            WHEN Driver_Ratings >= 4.0 THEN 'Good (4.0-4.4)'
            WHEN Driver_Ratings >= 3.5 THEN 'Average (3.5-3.9)'
            ELSE                            'Below Average (3.0-3.4)'
        END AS rating_bucket
    FROM bookings
    WHERE Booking_Status = 'Success'
    AND Driver_Ratings IS NOT NULL
    AND V_TAT IS NOT NULL
)
SELECT
    rating_bucket,
    COUNT(*)                    AS total_rides,
    ROUND(AVG(Driver_Ratings), 2) AS avg_rating,
    ROUND(AVG(V_TAT), 2)        AS avg_vtat_mins,
    ROUND(MIN(V_TAT), 2)        AS min_vtat,
    ROUND(MAX(V_TAT), 2)        AS max_vtat
FROM rating_buckets
GROUP BY rating_bucket
ORDER BY avg_rating DESC;

-- Q3 → Driver rating consistency: drivers with high ratings but also high cancellations
--      the unreliable star — good when they show up
--      → Tests: CTE filtering, multiple conditions, HAVING
WITH driver_profile AS (
    SELECT
        Vehicle_Type,
        Pickup_Location,
        ROUND(AVG(Driver_Ratings), 2)                           AS avg_rating,
        ROUND(SUM(CASE WHEN Booking_Status = 'Canceled by Driver'
            THEN 1 ELSE 0 END) / COUNT(*) * 100, 2)            AS driver_cancel_rate,
        ROUND(SUM(CASE WHEN Booking_Status = 'Success'
            THEN 1 ELSE 0 END) / COUNT(*) * 100, 2)            AS completion_rate,
        COUNT(*)                                                 AS total_rides
    FROM bookings
    GROUP BY Vehicle_Type, Pickup_Location
)
SELECT
    Vehicle_Type,
    Pickup_Location,
    avg_rating,
    driver_cancel_rate,
    completion_rate,
    total_rides
FROM driver_profile
WHERE avg_rating >= 4.0
AND driver_cancel_rate >= 20
AND total_rides >= 50
ORDER BY avg_rating DESC, driver_cancel_rate DESC;


-- Q4 → Does ride distance affect driver rating?: do drivers get rated lower on long rides?
--      distance bucket analysis vs avg rating
--      → Tests: CASE WHEN bucketing, AVG, GROUP BY
WITH distance_buckets AS (
    SELECT
        Driver_Ratings,
        Ride_Distance,
        CASE
            WHEN Ride_Distance BETWEEN 1  AND 10  THEN '1-10 km  (Short)'
            WHEN Ride_Distance BETWEEN 11 AND 20  THEN '11-20 km (Medium)'
            WHEN Ride_Distance BETWEEN 21 AND 30  THEN '21-30 km (Long)'
            WHEN Ride_Distance BETWEEN 31 AND 40  THEN '31-40 km (Very Long)'
            ELSE                                       '40+ km   (Ultra Long)'
        END AS distance_bucket
    FROM bookings
    WHERE Booking_Status = 'Success'
    AND Driver_Ratings IS NOT NULL
)
SELECT
    distance_bucket,
    COUNT(*)                        AS total_rides,
    ROUND(AVG(Driver_Ratings), 4)   AS avg_driver_rating,
    ROUND(MIN(Driver_Ratings), 2)   AS min_rating,
    ROUND(MAX(Driver_Ratings), 2)   AS max_rating,
    ROUND(AVG(Ride_Distance), 2)    AS avg_distance
FROM distance_buckets
GROUP BY distance_bucket
ORDER BY avg_distance ASC;
-- Q5 → Payment method vs driver rating: do cash rides get rated differently than UPI rides?
--      driver behaviour change based on payment type?
--      → Tests: GROUP BY, AVG, WHERE, comparison
SELECT
    Payment_Method,
    COUNT(*)                            AS total_rides,
    ROUND(AVG(Driver_Ratings), 4)       AS avg_driver_rating,
    ROUND(AVG(Customer_Rating), 4)      AS avg_customer_rating,
    ROUND(AVG(Booking_Value), 2)        AS avg_fare,
    ROUND(AVG(Ride_Distance), 2)        AS avg_distance,
    ROUND(AVG(V_TAT), 2)                AS avg_wait_time
FROM bookings
WHERE Booking_Status = 'Success'
AND Payment_Method IS NOT NULL
GROUP BY Payment_Method
ORDER BY avg_driver_rating DESC;

-- Q6 → Vehicle type vs driver rating + TAT: which vehicle type has best driver experience
--      fastest arrival + highest rating combined
--      → Tests: Multi metric comparison, ROUND, ORDER BY

WITH vehicle_metrics AS (
    SELECT
        Vehicle_Type,
        COUNT(*)                                    AS total_rides,
        ROUND(AVG(Driver_Ratings), 4)               AS avg_driver_rating,
        ROUND(AVG(Customer_Rating), 4)              AS avg_customer_rating,
        ROUND(AVG(V_TAT), 2)                        AS avg_vtat,
        ROUND(AVG(C_TAT), 2)                        AS avg_ctat,
        ROUND(AVG(Ride_Distance), 2)                AS avg_distance,
        ROUND(SUM(CASE WHEN Booking_Status = 'Success'
            THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS completion_rate
    FROM bookings
    GROUP BY Vehicle_Type
),
success_ratings AS (
    SELECT
        Vehicle_Type,
        ROUND(AVG(Driver_Ratings), 4)   AS avg_driver_rating,
        ROUND(AVG(Customer_Rating), 4)  AS avg_customer_rating,
        ROUND(AVG(V_TAT), 2)            AS avg_vtat,
        ROUND(AVG(C_TAT), 2)            AS avg_ctat,
        ROUND(AVG(Ride_Distance), 2)    AS avg_distance
    FROM bookings
    WHERE Booking_Status = 'Success'
    GROUP BY Vehicle_Type
),
combined AS (
    SELECT
        vm.Vehicle_Type,
        sr.avg_driver_rating,
        sr.avg_vtat,
        sr.avg_ctat,
        sr.avg_distance,
        vm.completion_rate
    FROM vehicle_metrics vm
    JOIN success_ratings sr
        ON vm.Vehicle_Type = sr.Vehicle_Type
),
ranked AS (
    SELECT
        Vehicle_Type,
        avg_driver_rating,
        avg_vtat,
        avg_ctat,
        avg_distance,
        completion_rate,
        RANK() OVER (ORDER BY avg_driver_rating DESC)   AS rating_rank,
        RANK() OVER (ORDER BY avg_vtat ASC)             AS speed_rank,
        RANK() OVER (ORDER BY completion_rate DESC)     AS completion_rank
    FROM combined
)
SELECT
    Vehicle_Type,
    avg_driver_rating,
    avg_vtat,
    completion_rate,
    rating_rank,
    speed_rank,
    completion_rank,
    ROUND((rating_rank + speed_rank + completion_rank) / 3.0, 2) AS overall_rank_score
FROM ranked
ORDER BY overall_rank_score ASC;






)-- DOMAIN 6 : LOCATION INTELLIGENCE
-- Q1 → Top 10 pickup locations by ride volume
SELECT 
    Pickup_Location,
    COUNT(*) AS total_rides,
    ROUND(SUM(CASE WHEN Booking_Status = 'Success' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS success_rate
FROM bookings
GROUP BY Pickup_Location
ORDER BY total_rides DESC
LIMIT 10;

-- Q2 → Top 10 routes (pickup→drop) by revenue
SELECT 
    Pickup_Location,
    Drop_Location,
    COUNT(*) AS total_rides,
    SUM(CASE WHEN Booking_Status = 'Success' 
        THEN Booking_Value ELSE 0 END) AS actual_revenue,
    ROUND(AVG(Ride_Distance), 2) AS avg_distance
FROM bookings
GROUP BY Pickup_Location, Drop_Location
ORDER BY actual_revenue DESC
LIMIT 10;

-- Q3 → Locations with highest cancellation rate
SELECT 
    Pickup_Location,
    COUNT(*) AS total_rides,
    ROUND(SUM(CASE WHEN Booking_Status != 'Success' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS cancellation_rate,
    ROUND(SUM(CASE WHEN Booking_Status = 'Driver Not Found' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS not_found_rate,
    ROUND(SUM(CASE WHEN Booking_Status = 'Canceled by Driver' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS driver_cancel_rate
FROM bookings
GROUP BY Pickup_Location
HAVING total_rides >= 100
ORDER BY cancellation_rate DESC
LIMIT 10;

-- Q4 → Locations with highest avg booking value
SELECT 
    Pickup_Location,
    COUNT(*) AS total_rides,
    ROUND(AVG(CASE WHEN Booking_Status = 'Success' 
        THEN Booking_Value END), 2) AS avg_booking_value,
    ROUND(AVG(CASE WHEN Booking_Status = 'Success' 
        THEN Ride_Distance END), 2) AS avg_distance
FROM bookings
GROUP BY Pickup_Location
HAVING total_rides >= 1000
ORDER BY avg_booking_value DESC
LIMIT 10;
-- Q5 → Pickup locations with most Driver Not Found
SELECT 
    Pickup_Location,
    COUNT(*) AS total_rides,
    SUM(CASE WHEN Booking_Status = 'Driver Not Found' 
        THEN 1 ELSE 0 END) AS not_found_count,
    ROUND(SUM(CASE WHEN Booking_Status = 'Driver Not Found' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS not_found_rate,
    ROUND(SUM(CASE WHEN Booking_Status = 'Driver Not Found' 
        THEN Booking_Value ELSE 0 END), 2) AS potential_lost
FROM bookings
GROUP BY Pickup_Location
HAVING total_rides >= 1000
ORDER BY not_found_rate DESC
LIMIT 10;


-- DOMAIN 7: TIME BASED TRENDS
-- Q1 → Rides by hour of day — peak demand hours
SELECT 
    HOUR(Time) AS hour_of_day,
    COUNT(*) AS total_rides,
    ROUND(SUM(CASE WHEN Booking_Status = 'Success' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS success_rate,
    SUM(CASE WHEN Booking_Status = 'Success' 
        THEN Booking_Value ELSE 0 END) AS revenue
FROM bookings
GROUP BY HOUR(Time)
ORDER BY hour_of_day ASC;

-- Q2 → Rides by day of week — busiest days
SELECT 
    DAYNAME(Date) AS day_of_week,
    DAYOFWEEK(Date) AS day_number,
    COUNT(*) AS total_rides,
    ROUND(SUM(CASE WHEN Booking_Status = 'Success' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS success_rate,
    SUM(CASE WHEN Booking_Status = 'Success' 
        THEN Booking_Value ELSE 0 END) AS revenue
FROM bookings
GROUP BY DAYNAME(Date), DAYOFWEEK(Date)
ORDER BY day_number ASC;

-- Q3 → Revenue trend by month
SELECT 
    MONTHNAME(Date) AS month_name,
    MONTH(Date) AS month_number,
    COUNT(*) AS total_rides,
    SUM(CASE WHEN Booking_Status = 'Success' 
        THEN Booking_Value ELSE 0 END) AS actual_revenue,
    ROUND(AVG(CASE WHEN Booking_Status = 'Success' 
        THEN Booking_Value END), 2) AS avg_fare,
    ROUND(SUM(CASE WHEN Booking_Status = 'Success' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS success_rate
FROM bookings
GROUP BY MONTHNAME(Date), MONTH(Date)
ORDER BY month_number ASC;

SELECT DISTINCT(monthname(DATE))
FROM BOOKINGS ;

-- Q4 → Cancellation rate by hour — when do most cancellations happen
SELECT 
    HOUR(Time) AS hour_of_day,
    COUNT(*) AS total_rides,
    ROUND(SUM(CASE WHEN Booking_Status = 'Canceled by Driver' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS driver_cancel_rate,
    ROUND(SUM(CASE WHEN Booking_Status = 'Canceled by Customer' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS customer_cancel_rate,
    ROUND(SUM(CASE WHEN Booking_Status = 'Driver Not Found' 
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS not_found_rate
FROM bookings
GROUP BY HOUR(Time)
ORDER BY driver_cancel_rate DESC
LIMIT 12;

-- Q5 → Peak hour vs off peak — revenue and completion comparison
WITH hourly_data AS (
    SELECT
        Booking_ID,
        Booking_Status,
        Booking_Value,
        Ride_Distance,
        V_TAT,
        HOUR(Time) AS hour_of_day,
        CASE
            WHEN HOUR(Time) BETWEEN 8  AND 11 THEN 'Morning Peak'
            WHEN HOUR(Time) BETWEEN 13 AND 15 THEN 'Afternoon Peak'
            WHEN HOUR(Time) BETWEEN 18 AND 21 THEN 'Evening Peak'
            ELSE 'Off Peak'
        END AS time_segment
    FROM bookings
)
SELECT
    time_segment,
    COUNT(*) AS total_rides,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM bookings) * 100, 2) AS ride_share_pct,
    SUM(CASE WHEN Booking_Status = 'Success'
        THEN Booking_Value ELSE 0 END) AS actual_revenue,
    ROUND(AVG(CASE WHEN Booking_Status = 'Success'
        THEN Booking_Value END), 2) AS avg_fare,
    ROUND(SUM(CASE WHEN Booking_Status = 'Success'
        THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS success_rate,
    ROUND(AVG(CASE WHEN Booking_Status = 'Success'
        THEN V_TAT END), 2) AS avg_wait_time
FROM hourly_data
GROUP BY time_segment
ORDER BY actual_revenue DESC;