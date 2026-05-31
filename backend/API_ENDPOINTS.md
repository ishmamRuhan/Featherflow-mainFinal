# Featherflow Backend API Endpoints Cheat Sheet

This document provides a quick reference for all API endpoints available to the Flutter frontend.

## Base URL
```
http://localhost:8000/api/v1
```

## Response Envelope Format
All endpoints return responses in this format:
```json
{
  "success": true/false,
  "data": {},
  "message": "Success or error message",
  "errors": null or { "field": ["error details"] }
}
```

## Authentication
Most endpoints require authentication via Firebase ID token or JWT:
```
Authorization: Bearer <firebase_id_token_or_jwt>
```

## Status Codes
- `200` - OK
- `201` - Created
- `204` - No Content (deleted)
- `400` - Bad Request (validation errors)
- `401` - Unauthorized (not authenticated)
- `403` - Forbidden (no permission)
- `404` - Not Found
- `429` - Rate Limit Exceeded
- `500` - Server Error

---

## AUTH ENDPOINTS

### User Registration
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/auth/users/register/` | No | Register new user |

**Body:**
```json
{
  "email": "farmer@example.com",
  "first_name": "John",
  "last_name": "Doe",
  "phone_number": "01912345678",
  "role": "farmer",
  "password": "securepass123",
  "password_confirm": "securepass123"
}
```

### User Login (Firebase)
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/auth/users/login/` | No | Login with Firebase UID |

**Body:**
```json
{
  "firebase_uid": "firebase_uid_from_client",
  "email": "farmer@example.com",
  "first_name": "John",
  "last_name": "Doe",
  "role": "farmer"
}
```

### Get Current User
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/auth/users/me/` | Yes | Get current user details |

### List Users
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/auth/users/` | Yes | List all users (admin only) |

**Query Parameters:**
- `role` - Filter by role (farmer, doctor, delivery, etc.)
- `is_active` - Filter by active status (true/false)
- `search` - Search by email, name, phone
- `page` - Page number (default: 1)
- `page_size` - Results per page (default: 20, max: 100)

### Update User Profile
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| PATCH | `/auth/users/{id}/update_profile/` | Yes | Update user profile |

**Body:**
```json
{
  "first_name": "John",
  "last_name": "Doe",
  "phone_number": "01912345678",
  "bio": "Poultry farmer",
  "profile_picture_url": "https://...",
  "preferred_language": "en"
}
```

### Suspend User
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/auth/users/{id}/suspend/` | Yes | Suspend user (admin only) |

**Body:**
```json
{
  "reason": "Violation of terms"
}
```

### Unsuspend User
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/auth/users/{id}/unsuspend/` | Yes | Unsuspend user (admin only) |

---

## FARM ENDPOINTS

### List Farms
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/farms/` | Yes | List user's farms |

**Query Parameters:**
- `status` - Filter by status (active, inactive, pending)
- `type_of_farm` - Filter by farm type (commercial, smallholder)
- `search` - Search by name, address, city
- `page` - Page number
- `page_size` - Results per page

### Create Farm
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/farm/farms/` | Yes | Create new farm |

**Body:**
```json
{
  "name": "My Poultry Farm",
  "description": "Small-scale broiler farm",
  "location": {
    "type": "Point",
    "coordinates": [23.8103, 90.4125]
  },
  "address": "123 Farm Lane",
  "city": "Dhaka",
  "state": "Dhaka",
  "postal_code": "1207",
  "country": "Bangladesh",
  "total_area": 5000.00,
  "type_of_farm": "smallholder",
  "phone_number": "01912345678",
  "email": "farm@example.com"
}
```

### Get Farm Details
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/farms/{id}/` | Yes | Get detailed farm info with sheds |

### Update Farm
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| PATCH | `/farm/farms/{id}/` | Yes | Update farm details |

### Delete Farm (Soft Delete)
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/farm/farms/{id}/soft_delete/` | Yes | Soft delete farm |

### Get Farm Statistics
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/farms/{id}/statistics/` | Yes | Get farm statistics |

**Response:**
```json
{
  "success": true,
  "data": {
    "farm_id": "uuid",
    "farm_name": "My Farm",
    "total_sheds": 3,
    "total_capacity": 5000,
    "active_batches": 2,
    "created_at": "2024-01-15T10:00:00Z"
  }
}
```

---

## SHED ENDPOINTS

### List Sheds
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/sheds/` | Yes | List all sheds |

### Create Shed
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/farm/sheds/` | Yes | Create new shed |

**Body:**
```json
{
  "farm": "farm-uuid",
  "name": "Shed A",
  "shed_number": "SHED-001",
  "capacity": 5000,
  "construction_type": "open_sided",
  "ventilation_type": "natural",
  "has_cooling_system": false,
  "has_heating_system": true,
  "has_lighting_system": true,
  "has_water_system": true
}
```

### Get Shed Details
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/sheds/{id}/` | Yes | Get shed details |

### Update Shed
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| PATCH | `/farm/sheds/{id}/` | Yes | Update shed |

### Delete Shed (Soft Delete)
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/farm/sheds/{id}/soft_delete/` | Yes | Soft delete shed |

### Nested: List Sheds by Farm
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/farms/{farm_id}/sheds/` | Yes | List sheds in specific farm |

---

## BATCH ENDPOINTS

### List Batches
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/batches/` | Yes | List all batches |

### Create Batch
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/farm/batches/` | Yes | Create new batch |

