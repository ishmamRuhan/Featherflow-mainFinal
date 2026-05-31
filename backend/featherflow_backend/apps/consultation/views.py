"""Consultation viewsets"""

from django.db.models import Sum, Q
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from featherflow_backend.apps.consultation.models import (
    DoctorProfile, Consultation, CaseNote, Prescription, DoctorEarning
)
from featherflow_backend.apps.consultation.serializers import (
    DoctorProfileSerializer, ConsultationSerializer,
    CaseNoteSerializer, PrescriptionSerializer, DoctorEarningSerializer
)
from featherflow_backend.apps.consultation.permissions import (
    IsDoctorOrAdmin, IsConsultationParticipantOrAdmin, CanCreateDoctorProfile
)
from featherflow_backend.utils.responses import APIResponse
from featherflow_backend.apps.core.firebase_service import ChatService, NotificationService


class DoctorProfileViewSet(viewsets.ModelViewSet):
    serializer_class = DoctorProfileSerializer
    permission_classes = [IsAuthenticated, CanCreateDoctorProfile]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return DoctorProfile.objects.filter(is_deleted=False).select_related('user')
        if user.role == 'doctor':
            return DoctorProfile.objects.filter(user=user, is_deleted=False)
        return DoctorProfile.objects.filter(is_deleted=False, is_available=True).select_related('user')

    def perform_create(self, serializer):
        serializer.save(user=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class ConsultationViewSet(viewsets.ModelViewSet):
    serializer_class = ConsultationSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Consultation.objects.filter(is_deleted=False).select_related('farmer', 'doctor')

        role = self.request.query_params.get('role')
        if role == 'doctor' or user.role == 'doctor':
            return Consultation.objects.filter(doctor=user, is_deleted=False).select_related('farmer', 'doctor')
        return Consultation.objects.filter(farmer=user, is_deleted=False).select_related('farmer', 'doctor')

    def perform_create(self, serializer):
        serializer.save(farmer=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        instance = serializer.save(updated_by=self.request.user)
        if instance.status == 'confirmed':
            farmer = instance.farmer
            NotificationService.save_notification(
                farmer.pk, 'Appointment Confirmed',
                f'Your consultation with Dr. {instance.doctor.get_full_name()} is confirmed.',
                'appointment', instance.pk,
            )
            if getattr(farmer, 'fcm_token', ''):
                NotificationService.send_push(
                    farmer.fcm_token, 'Appointment Confirmed',
                    f'Your consultation is confirmed.',
                    {'consultation_id': str(instance.pk)},
                )

    @action(detail=True, methods=['post'])
    def send_message(self, request, pk=None):
        consultation = self.get_object()
        content = request.data.get('content', '').strip()
        if not content:
            return APIResponse.error('content is required')
        role = 'doctor' if request.user == consultation.doctor else 'farmer'
        msg_id = ChatService.send_message(
            f'consultation_{consultation.pk}', request.user.pk, role, content
        )
        return APIResponse.success({'message_id': msg_id}, 'Message sent')

    @action(detail=True, methods=['get'])
    def messages(self, request, pk=None):
        consultation = self.get_object()
        limit = int(request.query_params.get('limit', 50))
        msgs = ChatService.get_messages(f'consultation_{consultation.pk}', limit=limit)
        return APIResponse.success(msgs)


class CaseNoteViewSet(viewsets.ModelViewSet):
    serializer_class = CaseNoteSerializer
    permission_classes = [IsAuthenticated, IsDoctorOrAdmin]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return CaseNote.objects.filter(is_deleted=False).select_related('doctor', 'consultation')
        return CaseNote.objects.filter(doctor=user, is_deleted=False).select_related('consultation')

    def perform_create(self, serializer):
        serializer.save(doctor=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class PrescriptionViewSet(viewsets.ModelViewSet):
    serializer_class = PrescriptionSerializer
    permission_classes = [IsAuthenticated, IsDoctorOrAdmin]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Prescription.objects.filter(is_deleted=False).select_related('doctor', 'farmer')
        if user.role == 'doctor':
            return Prescription.objects.filter(doctor=user, is_deleted=False)
        return Prescription.objects.filter(farmer=user, is_deleted=False)

    def perform_create(self, serializer):
        consultation = serializer.validated_data.get('consultation')
        serializer.save(
            doctor=self.request.user,
            farmer=consultation.farmer,
            created_by=self.request.user
        )

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class DoctorEarningViewSet(viewsets.ModelViewSet):
    serializer_class = DoctorEarningSerializer
    permission_classes = [IsAuthenticated, IsDoctorOrAdmin]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return DoctorEarning.objects.filter(is_deleted=False).select_related('doctor', 'consultation')
        return DoctorEarning.objects.filter(doctor=user, is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(doctor=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=False, methods=['get'])
    def summary(self, request):
        qs = self.get_queryset()
        totals = qs.aggregate(
            total=Sum('amount'),
            pending=Sum('amount', filter=Q(payment_status='pending')),
            paid=Sum('amount', filter=Q(payment_status='paid')),
        )
        return APIResponse.success({
            'totalEarnings': totals['total'] or 0,
            'pendingAmount': totals['pending'] or 0,
            'paidAmount': totals['paid'] or 0,
        })
