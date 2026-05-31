# Featherflow Backend - Setup & Installation Guide

This guide will walk you through setting up the Featherflow Django backend for development and production.

## 📋 Table of Contents

1. [Prerequisites](#prerequisites)
2. [Local Development Setup](#local-development-setup)
3. [Database Configuration](#database-configuration)
4. [Firebase Setup](#firebase-setup)
5. [Docker Setup](#docker-setup)
6. [Running the Application](#running-the-application)
7. [Testing](#testing)
8. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### System Requirements

- **Python**: 3.11+
- **Node.js**: 18+ (optional, for frontend development)
- **PostgreSQL**: 15+ with PostGIS
- **Redis**: 7+
- **Git**: 2.0+

### Python Environment

- Virtual environment manager (venv, pyenv, or conda)
- pip 23.0+

### External Services (for production)

- Firebase Project (free tier available)
- Payment Gateway Account (SSLCommerz or Stripe)
- Email Service (Gmail SMTP or similar)
- ML Service (if using disease detection)

---

## Local Development Setup

### 1. Clone the Repository

```bash
# Clone the full Featherflow project
git clone <repository-url>
cd Featherflow-main/backend

# Or navigate to existing backend folder
cd c:\Feather flow frontend\Featherflow-main\backend
```

### 2. Create Virtual Environment

#### On Windows
```powershell
# Create virtual environment
python -m venv venv

# Activate virtual environment
venv\Scripts\activate

# Verify activation (should show (venv) prefix)
python --version
```

#### On macOS/Linux
```bash
# Create virtual environment
python3 -m venv venv

# Activate virtual environment
source venv/bin/activate

# Verify activation
python --version
```

### 3. Install Dependencies

```bash
# Upgrade pip
pip install --upgrade pip setuptools wheel

# Install required packages
pip install -r requirements.txt

# Verify installation
python -c "import django; print(f'Django {django.get_version()}')"
```

### 4. Create .env File

```bash
# Copy example environment file
cp .env.example .env

# Edit .env with your values
# On Windows: notepad .env
# On macOS/Linux: nano .env
```

### 5. Configure Environment Variables

Edit `.env` and update these critical values:

```env
# Generate a new SECRET_KEY
SECRET_KEY=<generate-new-key>

# Database (local PostgreSQL)
DB_HOST=localhost
DB_PORT=5432
DB_NAME=featherflow
DB_USER=postgres
DB_PASSWORD=your_password

# Redis
REDIS_HOST=127.0.0.1
REDIS_PORT=6379

# Django
DEBUG=True
DJANGO_SETTINGS_MODULE=featherflow_backend.settings.dev
ALLOWED_HOSTS=localhost,127.0.0.1,0.0.0.0

# Firebase (get from Firebase Console)
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_PRIVATE_KEY_ID=your-key-id
FIREBASE_PRIVATE_KEY=your-private-key
FIREBASE_CLIENT_EMAIL=your-email@iam.gserviceaccount.com
FIREBASE_CLIENT_ID=your-client-id
FIREBASE_STORAGE_BUCKET=your-bucket.appspot.com
```

**Generate SECRET_KEY:**
```bash
python -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())"
```

---

## Database Configuration

### PostgreSQL Setup

#### On Windows

1. **Download PostgreSQL 15**
   - Visit https://www.postgresql.org/download/windows/
   - Run installer
   - Remember the password for `postgres` user

2. **Install PostGIS Extension**
   ```powershell
   # Using PostgreSQL Stack Builder (recommended during installation)
   # Or manually:
   # 1. Download PostGIS from https://postgis.net/windows/
   # 2. Run installer
   ```

3. **Verify Installation**
   ```powershell
   # Should open PostgreSQL prompt
   psql -U postgres
   
   # In PostgreSQL:
   \l  # List databases
   \q  # Quit
   ```

#### On macOS

```bash
# Using Homebrew
brew install postgresql@15
brew install postgis

# Start PostgreSQL
brew services start postgresql@15

# Verify
psql --version
```

#### On Linux (Ubuntu/Debian)

```bash
# Install PostgreSQL and PostGIS
sudo apt-get update
sudo apt-get install postgresql-15 postgresql-15-postgis
postgresql-15-postgis-scripts

# Start PostgreSQL
sudo systemctl start postgresql

# Verify
sudo -u postgres psql --version
```

### Create Database

```bash
# Connect to PostgreSQL as admin
psql -U postgres -h localhost

# Run SQL commands:
CREATE DATABASE featherflow;
CREATE DATABASE featherflow_test;
CREATE EXTENSION postgis;
\c featherflow
CREATE EXTENSION postgis;
\c featherflow_test
CREATE EXTENSION postgis;

# Verify
\l  # List all databases
\q  # Exit
```

Or using Django:

```bash
# Django will create database during migration (see next step)
python manage.py migrate
```

### Run Migrations

```bash
# In the backend directory with venv activated
cd backend

# Run all migrations
python manage.py migrate

# You should see output like:
# Running migrations:
#   Applying core.0001_initial... OK
#   Applying auth_app.0001_initial... OK
#   Applying farm.0001_initial... OK
```

### Create Superuser

```bash
python manage.py createsuperuser

# You'll be prompted:
# Email address: admin@featherflow.com
# First name: Admin
# Last name: User
# Password: (create secure password)
# Password (again): (confirm)
```

---

## Firebase Setup

### 1. Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click **Add Project**
3. Name: `Featherflow` (or your preference)
4. Enable Google Analytics (optional)
5. Click **Create Project**

### 2. Create Service Account

1. In Firebase Console, go to **Project Settings** (gear icon)
2. Click **Service Accounts** tab
3. Click **Generate New Private Key**
4. Save the JSON file
5. Copy values to `.env`:
   - `project_id`
   - `private_key_id`
   - `private_key` (replace `\n` with actual newlines in `.env`)
   - `client_email`
   - `client_id`

### 3. Set up Authentication

1. In Firebase Console, go to **Authentication**
2. Click **Get Started**
3. Enable **Email/Password** sign-in provider
4. Enable **Google** sign-in provider (optional)
5. Configure OAuth consent screen if using Google

### 4. Set up Realtime Database (for later modules)

1. In Firebase Console, go to **Realtime Database**
2. Click **Create Database**
3. Select your region and security rules

### 5. Set up Storage (for image uploads)

1. In Firebase Console, go to **Storage**
2. Click **Get Started**
3. Set security rules to allow authenticated uploads

---

## Docker Setup

### Prerequisites

- [Docker](https://www.docker.com/get-started) installed
- [Docker Compose](https://docs.docker.com/compose/install/) installed

### Running with Docker

```bash
# Navigate to backend directory
cd backend

# Build images and start services
docker-compose up -d

# Check if services are running
docker-compose ps

# View logs
docker-compose logs -f django

# Create superuser in container
docker-compose exec django python manage.py createsuperuser

# Run migrations
docker-compose exec django python manage.py migrate

# Initialize role permissions
docker-compose exec django python manage.py init_permissions

# Access application
# Django: http://localhost:8000
# Admin: http://localhost:8000/admin
# PostgreSQL: localhost:5432
# Redis: localhost:6379
```

### Stopping Services

```bash
# Stop all services
docker-compose down

# Stop and remove volumes (WARNING: deletes data!)
docker-compose down -v
```

### Troubleshooting Docker

```bash
# View service logs
docker-compose logs django
docker-compose logs postgres
docker-compose logs redis

# Rebuild images
docker-compose build --no-cache

# Remove all containers and images
docker-compose down -v
docker system prune -a
```

---

## Running the Application

### Start All Services (Local)

#### Terminal 1 - Django Development Server

```bash
# Activate virtual environment
source venv/bin/activate  # macOS/Linux
# or
venv\Scripts\activate  # Windows

# Run development server
python manage.py runserver

# Output:
# Starting development server at http://127.0.0.1:8000/
```

#### Terminal 2 - Redis

```bash
# Start Redis
redis-server

# On macOS with Homebrew:
redis-cli

# On Windows with WSL:
wsl redis-server
```

#### Terminal 3 - Celery Worker

```bash
# Activate virtual environment
source venv/bin/activate

# Start Celery worker
celery -A featherflow_backend worker -l info
```

#### Terminal 4 - Celery Beat (optional)

```bash
# Activate virtual environment
source venv/bin/activate

# Start Celery beat
celery -A featherflow_backend beat -l info
```

### Access Points

- **API**: http://localhost:8000/api/v1/
- **Django Admin**: http://localhost:8000/admin/
- **API Documentation** (if installed): http://localhost:8000/api/docs/

### First Time Setup

```bash
# 1. Create superuser
python manage.py createsuperuser

# 2. Initialize role permissions
python manage.py init_permissions

# 3. Load example data (optional)
python manage.py loaddata fixtures/initial_data.json

# 4. Create test user
python manage.py shell
>>> from django.contrib.auth import get_user_model
>>> User = get_user_model()
>>> User.objects.create_user(
...     email='farmer@test.com',
...     password='testpass123',
...     first_name='Test',
...     last_name='Farmer',
...     role='farmer'
... )
>>> exit()
```

---

## Testing

### Run All Tests

```bash
# Activate virtual environment
source venv/bin/activate

# Run all tests
pytest

# Or with verbose output
pytest -v

# Run specific test file
pytest featherflow_backend/apps/farm/tests/test_api.py

# Run specific test class
pytest featherflow_backend/apps/farm/tests/test_api.py::FarmAPITestCase

# Run specific test method
pytest featherflow_backend/apps/farm/tests/test_api.py::FarmAPITestCase::test_create_farm
```

### Test with Coverage

```bash
# Generate coverage report
pytest --cov=featherflow_backend --cov-report=html

# View report
open htmlcov/index.html  # macOS
# or
start htmlcov/index.html  # Windows
```

### Run Tests in Docker

```bash
docker-compose exec django pytest -v
```

---

## Troubleshooting

### PostgreSQL Connection Error

**Error:** `could not translate host name "postgres" to address`

**Solution:**
```bash
# Check PostgreSQL is running
psql -U postgres -h localhost

# Update .env
DB_HOST=localhost  # not "postgres" for local dev
DB_PORT=5432

# Restart Django server
python manage.py runserver
```

### PostGIS Extension Not Installed

**Error:** `GDAL Library not found` or `Could not find psycopg2_c`

**Solution:**
```bash
# macOS
brew install gdal

# Ubuntu/Debian
sudo apt-get install gdal-bin libgdal-dev

# Windows (use PostGIS installer)

# Then reinstall psycopg2
pip install --force-reinstall psycopg2-binary
```

### Redis Connection Error

**Error:** `ConnectionError: Error 111 connecting to 127.0.0.1:6379`

**Solution:**
```bash
# Check if Redis is running
redis-cli ping

# Start Redis
redis-server

# On macOS with Homebrew
brew services start redis
```

### Firebase Authentication Error

**Error:** `Invalid Firebase token` or `Firebase not configured`

**Solution:**
```bash
# Check Firebase credentials in .env
# Make sure FIREBASE_PRIVATE_KEY has actual newlines (not \n)
# Test connection:
python manage.py shell
>>> import firebase_admin
>>> from firebase_admin import credentials
>>> # Should not raise an error
```

### Port Already in Use

**Error:** `Address already in use`

**Solution:**
```bash
# Find process using port 8000
lsof -i :8000  # macOS/Linux
netstat -ano | findstr :8000  # Windows

# Kill the process
kill -9 <PID>  # macOS/Linux
taskkill /PID <PID> /F  # Windows
```

### Module Not Found

**Error:** `ModuleNotFoundError: No module named 'xyz'`

**Solution:**
```bash
# Ensure virtual environment is activated
source venv/bin/activate

# Reinstall requirements
pip install -r requirements.txt

# Check installation
pip list
```

---

## Environment Configuration Summary

### Development (.env)

```env
DEBUG=True
SECRET_KEY=your-secret-key
DJANGO_SETTINGS_MODULE=featherflow_backend.settings.dev
ALLOWED_HOSTS=localhost,127.0.0.1

DB_HOST=localhost
DB_PORT=5432
DB_NAME=featherflow
DB_USER=postgres
DB_PASSWORD=your_password

REDIS_HOST=127.0.0.1
REDIS_PORT=6379
```

### Production (.env)

```env
DEBUG=False
SECRET_KEY=<generate-new-production-key>
DJANGO_SETTINGS_MODULE=featherflow_backend.settings.prod
ALLOWED_HOSTS=api.featherflow.com,www.featherflow.com

DB_HOST=<database-url>
DB_PORT=5432
DB_NAME=featherflow
DB_USER=<secure-user>
DB_PASSWORD=<strong-password>

REDIS_HOST=<redis-url>
REDIS_PORT=6379

SECURE_SSL_REDIRECT=True
SESSION_COOKIE_SECURE=True
CSRF_COOKIE_SECURE=True
```

---

## Next Steps

1. ✅ **Backend Setup** — You are here
2. **Create First Farm** — Test the API
3. **Flutter Integration** — Connect mobile app
4. **Deploy to Production** — Use Docker + hosting service
5. **Add Remaining Modules** — Feed, Disease, Chatbot, etc.

---

## Useful Commands

```bash
# View all management commands
python manage.py help

# Check Django setup
python manage.py check

# Create new app
python manage.py startapp app_name

# Make migrations
python manage.py makemigrations

# View migration SQL
python manage.py sqlmigrate app_name 0001

# Django shell
python manage.py shell

# Create fixtures
python manage.py dumpdata app_name > fixtures/app_data.json

# Load fixtures
python manage.py loaddata fixtures/app_data.json

# Clear cache
python manage.py clear_cache

# View site
python manage.py runserver 0.0.0.0:8000  # Make visible on network
```

---

## Documentation Links

- [Django Docs](https://docs.djangoproject.com/)
- [Django REST Framework](https://www.django-rest-framework.org/)
- [PostgreSQL Docs](https://www.postgresql.org/docs/)
- [PostGIS Docs](https://postgis.net/documentation/)
- [Firebase Admin SDK](https://firebase.google.com/docs/database/admin/start)
- [Celery Docs](https://docs.celeryproject.io/)
- [Docker Docs](https://docs.docker.com/)

---

## Support

For issues:
1. Check [README.md](README.md) for general info
2. See [API_ENDPOINTS.md](API_ENDPOINTS.md) for endpoint reference
3. Check [Troubleshooting](#troubleshooting) section above
4. Open an issue on GitHub
5. Contact: dev@featherflow.com

---

**Happy coding! 🚀**
