# Echo - AI-Powered Blog Content Management System (CMS)

![Lumina AI](https://img.shields.io/badge/AI--Powered-Neural%20Governance-indigo?style=for-the-badge)
![Flutter](https://img.shields.io/badge/Flutter-3.0+-blue?style=for-the-badge&logo=flutter)
![Firebase](https://img.shields.io/badge/Backend-Firebase-orange?style=for-the-badge&logo=firebase)

**Echo** is a professional-grade blogging platform that uses **Artificial Intelligence** to automate content moderation. It helps administrators manage high volumes of content by providing smart summaries, safety audits, and neural platform reporting.

---

## 🔐 User Credentials (Test Accounts)

Use these accounts to explore all features of the platform:

| Role | Email Address | Password | Access Level |
| :--- | :--- | :--- | :--- |
| **Admin** | `admin123@gmail.com` | `123456` | Full Control (Dashboard, AI Lab, Moderation) |
| **Author** | `yashumodi2005@gmail.com` | `123456` | Create & Manage own stories |

> [!TIP]
> You can also create a **New Account** via the Sign-Up page. New accounts start as "User/Author" by default.

---

## 💻 How to Access & Run the Frontend (App)

The frontend is built with **Flutter**. Follow these simple steps to run it:

1.  **Install Flutter**: Ensure you have Flutter installed on your machine.
2.  **Get Packages**: Open your terminal in the project folder and run:
    ```bash
    flutter pub get
    ```
3.  **Run the App**:
    ```bash
    flutter run
    ```
    *   **For Web**: Use `flutter run -d chrome`
    *   **For Desktop**: Use `flutter run -d windows`

---

## ☁️ How to Access the Backend (Firebase)

The project is connected to **Firebase** for real-time data storage and authentication.

1.  **Database (Firestore)**:
    *   All blogs are stored in the `blogs` collection.
    *   All user profiles are stored in the `users` collection.
2.  **Authentication**:
    *   Manage and view all registered users in the Firebase Auth console.
3.  **Storage**:
    *   Blog cover images are stored securely in Firebase Cloud Storage.
4.  **Admin Setup**:
    *   To make any user an Admin, go to the `users` collection in Firestore and change their `role` field to `admin`.

---

## ✨ Smart AI Features (Neural Governance)

### 1. **AI Blog Summarizer** (For Readers & Admins)
- Click the **"✨ AI Summary"** button on any blog page.
- Logged-in users get a 4-bullet point summary of the content instantly.
- *Guest users will be prompted to login to unlock this feature.*

### 2. **Admin AI Command Center**
- **Neural Assistant**: A floating AI agent in the Admin Dashboard that answers questions about platform health.
- **Toxicity Audit**: Every post is scanned for "Red Flag" keywords. Risk is shown as a **Safety Score (0-100%)**.
- **AI Test Lab**: A dedicated environment for testing how the AI handles different levels of toxic content.

---

## 📂 Project Structure
- `lib/pages/`: All main screens (Home, Dashboard, AI Lab, etc.)
- `lib/services/`: Backend logic (Firebase service, AI Governance service).
- `lib/widgets/`: Reusable UI components (Action bars, AI Assistant bubble).
- `lib/auth/`: Login and Registration screens.

---

## 👥 Authors
- **Yash Modi**
- **Nitya Modi**
- *Semester VIII, iMSc.IT - GLS University*
