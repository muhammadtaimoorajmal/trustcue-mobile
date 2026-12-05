# TrustCue Local phpMyAdmin, DBeaver & Supabase Database Guide

This guide explains how **local phpMyAdmin (XAMPP MariaDB)**, **DBeaver**, and **Cloud Supabase (PostgreSQL 16)** work together in TrustCue so both local instructor review and production cloud persistence stay synchronized cleanly.

---

## 1. Architecture Clarification (MySQL/MariaDB vs. PostgreSQL & `.crt`/`.pem`)

1. **Local phpMyAdmin (`trustcue_local` on `127.0.0.1:3306`):**
   - XAMPP runs **MariaDB** (MySQL-compatible engine).
   - `database/mysql_phpmyadmin/trustcue_phpmyadmin.sql` mirrors TrustCue's 4 cloud domain tables (`profiles`, `ai_usage_quotas`, `ai_quota_reservations`, `synced_reports`), foreign keys (`ON DELETE CASCADE`), and synthetic summary rows so you can inspect schemas, relations (Designer tab), and sample data locally in phpMyAdmin.
2. **Cloud Supabase (`PostgreSQL 16`):**
   - Supabase runs **PostgreSQL 16** (not MySQL/MariaDB), using PostgreSQL-specific security primitives (`UUID`, `JSONB`, Row Level Security `FORCE ROW LEVEL SECURITY`, triggers, and `SECURITY DEFINER` RPCs) defined in `database/migrations/00001` through `00010`.
   - Because MySQL SQL syntax differs from PostgreSQL DDL/RLS syntax, Supabase uses the PostgreSQL migration scripts directly rather than importing a raw MariaDB dump.
3. **What the `.crt` / `.pem` file in DBeaver actually is:**
   - A `.pem` / `.crt` file is an **SSL Root CA Certificate** used to verify TLS encryption when **DBeaver** connects remotely to Cloud Supabase PostgreSQL (`sslmode=verify-ca`), *not* a data export file from phpMyAdmin.

---

## 2. How to Inspect Everything Locally in phpMyAdmin (Already Loaded!)

1. Start **Apache** and **MySQL** in XAMPP Control Panel (`3306`).
2. Open `http://localhost/phpmyadmin/` in your browser.
3. Click **`trustcue_local`** in the left sidebar:
   - View the 4 tables: `profiles`, `ai_quota_reservations`, `ai_usage_quotas`, `synced_reports`.
   - Open **More -> Designer** to show the foreign-key ER diagram to your instructor.
   - To re-import cleanly anytime, open **Import** in phpMyAdmin and choose `database/mysql_phpmyadmin/trustcue_phpmyadmin.sql`.

---

## 3. Manual Actions Required for Cloud Supabase & DBeaver

Because managed Supabase PostgREST forbids HTTP DDL execution and database passwords are kept private outside Git, complete these one-time manual steps in your browser / DBeaver:

### A. Complete Pending Cloud Migrations (`00009` & `00010`) on Supabase
1. Open [Supabase Studio SQL Editor](https://supabase.com/dashboard/project/yzqkmoqqvnhfmmrayfko/sql/new).
2. Open `database/migrations/HOSTED_MIGRATIONS_00009_00010.sql`, copy the entire file, paste it into the SQL Editor, and click **Run**.
3. Verify the preflight/result queries succeed (`profiles.avatar_path` added, private `avatars` bucket policies created, `ai_quota_reservations` and `reserve_ai_quota_v2` created).

### B. Connect DBeaver to Both Local phpMyAdmin & Cloud Supabase (Optional Viva/Demo View)
1. **Local MariaDB Connection in DBeaver:**
   - **New Connection -> MariaDB** -> Host: `localhost`, Port: `3306`, Database: `trustcue_local`, User: `root`, Password: *(blank on default XAMPP)*.
2. **Cloud Supabase Connection in DBeaver:**
   - In Supabase Dashboard -> **Project Settings -> Database**, download the **SSL Certificate** (`.crt` / `.pem` file).
   - Click **Connect** at the top of Supabase Dashboard and copy the **Session Pooler** or **Direct connection** host/port/user (`postgres` or `postgres.yzqkmoqqvnhfmmrayfko`).
   - In DBeaver: **New Connection -> PostgreSQL** -> enter Host, Port, Database (`postgres`), User, and your Supabase Database password -> open **SSL** tab -> enable SSL -> select the downloaded `.crt`/`.pem` certificate as Root Certificate -> **Test Connection -> Finish**.
   - You can now browse `public.profiles`, `public.ai_usage_quotas`, `public.ai_quota_reservations`, `public.synced_reports`, and `storage.objects` in DBeaver alongside local `trustcue_local`!
