# Module Development Template

This guide explains how to create new modules following the Featherflow backend architecture.

## 📋 Reference Architecture

The **Farm Module** (`featherflow_backend/apps/farm/`) is the reference implementation. All new modules should follow this exact structure:

```
module_name/
├── migrations/
│   └── __init__.py
├── tests/
│   ├── __init__.py
│   └── test_api.py
├── __init__.py
├── admin.py           # Django admin registration
├── apps.py            # App configuration
├── models.py          # Database models
├── serializers.py     # DRF serializers
├── permissions.py     # Custom permission classes
├── views.py           # ViewSets
├── urls.py            # URL routing
```

---

## 🔧 Step-by-Step Module Creation

### 1. Create App Directory

```bash
# Create app folder
mkdir -p featherflow_backend/apps/module_name/migrations
mkdir -p featherflow_backend/apps/module_name/tests

# Create init files
touch featherflow_backend/apps/module_name/__init__.py
touch featherflow_backend/apps/module_name/migrations/__init__.py
touch featherflow_backend/apps/module_name/tests/__init__.py
```

### 2. Create apps.py

```python
# featherflow_backend/apps/module_name/apps.py

from django.apps import AppConfig

class ModuleNameConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'featherflow_backend.apps.module_name'
    verbose_name = 'Module Display Name'
```

### 3. Create models.py

```python
# featherflow_backend/apps/module_name/models.py

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel, StatusChoices

User = get_user_model()

class MyModel(AuditedModel):
    """Description of model"""
    
    # Foreign Keys
    farm = models.ForeignKey(
        'farm.Farm',
        on_delete=models.PROTECT,
        related_name='my_models'
    )
    
    # Fields
    name = models.CharField(max_length=255)
    description = models.TextField(blank=True)
    status = models.CharField(
        max_length=20,
        choices=StatusChoices.choices,
        default=StatusChoices.ACTIVE
    )
    
    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['status']),
        ]
    
    def __str__(self):
        return self.name
```

**Key Points:**
- Inherit from `AuditedModel` for soft delete + audit tracking
- Use UUIDs for user PKs, BigAutoField elsewhere
- Always set `on_delete=PROTECT` for data integrity
- Add appropriate indexes
- Include descriptive Meta class

### 4. Create serializers.py

```python
# featherflow_backend/apps/module_name/serializers.py

from rest_framework import serializers
from featherflow_backend.apps.module_name.models import MyModel

class MyModelSerializer(serializers.ModelSerializer):
    """Serializer for MyModel"""
    
    farm_name = serializers.CharField(source='farm.name', read_only=True)
    
    class Meta:
        model = MyModel
        fields = [
            'id', 'farm', 'farm_name', 'name', 'description',
            'status', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']
```

**Key Points:**
- Include related object names as read-only fields
- Always include id, created_at, updated_at
- Mark created_at and updated_at as read-only
- Use source= for nested relationships

### 5. Create permissions.py

```python
# featherflow_backend/apps/module_name/permissions.py

from rest_framework import permissions
from featherflow_backend.apps.auth_app.authentication import RoleBasedPermission

class IsOwnerOrAdmin(permissions.BasePermission):
    """Check if user is owner or admin"""
    
    def has_object_permission(self, request, view, obj):
        if request.user.role == 'admin':
            return True
        
        # Check ownership through farm
        if hasattr(obj, 'farm'):
            return obj.farm.owner == request.user
        
        return False
```

**Key Points:**
- Create custom permission classes as needed
- Check role through `request.user.role`
- Use `RoleBasedPermission` for role-based access
- Apply permissions in ViewSet

### 6. Create views.py

