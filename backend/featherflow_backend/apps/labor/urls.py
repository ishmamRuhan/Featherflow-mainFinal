"""Labor management URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.labor.views import (
    FarmWorkerViewSet, WorkerAttendanceViewSet, PayrollViewSet
)

router = DefaultRouter()
router.register(r'workers', FarmWorkerViewSet, basename='farm-worker')
router.register(r'attendance', WorkerAttendanceViewSet, basename='worker-attendance')
router.register(r'payrolls', PayrollViewSet, basename='payroll')

app_name = 'labor'

urlpatterns = [
    path('', include(router.urls)),
]
