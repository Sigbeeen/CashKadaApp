<?php
// cashkada API. Call as: index.php?action=login
// Every reply looks like: {"success":bool,"message":string,"data":object|null}

header('Content-Type: application/json; charset=utf-8');
date_default_timezone_set('Asia/Manila');

function reply($success, $message, $data = null, $code = 200) {
    http_response_code($code);
    echo json_encode(['success' => $success, 'message' => $message, 'data' => $data]);
    exit;
}
function fail($message, $code = 422) { reply(false, $message, null, $code); }

function db() {
    static $pdo = null;
    if ($pdo) return $pdo;
    $env = parse_ini_file(__DIR__ . '/../.env', false, INI_SCANNER_RAW);
    $pdo = new PDO(
        "mysql:host={$env['DB_HOST']};port={$env['DB_PORT']};dbname={$env['DB_NAME']};charset=utf8mb4",
        $env['DB_USER'], $env['DB_PASS'],
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]
    );
    $pdo->exec("SET time_zone = '+08:00'");
    return $pdo;
}
function query($sql, $params = []) {
    $st = db()->prepare($sql);
    $st->execute($params);
    return $st;
}

function input($key) {
    static $body = null;
    if ($body === null) $body = json_decode(file_get_contents('php://input'), true) ?: [];
    $v = $body[$key] ?? '';
    return is_scalar($v) ? trim((string) $v) : '';
}
function mobileInput($key) {
    $m = preg_replace('/\D/', '', input($key));
    $m = preg_replace('/^(63|0)(?=9\d{9}$)/', '', $m);
    if (!preg_match('/^9\d{9}$/', $m)) fail('Enter a valid mobile number, like 9171234567.');
    return $m;
}
function amountInput() {
    $a = input('amount');
    if (!preg_match('/^\d{1,5}(\.\d{1,2})?$/', $a) || (float) $a <= 0 || (float) $a > 50000)
        fail('Enter an amount from 0.01 to 50,000.');
    return $a;
}