```python
# featherflow_backend/apps/module_name/views.py

from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from django_filters import FilterSet, CharFilter
from featherflow_backend.apps.module_name.models import MyModel
from featherflow_backend.apps.module_name.serializers import MyModelSerializer
from featherflow_backend.apps.module_name.permissions import IsOwnerOrAdmin
from featherflow_backend.utils.responses import APIResponse

class MyModelFilter(FilterSet):
    """Filters for MyModel"""
    
    status = CharFilter(field_name='status')
    
    class Meta:
        model = MyModel
        fields = ['status']

class MyModelViewSet(viewsets.ModelViewSet):
    """ViewSet for MyModel"""
    
    serializer_class = MyModelSerializer
    permission_classes = [IsAuthenticated, IsOwnerOrAdmin]
    filterset_class = MyModelFilter
    search_fields = ['name', 'description']
    ordering_fields = ['created_at', 'name']
    ordering = ['-created_at']
    
    def get_queryset(self):
        """Return filtered queryset"""
        user = self.request.user
        
        if user.role == 'admin':
            return MyModel.objects.filter(is_deleted=False)
        
        # Filter by farm ownership
        return MyModel.objects.filter(
            farm__owner=user,
            is_deleted=False
        )
    
    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)
    
    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)
    
    @action(detail=True, methods=['post'])
    def soft_delete(self, request, pk=None):
        """Soft delete an object"""
        obj = self.get_object()
        obj.soft_delete()
        return APIResponse.success(
            MyModelSerializer(obj).data,
            'Object deleted'
        )
```

**Key Points:**
- Override `get_queryset()` to filter by user/role
- Use `perform_create()` to set created_by
- Use `perform_update()` to set updated_by
- Implement custom actions with `@action` decorator
- Use `APIResponse` utility for consistent responses

### 7. Create urls.py

```python
# featherflow_backend/apps/module_name/urls.py

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from rest_framework_nested import routers
from featherflow_backend.apps.module_name.views import MyModelViewSet

router = DefaultRouter()
router.register(r'my-models', MyModelViewSet, basename='mymodel')

app_name = 'module_name'

urlpatterns = [
    path('', include(router.urls)),
]
```

**Key Points:**
- Use DefaultRouter for standard CRUD
- Use NestedDefaultRouter for nested resources
- Set basename for reverse URL lookups
- Import ViewSet correctly

### 8. Create admin.py

```python
# featherflow_backend/apps/module_name/admin.py

from django.contrib import admin
from featherflow_backend.apps.module_name.models import MyModel

@admin.register(MyModel)
class MyModelAdmin(admin.ModelAdmin):
    list_display = ['name', 'farm', 'status', 'created_at']
    list_filter = ['status', 'created_at']
    search_fields = ['name', 'farm__name']
    readonly_fields = ['id', 'created_at', 'updated_at']
```

**Key Points:**
- Register models with @admin.register decorator
- Include relevant fields in list_display
- Set useful filters
- Make created_at/updated_at read-only

### 9. Create test_api.py

```python
# featherflow_backend/apps/module_name/tests/test_api.py

from rest_framework.test import APITestCase, APIClient
from rest_framework import status
from django.contrib.auth import get_user_model
from featherflow_backend.apps.module_name.models import MyModel
from featherflow_backend.apps.farm.models import Farm

User = get_user_model()

class MyModelAPITestCase(APITestCase):
    """Test cases for MyModel API"""
    
    def setUp(self):
        """Set up test data"""
        self.client = APIClient()
        
        self.user = User.objects.create_user(
            email='test@test.com',
            password='testpass',
            role='farmer'
        )
        
        self.farm = Farm.objects.create(
            name='Test Farm',
            owner=self.user,
            created_by=self.user,
        )
    
    def test_create_object(self):
        """Test creating an object"""
        self.client.force_authenticate(user=self.user)
        
        data = {
            'farm': self.farm.id,
            'name': 'Test Object',
            'description': 'Test description',
        }
        
        response = self.client.post('/api/v1/module/my-models/', data)
        
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(response.data['success'])
    
    def test_list_objects(self):
        """Test listing objects"""
        self.client.force_authenticate(user=self.user)
        
        response = self.client.get('/api/v1/module/my-models/')
        
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data['success'])
```

**Key Points:**
- Test CRUD operations
- Test permissions
- Test filtering
- Test error cases

### 10. Register in settings.py

Add to `featherflow_backend/settings/base.py`:

```python
LOCAL_APPS = [
    'featherflow_backend.apps.core',
    'featherflow_backend.apps.auth_app',
    'featherflow_backend.apps.farm',
    'featherflow_backend.apps.module_name',  # Add this
]
```

### 11. Add URLs to main urls.py

Add to `featherflow_backend/urls.py`:

