# cashkada

Flutter app + PHP API + MySQL. This is a school demo: no real money moves.

    database/cashkada.sql   database schema and sample data
    api/index.php           login, register, dashboard, pay, send, logout
    .env                    database settings
    mobileapp/              Flutter app

## Setup
Use Flutter 3.38.1 or later (Dart 3.10 or later) for the QR scanner and
sharing packages.
1. Put the `cashkada` folder inside `C:\xampp\htdocs\`.
2. In the XAMPP Control Panel, start **Apache** and **MySQL**.
3. Open http://localhost/phpmyadmin, open the **SQL** tab, paste all of
   `database/cashkada.sql`, and click **Go**. On an existing installation, also
   run `database/cashkada_qr_payments.sql` once to add the QR payment table.
4. Run `ipconfig` and copy your laptop's IPv4 address into
   `mobileapp/lib/config.dart`.
5. On the phone's browser open
   `http://YOUR-IP/cashkada/api/index.php?action=dashboard`.
   Seeing "Please log in again." means the phone can reach the server.
6. In a terminal:

       cd C:\xampp\htdocs\cashkada\mobileapp
       flutter create . --project-name cashkada --platforms=android
       flutter pub get
       flutter run

Demo login: **9171234567** / **password123**
New accounts start with a ₱1,000 demo balance.

## QR payment demo
The Pay screen can create a short-lived payment QR or retain the existing
immediate demo payment. A different logged-in CashKada account scans the QR;
the app fetches authoritative details from PHP and only debits that account
after an explicit confirmation. The server marks each request completed once
and writes the debit to transaction history. These are simulated wallet
transactions; no external payment gateway or real settlement is connected.
QR images can be saved in CashKada's app documents and shared using the
platform share sheet.

Android requests camera access through `mobile_scanner` when the scanner opens.
The Android manifest already includes camera and internet permissions. Local
HTTP access is enabled for this XAMPP demo only; use HTTPS and a production
network-security configuration before deployment.

## Troubleshooting
- **Cannot reach the server:** same Wi-Fi on both (not mobile data), correct IP,
  and allow Apache through Windows Firewall.
- **Server error:** MySQL is stopped, the SQL was not imported, or `.env` does
  not match your MySQL user and password.
