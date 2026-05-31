# Featherflow Backend — Django REST API

**Featherflow** is a comprehensive poultry farm management platform built with Django REST Framework. This backend serves the Flutter mobile app and web dashboard.

## 🌟 Features

- ✅ **User & Auth** — Firebase authentication with PostgreSQL sync
- ✅ **Farm Management** — Farms, sheds, batches, mortality tracking
- ✅ **Role-Based Access Control** — 6 roles with permission system
- ✅ **Real-time WebSockets** — Django Channels for live updates
- ✅ **Soft Delete** — Non-destructive data archiving
- ✅ **Geolocation** — PostGIS for farm location tracking
- ✅ **Async Tasks** — Celery for background jobs
- 🔜 **ML Integration** — Disease detection API
- 🔜 **AI Chatbot** — WebSocket-based assistance
- 🔜 **Payment Gateway** — SSLCommerz & Stripe integration

## 📦 Tech Stack

| Component | Technology |
|-----------|------------|
| **Framework** | Django 4.2 + DRF 3.14 |
| **Database** | PostgreSQL + PostGIS |
| **Cache/Broker** | Redis |
| **Async Tasks** | Celery |
| **Real-time** | Django Channels |
| **Authentication** | Firebase Admin SDK + JWT |
| **API Format** | REST with standard envelope |
| **ORM** | Django ORM with soft delete |
| **Deployment** | Docker + Gunicorn |

## 🚀 Quick Start

### Prerequisites

- Python 3.11+
- PostgreSQL 15+ with PostGIS
- Redis 7+
- Docker & Docker Compose (optional)

### 1. Clone & Setup

```bash
# Clone backend
cd backend

# Create virtual environment
python -m venv venv

# Activate (Linux/Mac)
source venv/bin/activate

# Activate (Windows)
venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt
```

### 2. Configure Environment

```bash
# Copy example env
cp .env.example .env

# Edit .env with your values
nano .env
```

**Critical settings to update:**
- `SECRET_KEY` — Generate with: `python -c 'from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())'`
- `DB_*` — Your PostgreSQL credentials
- `FIREBASE_*` — Download from Firebase Console
- `SSLCOMMERZ_*` / `STRIPE_*` — Payment gateway keys

### 3. Initialize Database

```bash
# Run migrations
python manage.py migrate

# Create superuser
python manage.py createsuperuser

# Load role permissions (optional)
python manage.py loaddata fixtures/roles.json
```

### 4. Run Development Server

```bash
# Start Django
python manage.py runserver

# In another terminal, start Celery
celery -A featherflow_backend worker -l info

# In another terminal, start Celery Beat (optional)
celery -A featherflow_backend beat -l info
```

**Access:**
- API: http://localhost:8000/api/v1/
- Admin: http://localhost:8000/admin/
- Docs: http://localhost:8000/api/docs/ (when installed)

---

## 🐳 Docker Deployment

### Using Docker Compose

```bash
# Build & start services
docker-compose up -d

# Create superuser
docker-compose exec django python manage.py createsuperuser

# View logs
docker-compose logs -f django
```

Services started:
- **Django** → http://localhost:8000
- **PostgreSQL** → localhost:5432
- **Redis** → localhost:6379
- **Celery** → Running in background
- **Celery Beat** → Running in background

---

## 📁 Project Structure

```
backend/
├── featherflow_backend/          # Main project
│   ├── settings/
│   │   ├── base.py              # Common settings
│   │   ├── dev.py               # Development overrides
│   │   └── prod.py              # Production overrides
│   ├── apps/
│   │   ├── core/                # Base models & utilities
│   │   ├── auth_app/            # Authentication & users
│   │   ├── farm/                # Farm management (REFERENCE)
│   │   ├── feed/                # Feed management (TBD)
│   │   ├── disease_detection/   # ML disease scanning (TBD)
│   │   ├── chatbot/             # AI chatbot (TBD)
│   │   ├── payments/            # Payment processing (TBD)
│   │   ├── doctor/              # Doctor consultations (TBD)
│   │   ├── delivery/            # Delivery tracking (TBD)
│   │   ├── pharmacy/            # Pharmacy products (TBD)
│   │   ├── community/           # Blogging & community (TBD)
│   │   ├── research/            # Research papers (TBD)
│   │   ├── labor/               # Worker management (TBD)
│   │   └── admin/               # Admin & audit (TBD)
│   ├── utils/
│   │   ├── pagination.py
│   │   ├── exceptions.py
│   │   └── responses.py
│   ├── urls.py
│   ├── wsgi.py
│   ├── asgi.py
│   └── celery.py
├── manage.py
├── requirements.txt
├── Dockerfile
├── docker-compose.yml
├── .env.example
├── API_ENDPOINTS.md             # Complete API reference
└── README.md
```