```python
urlpatterns = [
    # ... existing URLs ...
    path('api/v1/module/', include('featherflow_backend.apps.module_name.urls')),
]
```

### 12. Create & Run Migrations

```bash
# Create migration file
python manage.py makemigrations module_name

# Apply migrations
python manage.py migrate module_name

# Verify
python manage.py migrate --list
```

---

## 📊 Model Design Guide

### Field Types

```python
# Numbers
count = models.PositiveIntegerField()
price = models.DecimalField(max_digits=10, decimal_places=2)

# Text
name = models.CharField(max_length=255)
description = models.TextField()
json_data = models.JSONField(default=dict)

# Date/Time
date = models.DateField()
created_at = models.DateTimeField(auto_now_add=True)
updated_at = models.DateTimeField(auto_now=True)

# File
file = models.FileField(upload_to='uploads/')
image = models.ImageField(upload_to='images/')

# Relationships
farm = models.ForeignKey('farm.Farm', on_delete=models.CASCADE)
tags = models.ManyToManyField('Tag')

# Geo
location = models.PointField()
```

### Choice Fields

```python
STATUS_CHOICES = [
    ('active', 'Active'),
    ('inactive', 'Inactive'),
]

status = models.CharField(
    max_length=20,
    choices=STATUS_CHOICES,
    default='active'
)
```

---

## 🔗 Relationships

### One-to-Many (ForeignKey)

```python
class Farm(models.Model):
    pass

class Shed(models.Model):
    farm = models.ForeignKey(Farm, on_delete=models.CASCADE, related_name='sheds')
```

### Many-to-Many

```python
class Tag(models.Model):
    pass

class Post(models.Model):
    tags = models.ManyToManyField(Tag, related_name='posts')
```

### One-to-One

```python
class UserProfile(models.Model):
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='profile')
```

---

## 🛠️ Common Utilities

### From Core

```python
from featherflow_backend.apps.core.models import AuditedModel, StatusChoices
```

### From Utils

```python
from featherflow_backend.utils.pagination import StandardResultsSetPagination
from featherflow_backend.utils.exceptions import ValidationError, NotFoundError
from featherflow_backend.utils.responses import APIResponse
```

### From Auth

```python
from featherflow_backend.apps.auth_app.authentication import RoleBasedPermission
```

---

## ✅ Checklist Before Committing

- [ ] Models inherit from AuditedModel
- [ ] Serializers include id and timestamps as read-only
- [ ] ViewSets filter by user/role in get_queryset()
- [ ] perform_create() sets created_by
- [ ] perform_update() sets updated_by
- [ ] Custom permissions implemented
- [ ] Admin registered
- [ ] Filters and search implemented
- [ ] Tests written and passing
- [ ] API follows standard envelope format
- [ ] URLs registered in main urls.py
- [ ] App registered in settings.py
- [ ] Migrations created and tested
- [ ] Documentation updated

---

## 📝 Module Implementation Examples

### Feed Management

```
Models: FeedType, FeedSchedule, ConsumptionLog, Stock, PurchaseOrder
ViewSets: FeedTypeViewSet, ScheduleViewSet, ConsumptionViewSet, StockViewSet, OrderViewSet
Permissions: Farmer can create/view, Doctor can recommend
Filters: By farm, by batch, by date range
```

### Disease Detection

```
Models: DiseaseScan, ScanImage, ScanResult
ViewSets: DiseaseDetectionViewSet
External: Call ML microservice, store image URL in Firebase
Async: Celery task to process scan
Response: Disease predictions with confidence scores
```

### Payments

```
Models: SubscriptionPlan, Subscription, PaymentTransaction
ViewSets: SubscriptionViewSet, PaymentViewSet
Webhook: POST /api/v1/payments/webhook/ for SSLCommerz/Stripe
Async: Verify payment, activate subscription, send email
```

---

## 🚀 Next Module to Create

Recommended order:
1. **Feed Management** — Used by farm module
2. **Disease Detection** — ML integration
3. **Chatbot** — WebSocket + Channels
4. **Payments** — Monetization
5. **Doctor Panel** — Consultation system
6. ... (remaining modules)

---

**Now you're ready to build new modules! 🎉**
