-- mysql/init.sql
CREATE DATABASE IF NOT EXISTS vulnerable_db;
USE vulnerable_db;

-- Users table
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100),
    role VARCHAR(20) DEFAULT 'user',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert sample data
INSERT INTO users (username, password, email, role) VALUES
('admin', 'admin_hash', 'admin@example.com', 'admin'),
('john', 'password123', 'john@example.com', 'user'),
('jane', 'qwerty', 'jane@example.com', 'user'),
('alice', 'alice123', 'alice@example.com', 'user'),
('bob', 'bob123', 'bob@example.com', 'user');

-- Products table for demo
CREATE TABLE IF NOT EXISTS products (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    description TEXT
);

INSERT INTO products (name, price, description) VALUES
('Laptop', 999.99, 'High-performance laptop'),
('Mouse', 29.99, 'Wireless mouse'),
('Keyboard', 79.99, 'Mechanical keyboard');

-- Logs table
CREATE TABLE IF NOT EXISTS access_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    ip VARCHAR(45),
    endpoint VARCHAR(255),
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create a user for the applications
CREATE USER IF NOT EXISTS 'vuln_user'@'%' IDENTIFIED BY 'vuln_pass';
GRANT ALL PRIVILEGES ON vulnerable_db.* TO 'vuln_user'@'%';
FLUSH PRIVILEGES;