---

## 🔐 Authentication Flow

### 1. Firebase Login (Client)
```
Flutter App → Firebase SDK → Firebase Auth
```

### 2. Token Exchange (Client to Backend)
```
POST /api/v1/auth/users/login/
Body: { firebase_uid, email, first_name, last_name, role }
Response: { user object + JWT tokens }
```

### 3. Subsequent Requests (Client)
```
GET /api/v1/farm/farms/
Header: Authorization: Bearer <jwt_access_token>
```

### 4. Token Refresh (Client)
When JWT expires:
```
POST /api/v1/auth/token/refresh/
Body: { refresh: <refresh_token> }
Response: { access: <new_access_token> }
```

---

## 📊 API Response Format

All responses follow this envelope:

```json
{
  "success": true/false,
  "data": {},
  "message": "Human-readable message",
  "errors": null or { "field": ["error details"] }
}
```

### Success Example (200)
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "name": "My Farm",
    "owner": "uuid",
    "created_at": "2024-01-15T10:00:00Z"
  },
  "message": "Farm created successfully",
  "errors": null
}
```

### Error Example (400)
```json
{
  "success": false,
  "data": null,
  "message": "Validation failed",
  "errors": {
    "name": ["This field is required."],
    "email": ["Enter a valid email address."]
  }
}
```

---

## 🔑 Key Models

### User
- `id` (UUID)
- `email` (unique)
- `firebase_uid` (Firebase ID)
- `role` (farmer, doctor, delivery, pharmacy, admin, laborer)
- `is_suspended`
- `login_count`
- `preferred_language`

### Farm
- `id` (UUID)
- `owner` (FK → User)
- `location` (GeoDjango Point)
- `total_capacity`
- `type_of_farm` (commercial, smallholder, research)

### Shed
- `id` (UUID)
- `farm` (FK → Farm)
- `capacity`
- `has_cooling_system`, `has_heating_system`, etc.

### Batch
- `id` (UUID)
- `shed` (FK → Shed)
- `batch_number` (unique per shed)
- `bird_type` (broiler, layer, breeder)
- `total_birds`
- `status` (active, completed, culled, quarantined)

### MortalityLog
- `id` (UUID)
- `batch` (FK → Batch)
- `date`
- `count`
- `cause` (disease, predation, accident, culling, unknown)

---

## 🛠️ Common Tasks

### Create a Superuser
```bash
python manage.py createsuperuser
```

### Run Migrations
```bash
python manage.py migrate
```

### Make Migrations
```bash
python manage.py makemigrations
```

### Load Fixture Data
```bash
python manage.py loaddata fixtures/initial_data.json
```

### Run Tests
```bash
pytest
# or
python manage.py test
```

### Collect Static Files
```bash
python manage.py collectstatic --noinput
```

### Clear Cache
```bash
python manage.py clear_cache
```

### Monitor Celery
```bash
celery -A featherflow_backend events
```

---

## 📱 Flutter Integration

### 1. Add to `pubspec.yaml`

```yaml
dependencies:
  dio: ^5.3.0
  flutter_dotenv: ^5.1.0
  firebase_core: ^24.0.0
  firebase_auth: ^4.11.0
  get_storage: ^2.1.1

dev_dependencies:
  test: ^1.24.0
```

### 2. Create API Service

```dart
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiClient {
  late Dio _dio;
  
  ApiClient() {
    String baseUrl = dotenv.get('DJANGO_API_URL');
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: Duration(seconds: 10),
      receiveTimeout: Duration(seconds: 10),
    ));
    
    // Add interceptor for token
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        String? token = GetStorage().read('access_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          // Refresh token
        }
        return handler.next(error);
      },
    ));
  }
  
  Future<Response> get(String path) => _dio.get(path);
  Future<Response> post(String path, {required data}) => _dio.post(path, data: data);
  // ...
}
```

### 3. Use in UI

```dart
final apiClient = ApiClient();

// Register user
final response = await apiClient.post('/auth/users/register/', data: {
  'email': 'farmer@example.com',
  'first_name': 'John',
  'last_name': 'Doe',
  'role': 'farmer',
  'password': 'securepass123',
  'password_confirm': 'securepass123',
});

