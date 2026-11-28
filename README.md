# 🌿 Nour — Nutrition & Client Management System

**Your Health, Our Priority.**

Nour is a nutrition and client management application designed to help nutrition specialists manage their clients, track their progress, organize follow-up visits, and maintain their health records through a clean and user-friendly interface.

## ✨ Features

- **Authentication & Authorization**
  - Secure user authentication.
  - Forgot password and password recovery.
  - Role-based access control (Admin & Staff).

- **Client Management**
  - Add, view, edit, and manage client profiles.
  - Store client information and health records.
  - View detailed client profiles.

- **Visit Management**
  - Create and manage examination and follow-up visits.
  - Record nutritional plans and client notes.
  - Organize visit information into dedicated sections.

- **Progress Tracking**
  - Track weight changes over time.
  - Visualize client progress through charts.
  - Record body measurements and InBody information.

- **User Management**
  - Admin dashboard for managing staff accounts.
  - Update user information and roles.
  - Delete user accounts with role-based restrictions.

- **Modern UI**
  - Clean and responsive interface.
  - Consistent green and mint visual identity.
  - Reusable UI components.

## 🛠️ Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform UI development |
| Dart | Application programming language |
| Supabase | Backend and database |
| Supabase Auth | Authentication |
| PostgreSQL | Database management |
| Supabase Edge Functions | Secure user management |
| BLoC / Cubit | State management |
| Git & GitHub | Version control |

## 🏗️ Project Structure

```text
lib/
├── Screens/
├── assets/
├── cubits/
├── models/
├── repositories/
├── services/
├── viewmodels/
├── widgets/
└── main.dart

supabase/
├── functions/
│   └── manage-user/
└── migrations/

```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- A Supabase account

### Installation

1. Clone the repository:

```bash
git clone https://github.com/AsmaaEltalawy/Nour.git
```

2. Navigate to the project directory:

```bash
cd Nour
```

3. Install dependencies:

```bash
flutter pub get
```

4. Configure your Supabase credentials in the application.

5. Run the application:

```bash
flutter run
```

## 🔐 Environment Configuration

Configure your Supabase project URL and publishable/anon key using your local configuration.

**Important:** Never commit service role keys, passwords, or other private credentials to GitHub.

## 🗄️ Database

Nour uses Supabase with PostgreSQL to manage application data.

The repository includes SQL migrations for database setup and account management.

## 👩‍💻 Developer

**Asmaa Hamdy**

Computer and Data Science Graduate | Flutter & Mobile Application Developer



<p align="center">
  Made with 💚 using Flutter
</p>
