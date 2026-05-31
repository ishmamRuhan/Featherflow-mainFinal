"""Pharmacy URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.pharmacy.views import (
    PharmacyProfileViewSet, MedicineViewSet, MedicineInventoryViewSet, PharmacyOrderViewSet
)

router = DefaultRouter()
router.register(r'profiles', PharmacyProfileViewSet, basename='pharmacy-profile')
router.register(r'medicines', MedicineViewSet, basename='medicine')
router.register(r'inventory', MedicineInventoryViewSet, basename='medicine-inventory')
router.register(r'orders', PharmacyOrderViewSet, basename='pharmacy-order')

app_name = 'pharmacy'

urlpatterns = [
    path('', include(router.urls)),
]
