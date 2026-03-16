# CityZen - Civic Issue Reporting App

CityZen is a cross-platform application (Web/Mobile) designed to empower citizens to report and track civic issues such as potholes, garbage dumps, and street light failures. It connects residents directly with urban maintenance data.

## 🚀 Features

- **User Authentication**: Secure register/login system.
- **Issue Reporting**: Submit reports with descriptions, geolocation (lat/long), and media attachments (photos/videos).
- **Live Dashboard**: View a map of reported issues in your area.
- **Track Status**: Monitor the progress of submitted reports (Pending/Resolved).
- **Responsive Design**: Works perfectly on both web and mobile browsers.

## 🛠️ Tech Stack

### Frontend
- **Framework**: Flutter
- **Language**: Dart
- **State Management**: Provider / Local State
- **Key Packages**: `google_maps_flutter`, `http`, `image_picker`

### Backend
- **Framework**: Flask (Python)
- **Database**: MySQL
- **Authentication**: JWT (JSON Web Tokens)
- **CORS**: Enabled for seamless frontend-backend communication

## 📂 Project Structure

```text
civic_app_merged/
├── backend/            # Flask API & Database logic
│   ├── routes/         # Auth and Report endpoints
│   ├── models/         # Database schemas
│   ├── uploads/        # (Ignored) Media storage
│   ├── .env            # (Ignored) Environment variables
│   └── app.py          # Entry point
└── frontend/           # Flutter Web/Mobile app
    ├── lib/            # Dart source code
    │   ├── config.dart # API configurations
    │   └── main.dart   # App entry point
    └── web/            # Web-specific assets
```

## ⚙️ Setup & Installation

### Backend
1. Navigate to `backend/`.
2. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
3. Set up your `.env` file with MySQL credentials:
   ```env
   MYSQL_HOST=localhost
   MYSQL_USER=your_user
   MYSQL_PASSWORD=your_password
   MYSQL_DB=civic_issue_db
   SECRET_KEY=your_secret_key
   ```
4. Run the server:
   ```bash
   python app.py
   ```

### Frontend
1. Navigate to `frontend/`.
2. Get packages:
   ```bash
   flutter pub get
   ```
3. Update `lib/config.dart` with your backend URL.
4. Run the app:
   ```bash
   flutter run -d chrome
   ```

## 📝 License

This project is licensed under the MIT License.
