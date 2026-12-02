CREATE DATABASE IF NOT EXISTS olist_supply_chain_dw
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE olist_supply_chain_dw;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS Fact_OrderItems;
DROP TABLE IF EXISTS Fact_Orders;
DROP TABLE IF EXISTS Dim_Date;
DROP TABLE IF EXISTS Dim_Product;
DROP TABLE IF EXISTS Dim_Seller;
DROP TABLE IF EXISTS Dim_Customer;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. Dimension: Customers (1 row per order-level customer_id; tracks customer_unique_id for repeat buyers)
CREATE TABLE Dim_Customer (
    customer_id VARCHAR(32) PRIMARY KEY,
    customer_unique_id VARCHAR(32) NOT NULL,
    customer_zip_code_prefix INT,
    customer_city VARCHAR(100),
    customer_state CHAR(2),
    customer_region VARCHAR(20),
    customer_lat DECIMAL(10, 6),
    customer_lng DECIMAL(10, 6),
    INDEX idx_cust_state (customer_state),
    INDEX idx_cust_unique (customer_unique_id)
);

-- 2. Dimension: Sellers
CREATE TABLE Dim_Seller (
    seller_id VARCHAR(32) PRIMARY KEY,
    seller_zip_code_prefix INT,
    seller_city VARCHAR(100),
    seller_state CHAR(2),
    seller_region VARCHAR(20),
    seller_lat DECIMAL(10, 6),
    seller_lng DECIMAL(10, 6),
    INDEX idx_seller_state (seller_state)
);

-- 3. Dimension: Products (English categories + physical weight/volume tiers)
CREATE TABLE Dim_Product (
    product_id VARCHAR(32) PRIMARY KEY,
    category_name_pt VARCHAR(100),
    category_name_en VARCHAR(100) NOT NULL,
    product_weight_g DECIMAL(10, 2),
    product_length_cm DECIMAL(10, 2),
    product_height_cm DECIMAL(10, 2),
    product_width_cm DECIMAL(10, 2),
    product_volume_cm3 DECIMAL(12, 2),
    weight_tier VARCHAR(25),
    INDEX idx_prod_cat (category_name_en)
);

-- 4. Dimension: Date (Calendar table covering 2016-09-01 to 2018-12-31)
CREATE TABLE Dim_Date (
    date_key INT PRIMARY KEY,              -- YYYYMMDD
    full_date DATE NOT NULL UNIQUE,
    `year` INT NOT NULL,
    `quarter` INT NOT NULL,
    year_quarter VARCHAR(10) NOT NULL,
    month_num INT NOT NULL,
    month_name VARCHAR(15) NOT NULL,
    `year_month` VARCHAR(7) NOT NULL,      -- YYYY-MM
    day_of_week INT NOT NULL,
    day_name VARCHAR(15) NOT NULL,
    is_weekend TINYINT(1) NOT NULL
);
-- 5. Fact Table 1: Orders (Grain: 1 row per order_id = 99,441 rows)
CREATE TABLE Fact_Orders (
    order_id VARCHAR(32) PRIMARY KEY,
    customer_id VARCHAR(32) NOT NULL,
    purchase_date_key INT NOT NULL,
    order_status VARCHAR(20) NOT NULL,
    order_purchase_timestamp DATETIME NOT NULL,
    order_approved_at DATETIME NULL,
    order_delivered_carrier_date DATETIME NULL,
    order_delivered_customer_date DATETIME NULL,
    order_estimated_delivery_date DATETIME NOT NULL,
    purchase_hour INT NOT NULL,
    item_count INT NOT NULL DEFAULT 0,
    total_item_price DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    total_freight_value DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    total_payment_value DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    payment_installments_max INT NOT NULL DEFAULT 1,
    primary_payment_type VARCHAR(30),
    review_score TINYINT NULL,
    approval_hrs DECIMAL(10, 2) NULL,
    seller_handling_hrs DECIMAL(10, 2) NULL,
    carrier_transit_hrs DECIMAL(10, 2) NULL,
    total_delivery_days DECIMAL(10, 2) NULL,
    estimated_delivery_days DECIMAL(10, 2) NULL,
    days_vs_estimate DECIMAL(10, 2) NULL,  -- Negative = early, Positive = late
    is_delivered_valid TINYINT(1) NOT NULL DEFAULT 0,
    is_on_time TINYINT(1) NULL,            -- 1 = On-Time, 0 = Late, NULL = Not Delivered
    delay_bucket VARCHAR(25) NOT NULL,
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES Dim_Customer(customer_id),
    CONSTRAINT fk_orders_date FOREIGN KEY (purchase_date_key) REFERENCES Dim_Date(date_key),
    INDEX idx_orders_status (order_status),
    INDEX idx_orders_ontime (is_on_time),
    INDEX idx_orders_date (purchase_date_key)
);

-- 6. Fact Table 2: Order Items (Grain: 1 row per order_id + order_item_id = 112,650 rows)
CREATE TABLE Fact_OrderItems (
    order_id VARCHAR(32) NOT NULL,
    order_item_id INT NOT NULL,
    product_id VARCHAR(32) NOT NULL,
    seller_id VARCHAR(32) NOT NULL,
    customer_id VARCHAR(32) NOT NULL,
    purchase_date_key INT NOT NULL,
    shipping_limit_date DATETIME NOT NULL,
    price DECIMAL(12, 2) NOT NULL,
    freight_value DECIMAL(12, 2) NOT NULL,
    freight_to_price_pct DECIMAL(10, 4) NULL,
    shipping_distance_km DECIMAL(10, 2) NULL,
    is_cross_state TINYINT(1) NOT NULL DEFAULT 0,
    seller_missed_cutoff TINYINT(1) NULL,  -- 1 if carrier scan > shipping_limit_date
    PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT fk_items_order FOREIGN KEY (order_id) REFERENCES Fact_Orders(order_id),
    CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES Dim_Product(product_id),
    CONSTRAINT fk_items_seller FOREIGN KEY (seller_id) REFERENCES Dim_Seller(seller_id),
    CONSTRAINT fk_items_customer FOREIGN KEY (customer_id) REFERENCES Dim_Customer(customer_id),
    CONSTRAINT fk_items_date FOREIGN KEY (purchase_date_key) REFERENCES Dim_Date(date_key),
    INDEX idx_items_seller (seller_id),
    INDEX idx_items_product (product_id)
);