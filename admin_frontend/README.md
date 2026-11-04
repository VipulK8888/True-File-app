# 🛡️ TrueFile Police Admin Command Center (Web Dashboard)

An official law enforcement administrative web portal for **TrueFile**, built for Police Superintendents, Station House Officers (SHOs), and Investigating Officers (IOs) to manage digital First Information Reports (FIRs) filed under **Section 173 of Bharatiya Nagarik Suraksha Sanhita (B.N.S.S., 2023)** and **Bharatiya Nyaya Sanhita (BNS, 2023)**.

---

## ⚡ Quick Start

### 1. Prerequisites
- Node.js (v18+ recommended)
- Running TrueFile Flask Backend (`fir_backend/app.py` on `http://localhost:5000` or cloud)

### 2. Launch Development Server
```bash
cd admin_frontend
npm install
npm run dev
```
The dashboard will open automatically at **`http://localhost:3000`** (or port displayed in terminal).

### 3. Build for Production Deployment
```bash
npm run build
```
Generates an optimized static bundle in `admin_frontend/dist/` ready to host on Vercel, Netlify, Render, AWS S3, or Firebase Hosting.

---

## 👮 Default Police Administrator Credentials

| Field | Value |
| :--- | :--- |
| **Email** | `admin@police.com` |
| **Password** | `admin` |
| **Role** | `admin` (Police Administrator) |

> 💡 **Auto-Setup**: If running against a fresh MongoDB instance, click **"Autofill Default Admin Credentials"** or **"Initialize Admin in MongoDB"** directly on the login screen to seed the admin account.

---

## 🌟 Key Features

1. **📊 Police Command Center Overview**:
   - Real-time KPI metrics: Total FIRs, Pending Cases, Approved & Enacted, Rejected / Flagged.
   - Total Stolen / Damaged Property valuation ticker in INR (₹).
   - Crime category distribution charts according to BNS penal sections.
   - FIR resolution and processing rates.

2. **📋 Central FIR Registry**:
   - Live searchable and filterable database table.
   - Search by FIR ID, Complainant Name, Contact Number, Crime Category, BNS Section, or Station.
   - Status filters: `All`, `Pending`, `Approved`, `Rejected`.
   - One-click CSV export formatted for Police Headquarters / State Crime Records Bureau (SCRB).

3. **🔍 Comprehensive 15-Point Form IF-1 Dossier Modal**:
   - Complete investigation sheet covering complainant profile, occurrence timeline, exact crime locus, and distance from Police Station.
   - Legal charges and penal classification (BNS 2023).
   - Suspects particulars, vehicles, and weapons used.
   - Itemized stolen property with IMEI/serial numbers and valuations.
   - Direct download and preview of uploaded citizen evidence files (GridFS).
   - Instant access to official Police FIR PDFs (`/pdfs/<filename>`).
   - Official police endorsement editor: update verdict (`Approved`, `Rejected`), assign Investigating Officer (IO), and log official remarks.

4. **👥 Citizen Registry & KYC Verification**:
   - Directory of registered complainants.
   - Aadhaar / PAN profile verification status badges.
   - Cross-referenced FIR history per citizen.

5. **⚙️ System Diagnostics & Dual-Environment Support**:
   - Switch backend API endpoints seamlessly (`http://localhost:5000` ↔ cloud backend).
   - Real-time backend ping and connection status indicator.