if (response.statusCode == 201) {
  final user = response.data['data'];
  print('User created: ${user['email']}');
}
```

See [API_ENDPOINTS.md](API_ENDPOINTS.md) for complete endpoint documentation.

---

## 🧪 Testing

### Run All Tests
```bash
pytest --verbose
```

### Run Specific App Tests
```bash
pytest featherflow_backend/apps/farm/tests/
```

### Run with Coverage
```bash
pytest --cov=featherflow_backend --cov-report=html
```

### Run in Docker
```bash
docker-compose exec django pytest
```

---

## 📝 Logging

Logs are written to:
- **Console** (development)
- **File** → `logs/django.log` (both)

Configure in [settings/base.py](featherflow_backend/settings/base.py):

```python
LOGGING = {
    'version': 1,
    'handlers': {
        'console': {...},
        'file': {'filename': 'logs/django.log'},
    },
}
```

---

## 🚀 Production Deployment

### 1. Update Settings
```bash
export DJANGO_SETTINGS_MODULE=featherflow_backend.settings.prod
export DEBUG=False
export ALLOWED_HOSTS=api.featherflow.com
export SECRET_KEY=<generate-new-key>
```

### 2. Run Migrations
```bash
python manage.py migrate --no-input
```

### 3. Collect Static Files
```bash
python manage.py collectstatic --noinput
```

### 4. Start with Gunicorn
```bash
gunicorn featherflow_backend.wsgi:application \
  --bind 0.0.0.0:8000 \
  --workers 4 \
  --worker-class sync \
  --timeout 120
```

### 5. Use with Nginx

```nginx
server {
    listen 80;
    server_name api.featherflow.com;

    location /static/ {
        alias /app/staticfiles/;
    }

    location /media/ {
        alias /app/media/;
    }

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

---

## 🐛 Troubleshooting

### PostgreSQL Connection Error
```
Error: could not translate host name "postgres" to address
```
**Solution:** Ensure PostgreSQL is running and `DB_HOST` is correct in `.env`

### PostGIS Extension Not Found
```
GDAL Library not found
```
**Solution:**
```bash
# Ubuntu/Debian
sudo apt-get install gdal-bin libgdal-dev

# macOS
brew install gdal
```

### Redis Connection Error
```
ConnectionError: Error 111 connecting to 127.0.0.1:6379
```
**Solution:** Start Redis: `redis-server` or use Docker

### Firebase Auth Error
```
Invalid Firebase token
```
**Solution:** Verify Firebase credentials in `.env` and ensure token hasn't expired

---

## 📚 Documentation

- [API Endpoints Reference](API_ENDPOINTS.md)
- [Django Documentation](https://docs.djangoproject.com/)
- [Django REST Framework](https://www.django-rest-framework.org/)
- [PostgreSQL PostGIS](https://postgis.net/)
- [Firebase Admin SDK](https://firebase.google.com/docs/database/admin/start)
- [Celery Documentation](https://docs.celeryproject.io/)

---

## 📋 Remaining Modules (TODO)

1. **Feed Management** — Feed types, schedules, consumption, stock, orders
2. **Disease Detection** — ML scanning, image storage, results tracking
3. **AI Chatbot** — WebSocket-based, PostgreSQL persistence
4. **Subscriptions & Payments** — Plans, transactions, webhooks
5. **Doctor Panel** — Consultations, prescriptions, vet visits
6. **Delivery Panel** — Orders, routes, real-time tracking
7. **Pharmacy Panel** — Products, orders, inventory
8. **Community & Blogging** — Posts, comments, groups
9. **Research Papers** — Articles, reviews, knowledge base
10. **Labor Management** — Workers, tasks, attendance, payments
11. **Admin & Audit** — Logs, tickets, alerts, suspensions, refunds
12. **Messaging & Alerts** — Firebase Realtime DB, FCM push notifications

Each module will follow the same architectural pattern as the **Farm** module (models → serializers → viewsets → URLs → tests).

---

## 🤝 Contributing

1. Create feature branch: `git checkout -b feature/new-feature`
2. Make changes and test locally
3. Run linter: `flake8 .`
4. Commit: `git commit -m "Add new feature"`
5. Push: `git push origin feature/new-feature`
6. Create Pull Request

---

## 📄 License

Proprietary — Featherflow Inc.

---

## 📞 Support

For issues or questions:
- Open GitHub issue
- Contact: dev@featherflow.com
- Documentation: [docs.featherflow.com](https://docs.featherflow.com)

---

**Built with ❤️ for farmers**
