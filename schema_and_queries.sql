-- ============================================================================
-- E-Commerce Order & Inventory Management Relational Database (ANSI SQL / MySQL)
-- Demonstrates: 3NF Normalization, Constraints, Indexes, Joins, Aggregations,
--               Subqueries, Views, and Stored Procedures
-- ============================================================================

CREATE DATABASE IF NOT EXISTS ecommerce_db;
USE ecommerce_db;

-- 1. DDL: Normalized Tables (3NF) with Primary Keys, Foreign Keys & Constraints
CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    city VARCHAR(60) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(120) NOT NULL,
    category VARCHAR(60) NOT NULL,
    unit_price DECIMAL(10, 2) NOT NULL CHECK (unit_price > 0),
    stock_quantity INT NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0)
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    order_date DATE NOT NULL,
    status ENUM('PENDING', 'SHIPPED', 'DELIVERED', 'CANCELLED') DEFAULT 'PENDING',
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    item_price DECIMAL(10, 2) NOT NULL CHECK (item_price > 0),
    CONSTRAINT fk_items_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- Indexes on frequently filtered/joined columns
CREATE INDEX idx_orders_customer_date ON orders(customer_id, order_date);
CREATE INDEX idx_products_category ON products(category);

-- 2. DML: Seed Sample Data
INSERT INTO customers (full_name, email, city) VALUES
('Karthikeyan S', 'karthik@example.com', 'Chennai'),
('Ananya R', 'ananya@example.com', 'Bengaluru'),
('Vikram M', 'vikram@example.com', 'Hyderabad'),
('Priya K', 'priya@example.com', 'Chennai');

INSERT INTO products (product_name, category, unit_price, stock_quantity) VALUES
('Wireless Mechanical Keyboard', 'Electronics', 4500.00, 25),
('USB-C Docking Station', 'Electronics', 3200.00, 15),
('Ergonomic Laptop Stand', 'Accessories', 1500.00, 40),
('Noise-Cancelling Headphones', 'Audio', 7800.00, 10);

INSERT INTO orders (customer_id, order_date, status) VALUES
(1, '2026-10-05', 'DELIVERED'),
(2, '2026-10-12', 'DELIVERED'),
(1, '2026-11-02', 'SHIPPED'),
(3, '2026-11-15', 'PENDING');

INSERT INTO order_items (order_id, product_id, quantity, item_price) VALUES
(1, 1, 1, 4500.00),
(1, 3, 2, 1500.00),
(2, 4, 1, 7800.00),
(3, 2, 1, 3200.00),
(4, 1, 1, 4500.00);

-- 3. DQL: Multi-Table JOINs, GROUP BY / HAVING & Subqueries

-- Query A: Customer Order Summary using INNER JOIN, GROUP BY, and HAVING
SELECT 
    c.customer_id,
    c.full_name,
    c.city,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.quantity * oi.item_price) AS total_spent
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
INNER JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status <> 'CANCELLED'
GROUP BY c.customer_id, c.full_name, c.city
HAVING SUM(oi.quantity * oi.item_price) > 4000.00
ORDER BY total_spent DESC;

-- Query B: Subquery to find products priced above their category average
SELECT 
    p.product_id,
    p.product_name,
    p.category,
    p.unit_price
FROM products p
WHERE p.unit_price > (
    SELECT AVG(p2.unit_price)
    FROM products p2
    WHERE p2.category = p.category
);

-- Query C: LEFT JOIN to identify customers who have not placed any orders yet
SELECT c.customer_id, c.full_name, c.email
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- 4. Reusable View for Category Revenue Reporting
CREATE OR REPLACE VIEW vw_category_revenue AS
SELECT 
    p.category,
    SUM(oi.quantity) AS units_sold,
    SUM(oi.quantity * oi.item_price) AS gross_revenue
FROM products p
INNER JOIN order_items oi ON p.product_id = oi.product_id
INNER JOIN orders o ON oi.order_id = o.order_id
WHERE o.status IN ('SHIPPED', 'DELIVERED')
GROUP BY p.category;

-- 5. Stored Procedure with Transaction & Stock Validation
DELIMITER //
CREATE PROCEDURE sp_place_order (
    IN p_customer_id INT,
    IN p_product_id INT,
    IN p_quantity INT
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10, 2);
    DECLARE v_new_order_id INT;

    START TRANSACTION;

    SELECT stock_quantity, unit_price INTO v_stock, v_price
    FROM products
    WHERE product_id = p_product_id
    FOR UPDATE;

    IF v_stock < p_quantity THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient product stock';
    ELSE
        INSERT INTO orders (customer_id, order_date, status)
        VALUES (p_customer_id, CURDATE(), 'PENDING');
        SET v_new_order_id = LAST_INSERT_ID();

        INSERT INTO order_items (order_id, product_id, quantity, item_price)
        VALUES (v_new_order_id, p_product_id, p_quantity, v_price);

        UPDATE products
        SET stock_quantity = stock_quantity - p_quantity
        WHERE product_id = p_product_id;

        COMMIT;
    END IF;
END //
DELIMITER ;
