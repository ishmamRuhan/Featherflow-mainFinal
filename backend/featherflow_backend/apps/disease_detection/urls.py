"""Disease detection URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.disease_detection.views import (
    DiseaseCategoryViewSet, DiseaseViewSet, DiseaseScanViewSet, ScanResultViewSet
)

router = DefaultRouter()
router.register(r'categories', DiseaseCategoryViewSet, basename='disease-category')
router.register(r'diseases', DiseaseViewSet, basename='disease')
router.register(r'scans', DiseaseScanViewSet, basename='disease-scan')
router.register(r'results', ScanResultViewSet, basename='scan-result')

app_name = 'disease_detection'

urlpatterns = [
    path('', include(router.urls)),
]