function issueToken($userId) {
    $token = bin2hex(random_bytes(32));
    query('INSERT INTO auth_tokens VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 30 DAY))',
        [hash('sha256', $token), $userId]);
    return $token;
}
function currentUserId() {
    $token = $_SERVER['HTTP_X_AUTH_TOKEN'] ?? '';
    $id = query('SELECT user_id FROM auth_tokens WHERE token_hash = ? AND expires_at > NOW()',
        [hash('sha256', $token)])->fetchColumn();
    if (!$id) fail('Please log in again.', 401);
    return (int) $id;
}
function addTransaction($userId, $category, $title, $direction, $amount, $ref = null, $note = null) {
    query('INSERT INTO transactions (user_id, category, title, direction, amount, reference_no, note)
           VALUES (?,?,?,?,?,?,?)', [$userId, $category, $title, $direction, $amount, $ref, $note]);
}
// Subtracts only if the balance is enough, so it can never go below zero.
function deduct($userId, $amount) {
    $st = query('UPDATE users SET balance = balance - ? WHERE id = ? AND balance >= ?',
        [$amount, $userId, $amount]);
    if ($st->rowCount() !== 1) { db()->rollBack(); fail('Insufficient balance.'); }
}
function paymentTransactionId() {
    $bytes = random_bytes(16);
    $bytes[6] = chr((ord($bytes[6]) & 0x0f) | 0x40);
    $bytes[8] = chr((ord($bytes[8]) & 0x3f) | 0x80);
    $hex = bin2hex($bytes);
    return substr($hex, 0, 8) . '-' . substr($hex, 8, 4) . '-' .
        substr($hex, 12, 4) . '-' . substr($hex, 16, 4) . '-' .
        substr($hex, 20, 12);
}

try {
    $action = $_GET['action'] ?? '';
    $reads = ['dashboard'];
    if ($_SERVER['REQUEST_METHOD'] !== (in_array($action, $reads) ? 'GET' : 'POST'))
        fail('Method not allowed.', 405);

    switch ($action) {
        case 'register':
            $name = input('full_name');
            $mobile = mobileInput('mobile');
            $password = input('password');
            if ($name === '' || strlen($name) > 100) fail('Enter your full name.');
            if (strlen($password) < 8) fail('Password must be at least 8 characters.');
            if (query('SELECT 1 FROM users WHERE mobile = ?', [$mobile])->fetchColumn())
                fail('That mobile number is already registered.');
            db()->beginTransaction();
            query('INSERT INTO users (full_name, mobile, password_hash, balance) VALUES (?,?,?,1000)',
                [$name, $mobile, password_hash($password, PASSWORD_DEFAULT)]);
            $id = db()->lastInsertId();
            addTransaction($id, 'Cash In', 'Welcome demo balance', 'in', 1000);
            $token = issueToken($id);
            db()->commit();
            reply(true, 'Account created.', ['token' => $token]);

        case 'login':
            $mobile = mobileInput('mobile');
            $user = query('SELECT id, password_hash FROM users WHERE mobile = ?', [$mobile])->fetch();
            if (!$user || !password_verify(input('password'), $user['password_hash']))
                fail('Wrong mobile number or password.', 401);
            reply(true, 'Logged in.', ['token' => issueToken($user['id'])]);

        case 'logout':
            currentUserId();
            query('DELETE FROM auth_tokens WHERE token_hash = ?', [hash('sha256', $_SERVER['HTTP_X_AUTH_TOKEN'])]);
            reply(true, 'Logged out.');

        case 'dashboard':
            $id = currentUserId();
            $user = query('SELECT full_name, mobile, balance FROM users WHERE id = ?', [$id])->fetch();
            $totals = query("SELECT COALESCE(SUM(IF(direction='in', amount, 0)),0) AS income,
                                    COALESCE(SUM(IF(direction='out', amount, 0)),0) AS spent
                             FROM transactions WHERE user_id = ?", [$id])->fetch();
            reply(true, 'OK', [
                'user' => $user,
                'income' => $totals['income'],
                'spent' => $totals['spent'],
                'transactions' => query('SELECT category, title, direction, amount, status, created_at
                    FROM transactions WHERE user_id = ? ORDER BY created_at DESC, id DESC LIMIT 100', [$id])->fetchAll(),
                'providers' => query('SELECT id, category, name FROM service_providers ORDER BY id')->fetchAll(),
            ]);

        case 'payment_request_create':
            $id = currentUserId();
            $amount = amountInput();
            $ref = input('reference_no');
            if ($ref === '' || strlen($ref) > 50) fail('Enter the account or reference number.');
            $provider = query('SELECT category, name FROM service_providers WHERE id = ?',
                [input('provider_id')])->fetch();
            if (!$provider) fail('Select a service provider.');

            $transactionId = paymentTransactionId();
            query('INSERT INTO payment_requests
                (transaction_id, requester_id, provider_id, reference_no, amount, expires_at)
                VALUES (?, ?, ?, ?, ?, DATE_ADD(NOW(), INTERVAL 15 MINUTE))',
                [$transactionId, $id, input('provider_id'), $ref, $amount]);
            $qrData = json_encode([
                'format' => 'cashkada.payment.v1',
                'transaction_id' => $transactionId,
                'reference_no' => $ref,
                'provider' => $provider['name'],
                'amount' => number_format((float) $amount, 2, '.', ''),
                'status' => 'Pending',
            ], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
            reply(true, 'Payment QR created. This is a simulated demo payment request.', [
                'transaction_id' => $transactionId,
                'reference_no' => $ref,
                'provider' => $provider['name'],
                'category' => $provider['category'],
                'amount' => number_format((float) $amount, 2, '.', ''),
                'status' => 'Pending',
                'expires_at' => query('SELECT expires_at FROM payment_requests WHERE transaction_id = ?',
                    [$transactionId])->fetchColumn(),
                'qr_data' => $qrData,
            ]);

        case 'payment_request_validate':
            currentUserId();
            $transactionId = input('transaction_id');
            if (!preg_match('/^[a-f0-9-]{36}$/', $transactionId)) fail('Invalid CashKada QR code.');
            $request = query('SELECT r.transaction_id, r.requester_id, r.reference_no, r.amount,
                    r.status, r.expires_at, p.name AS provider, p.category
                FROM payment_requests r
                JOIN service_providers p ON p.id = r.provider_id
                WHERE r.transaction_id = ?', [$transactionId])->fetch();
            if (!$request) fail('Payment request not found.', 404);
            if ($request['status'] === 'Pending' && strtotime($request['expires_at']) <= time()) {
                query("UPDATE payment_requests SET status = 'Expired'
                    WHERE transaction_id = ? AND status = 'Pending'", [$transactionId]);
                fail('This payment QR has expired. Ask the request creator for a new one.', 410);
            }
            if ($request['status'] !== 'Pending') fail('This payment request is already ' .
                strtolower($request['status']) . '.', 409);
            reply(true, 'Payment request verified by CashKada.', [
                'transaction_id' => $request['transaction_id'],
                'reference_no' => $request['reference_no'],
                'provider' => $request['provider'],
                'category' => $request['category'],
                'amount' => $request['amount'],
                'status' => $request['status'],
                'expires_at' => $request['expires_at'],
            ]);

        case 'payment_request_status':
            $id = currentUserId();
            $transactionId = input('transaction_id');
            if (!preg_match('/^[a-f0-9-]{36}$/', $transactionId)) fail('Invalid payment request ID.');
            $request = query('SELECT transaction_id, status, expires_at FROM payment_requests
                WHERE transaction_id = ? AND requester_id = ?', [$transactionId, $id])->fetch();
            if (!$request) fail('Payment request not found.', 404);
            if ($request['status'] === 'Pending' && strtotime($request['expires_at']) <= time()) {
                query("UPDATE payment_requests SET status = 'Expired'
                    WHERE transaction_id = ? AND status = 'Pending'", [$transactionId]);
                $request['status'] = 'Expired';
            }
            reply(true, 'Payment request status loaded.', [
                'transaction_id' => $request['transaction_id'],
                'status' => $request['status'],
                'expires_at' => $request['expires_at'],
            ]);

        case 'payment_request_confirm':
            $payerId = currentUserId();
            $transactionId = input('transaction_id');
            if (!preg_match('/^[a-f0-9-]{36}$/', $transactionId)) fail('Invalid CashKada QR code.');
            db()->beginTransaction();
            $request = query('SELECT r.transaction_id, r.requester_id, r.reference_no, r.amount,
                    r.status, r.expires_at, p.name AS provider, p.category
                FROM payment_requests r
                JOIN service_providers p ON p.id = r.provider_id
                WHERE r.transaction_id = ? FOR UPDATE', [$transactionId])->fetch();
            if (!$request) {
                db()->rollBack();
                fail('Payment request not found.', 404);
            }
            if ($request['status'] !== 'Pending') {
                db()->rollBack();
                fail('This payment request is already ' . strtolower($request['status']) . '.', 409);
            }
            if (strtotime($request['expires_at']) <= time()) {
                query("UPDATE payment_requests SET status = 'Expired'
                    WHERE transaction_id = ?", [$transactionId]);
                db()->commit();
                fail('This payment QR has expired. Ask the request creator for a new one.', 410);
            }
            if ((int) $request['requester_id'] === $payerId) {
                db()->rollBack();
                fail('Scan this QR with a different CashKada account.');
            }
            $debit = query('UPDATE users SET balance = balance - ?
                WHERE id = ? AND balance >= ?', [$request['amount'], $payerId, $request['amount']]);
            if ($debit->rowCount() !== 1) {
                db()->rollBack();
                fail('Insufficient balance.');
            }
            addTransaction($payerId, 'QR Payment', $request['provider'] . ' QR payment',
                'out', $request['amount'], $request['reference_no'],
                'QR transaction ' . $transactionId);
            $paymentTransactionId = db()->lastInsertId();
            query("UPDATE payment_requests SET status = 'Completed', payer_id = ?,
                    completed_transaction_id = ?, completed_at = NOW()
                WHERE transaction_id = ? AND status = 'Pending'",
                [$payerId, $paymentTransactionId, $transactionId]);
            db()->commit();
            reply(true, 'Demo payment confirmed. No real payment gateway was used.', [
                'transaction_id' => $transactionId,
                'status' => 'Completed',
                'provider' => $request['provider'],
                'amount' => $request['amount'],
            ]);

        case 'pay':
            $id = currentUserId();
            $amount = amountInput();
            $ref = input('reference_no');
            if ($ref === '' || strlen($ref) > 50) fail('Enter the account or reference number.');
            $p = query('SELECT category, name FROM service_providers WHERE id = ?', [input('provider_id')])->fetch();
            if (!$p) fail('Select a service provider.');
            $suffix = ['Mobile Load' => ' Load', 'Bill Payment' => ' Bill', 'Online Shopping' => ' Order'];
            db()->beginTransaction();
            deduct($id, $amount);
            addTransaction($id, $p['category'], $p['name'] . ($suffix[$p['category']] ?? ' Payment'), 'out', $amount, $ref);
            db()->commit();
            reply(true, 'Payment completed.');

        case 'send':
            $id = currentUserId();
            $to = mobileInput('mobile');
            $amount = amountInput();
            $note = input('note');
            if (strlen($note) > 120) fail('Note is too long.');
            $me = query('SELECT mobile FROM users WHERE id = ?', [$id])->fetchColumn();
            if ($me === $to) fail('You cannot send money to your own number.');
            db()->beginTransaction();
            deduct($id, $amount);
            addTransaction($id, 'Send Money', "Send to $to", 'out', $amount, $to, $note ?: null);
            // If the number belongs to a cashkada user, they receive the money.
            $other = query('SELECT id FROM users WHERE mobile = ?', [$to])->fetchColumn();
            if ($other) {
                query('UPDATE users SET balance = balance + ? WHERE id = ?', [$amount, $other]);
                addTransaction($other, 'Money Received', "From $me", 'in', $amount, $me, $note ?: null);
            }
            db()->commit();
            reply(true, 'Money sent.');

        default:
            fail('Unknown action.', 404);
    }
} catch (Throwable $e) {
    if (db_open_transaction()) db()->rollBack();
    error_log($e->getMessage());
    fail('Server error. Check that MySQL is running and the database is imported.', 500);
}

function db_open_transaction() {
    try { return db()->inTransaction(); } catch (Throwable $e) { return false; }
}
