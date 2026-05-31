"""Delivery URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.delivery.views import (
    DeliveryProfileViewSet, DeliveryOrderViewSet,
    DeliveryEarningViewSet, DeliveryAttendanceViewSet
)

router = DefaultRouter()
router.register(r'profiles', DeliveryProfileViewSet, basename='delivery-profile')
router.register(r'orders', DeliveryOrderViewSet, basename='delivery-order')
router.register(r'earnings', DeliveryEarningViewSet, basename='delivery-earning')
router.register(r'attendance', DeliveryAttendanceViewSet, basename='delivery-attendance')

app_name = 'delivery'

urlpatterns = [
    path('', include(router.urls)),
]
