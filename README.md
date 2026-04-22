# 🚀 Lumina AI: Blog Content Management System

Welcome to the **Lumina AI Blog CMS**! This project is a premium, AI-powered blogging platform built using **Flutter** and **Firebase**. 

This guide will help you get the project running on your computer in just a few minutes.

---

## 📋 Prerequisites (What you need first)

Before running the project, make sure you have the following installed:
1.  **Flutter SDK**: [Download here](https://docs.flutter.dev/get-started/install)
2.  **Git**: [Download here](https://git-scm.com/downloads)
3.  **VS Code** (Recommended) or Android Studio.

---

## 🚀 How to Run the Project (Step-by-Step)

Follow these simple steps to start the application:

### **Step 1: Download the Project**
Open your terminal (or Command Prompt) and run:
```bash
git clone https://github.com/YashModi2005/lumina_blog_cms.git
cd lumina_blog_cms
```

### **Step 2: Install Dependencies**
This will download all the necessary libraries (like Firebase, AI tools, and UI kits):
```bash
flutter pub get
```

### **Step 3: Connect to Firebase (Already Pre-Configured)**
The project already includes the `lib/firebase_options.dart` file. You don't need to do anything! It is connected to the project backend automatically.

### **Step 4: Launch the App**
Run the following command to start the app on your Chrome browser:
```bash
flutter run -d chrome
```
*(If you have an Android Emulator or iPhone Simulator open, just run `flutter run`)*

---

## 🔐 How to Log In (User Credentials)

Once the app starts, use these details to explore the features:

| Role | Email | Password | What can you do? |
| :--- | :--- | :--- | :--- |
| **Admin** | `admin123@gmail.com` | `123456` | Access AI Dashboard, Moderation, and AI Test Lab. |
| **Author** | `yashumodi2005@gmail.com` | `123456` | Write blogs and view AI summaries of other posts. |

---

## 🧠 Smart AI Features Guide

After logging in as **Admin**, here is how to test the AI:
1.  **Dashboard**: Look at the top "Neural Command Center" to see the platform's safety score.
2.  **Moderation**: Go to the "Content" tab to see AI-generated summaries of pending blogs.
3.  **AI Test Lab**: Go to the "AI Test Lab" in the sidebar. Type any text (try some "mean" words) to see how the AI catches them instantly!

---

## ☁️ Backend Access (Firebase Console)

The data is stored in the **Firebase Cloud**.
- **Users**: View all registered people in the `users` collection.
- **Blogs**: All stories are saved in the `blogs` collection.
- **Roles**: To make someone an Admin, change their `role` string to `admin` in Firestore.

---

## 🛠️ Project Structure (Simple Version)
- `lib/pages`: The different screens of the app.
- `lib/services`: The "Brain" of the app (Firebase & AI logic).
- `lib/widgets`: Small parts like buttons and cards.

---

## 👥 Authors
- **Yash Modi**
- **Nitya Modi**
- *GLS University*