**Body:**
```json
{
  "shed": "shed-uuid",
  "batch_number": "BATCH-2024-001",
  "bird_type": "broiler",
  "total_birds": 5000,
  "initial_birds": 5000,
  "start_date": "2024-01-15",
  "expected_end_date": "2024-02-15",
  "status": "active",
  "notes": "Good health at start"
}
```

### Get Batch Details
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/batches/{id}/` | Yes | Get batch details |

### Update Batch
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| PATCH | `/farm/batches/{id}/` | Yes | Update batch |

### Delete Batch (Soft Delete)
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/farm/batches/{id}/soft_delete/` | Yes | Soft delete batch |

### Nested: List Batches by Shed
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/sheds/{shed_id}/batches/` | Yes | List batches in shed |

---

## MORTALITY LOG ENDPOINTS

### List Mortality Logs
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/mortality-logs/` | Yes | List all mortality logs |

### Create Mortality Log
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/farm/mortality-logs/` | Yes | Record mortality |

**Body:**
```json
{
  "batch": "batch-uuid",
  "date": "2024-01-20",
  "count": 50,
  "cause": "disease",
  "description": "Suspected Newcastle disease",
  "suspected_disease": null
}
```

### Get Mortality Log
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/mortality-logs/{id}/` | Yes | Get mortality log details |

### Update Mortality Log
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| PATCH | `/farm/mortality-logs/{id}/` | Yes | Update mortality log |

### Delete Mortality Log
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/farm/mortality-logs/{id}/soft_delete/` | Yes | Delete mortality log |

### Nested: List Mortality Logs by Batch
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/batches/{batch_id}/mortality-logs/` | Yes | List mortality in batch |

---

## EQUIPMENT ENDPOINTS

### List Equipment
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/equipment/` | Yes | List all equipment |

### Create Equipment
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| POST | `/farm/equipment/` | Yes | Add equipment |

**Body:**
```json
{
  "farm": "farm-uuid",
  "name": "Automated Feeder System",
  "equipment_type": "feeder",
  "purchase_date": "2024-01-01",
  "last_maintenance_date": "2024-01-15",
  "next_maintenance_date": "2024-02-15",
  "status": "active",
  "cost": 15000.00,
  "notes": "Professional installation complete"
}
```

### Get Equipment Details
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| GET | `/farm/equipment/{id}/` | Yes | Get equipment details |

### Update Equipment
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| PATCH | `/farm/equipment/{id}/` | Yes | Update equipment |

### Delete Equipment
| Method | URL | Auth | Description |
|--------|-----|------|-------------|
| DELETE | `/farm/equipment/{id}/` | Yes | Delete equipment |

---

## ERROR EXAMPLES

### Validation Error (400)
```json
{
  "success": false,
  "data": null,
  "message": "Update failed",
  "errors": {
    "email": ["This field may not be blank."],
    "first_name": ["Ensure this field has at most 150 characters."]
  }
}
```

### Authentication Error (401)
```json
{
  "success": false,
  "data": null,
  "message": "Authentication failed",
  "errors": {}
}
```

### Permission Error (403)
```json
{
  "success": false,
  "data": null,
  "message": "You do not have permission to perform this action.",
  "errors": {}
}
```

### Not Found Error (404)
```json
{
  "success": false,
  "data": null,
  "message": "Not found.",
  "errors": {}
}
```

---

## PAGINATION

All list endpoints support pagination:

**Query Parameters:**
- `page` - Page number (starts from 1)
- `page_size` - Results per page (default: 20, max: 100)

**Response:**
```json
{
  "success": true,
  "data": {
    "count": 100,
    "next": "http://localhost:8000/api/v1/farm/farms/?page=2",
    "previous": null,
    "results": [...]
  }
}
```

---

## FILTERING & SEARCH

**Example: Filter by status**
```
GET /api/v1/farm/farms/?status=active
```

**Example: Search by name**
```
GET /api/v1/farm/farms/?search=my+farm
```

**Example: Combined**
```
GET /api/v1/farm/farms/?status=active&type_of_farm=smallholder&search=dhaka&page=1&page_size=20
```

---

## REMAINING MODULES TO IMPLEMENT

The following modules are not yet scaffolded:
1. Feed Management
2. Disease Detection with ML
3. AI Chatbot
4. Subscriptions & Payments
5. Doctor Panel
6. Delivery Panel
7. Pharmacy Panel
8. Blogging & Community
9. Articles & Research
10. Labor Management
11. Admin & Audit
12. Messaging & Alerts

Each will follow the same pattern as the Farm module.

---

## NOTES FOR FLUTTER INTEGRATION

### Base URL
Store the base URL in your Flutter `.env`:
```
DJANGO_API_URL=http://localhost:8000/api/v1
```

### Token Management
- On login, store both Firebase ID token and JWT in secure storage
- Use Firebase token for initial requests
- Backend will issue JWT for subsequent requests
- Implement automatic token refresh

### Dio Interceptor Example (Flutter)
```dart
final dio = Dio();
dio.interceptors.add(InterceptorsWrapper(
  onRequest: (options, handler) {
    final token = GetStorage().read('access_token');
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  },
  onError: (error, handler) {
    if (error.response?.statusCode == 401) {
      // Handle token refresh
    }
    return handler.next(error);
  },
));
```

### Error Handling
Always check the `success` field and handle `errors` object for validation errors.

---

Generated: 2024-01-15
Version: 1.0.0
