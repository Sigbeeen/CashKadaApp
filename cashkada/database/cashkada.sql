-- cashkada database. Paste all of this into phpMyAdmin > SQL tab > Go.
CREATE DATABASE IF NOT EXISTS cashkada CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE cashkada;

CREATE TABLE users (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  full_name     VARCHAR(100)  NOT NULL,
  mobile        CHAR(10)      NOT NULL UNIQUE,
  password_hash VARCHAR(255)  NOT NULL,
  balance       DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  created_at    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE auth_tokens (
  token_hash CHAR(64) PRIMARY KEY,
  user_id    INT      NOT NULL,
  expires_at DATETIME NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE service_providers (
  id       INT AUTO_INCREMENT PRIMARY KEY,
  category VARCHAR(30) NOT NULL,
  name     VARCHAR(60) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE transactions (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  user_id      INT           NOT NULL,
  category     VARCHAR(30)   NOT NULL,
  title        VARCHAR(100)  NOT NULL,
  direction    ENUM('in','out') NOT NULL,
  amount       DECIMAL(12,2) NOT NULL,
  reference_no VARCHAR(50)   NULL,
  note         VARCHAR(120)  NULL,
  status       VARCHAR(20)   NOT NULL DEFAULT 'Completed',
  created_at   TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX (user_id, created_at)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payment_requests (
  transaction_id           CHAR(36)     PRIMARY KEY,
  requester_id             INT          NOT NULL,
  provider_id              INT          NOT NULL,
  reference_no             VARCHAR(50)  NOT NULL,
  amount                   DECIMAL(12,2) NOT NULL,
  status                   ENUM('Pending','Completed','Expired') NOT NULL DEFAULT 'Pending',
  payer_id                 INT          NULL,
  completed_transaction_id INT          NULL UNIQUE,
  expires_at               DATETIME     NOT NULL,
  created_at               TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  completed_at             DATETIME     NULL,
  FOREIGN KEY (requester_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (provider_id) REFERENCES service_providers(id),
  FOREIGN KEY (payer_id) REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY (completed_transaction_id) REFERENCES transactions(id) ON DELETE SET NULL,
  INDEX (status, expires_at)
) ENGINE=InnoDB;

INSERT INTO service_providers (category, name) VALUES
('Mobile Load','Globe'),('Mobile Load','Smart'),('Mobile Load','DITO'),('Mobile Load','TNT'),
('Bill Payment','Meralco'),('Bill Payment','Maynilad'),('Bill Payment','Manila Water'),('Bill Payment','PLDT'),
('Online Shopping','Shopee'),('Online Shopping','Lazada'),
('QR Payment','QR Ph Merchant'),
('Government Services','SSS'),('Government Services','PhilHealth'),('Government Services','Pag-IBIG'),
('Other Services','School Fees'),('Other Services','Insurance'),('Other Services','Others');

-- Demo account:  mobile 9171234567   password password123
INSERT INTO users (id, full_name, mobile, password_hash, balance) VALUES
(1,'Demo User','9171234567','$2y$10$.90Bf8UROAvHlVzuLbtzWOG.7wSABiz.oxmSw45yyTcskCcGsVjyW',11850.00);

INSERT INTO transactions (user_id, category, title, direction, amount, created_at) VALUES
(1,'Cash In','Allowance','in',9600.00,'2026-12-01 09:00:00'),
(1,'Online Shopping','Shopee Order','out',1250.00,'2026-12-02 10:00:00'),
(1,'Mobile Load','Globe Load','out',300.00,'2026-12-06 11:00:00'),
(1,'Bill Payment','Meralco Bill','out',1840.00,'2026-12-08 12:00:00'),
(1,'Send Money','Send to 9947418179','out',200.00,'2026-12-10 17:00:00');
