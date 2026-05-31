"""Consultation URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.consultation.views import (
    DoctorProfileViewSet, ConsultationViewSet,
    CaseNoteViewSet, PrescriptionViewSet, DoctorEarningViewSet
)

router = DefaultRouter()
router.register(r'doctor-profiles', DoctorProfileViewSet, basename='doctor-profile')
router.register(r'appointments', ConsultationViewSet, basename='consultation')
router.register(r'case-notes', CaseNoteViewSet, basename='case-note')
router.register(r'prescriptions', PrescriptionViewSet, basename='prescription')
router.register(r'earnings', DoctorEarningViewSet, basename='doctor-earning')

app_name = 'consultation'

urlpatterns = [
    path('', include(router.urls)),
]
