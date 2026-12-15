-- Run once on an existing CashKada database to enable demo QR payments.
USE cashkada;

CREATE TABLE IF NOT EXISTS payment_requests (
  transaction_id           CHAR(36)      PRIMARY KEY,
  requester_id             INT           NOT NULL,
  provider_id              INT           NOT NULL,
  reference_no             VARCHAR(50)   NOT NULL,
  amount                   DECIMAL(12,2) NOT NULL,
  status                   ENUM('Pending','Completed','Expired') NOT NULL DEFAULT 'Pending',
  payer_id                 INT           NULL,
  completed_transaction_id INT           NULL UNIQUE,
  expires_at               DATETIME      NOT NULL,
  created_at               TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  completed_at             DATETIME      NULL,
  FOREIGN KEY (requester_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (provider_id) REFERENCES service_providers(id),
  FOREIGN KEY (payer_id) REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY (completed_transaction_id) REFERENCES transactions(id) ON DELETE SET NULL,
  INDEX (status, expires_at)
) ENGINE=InnoDB;
