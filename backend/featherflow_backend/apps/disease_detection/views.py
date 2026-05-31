"""Disease detection viewsets"""

from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from featherflow_backend.apps.disease_detection.models import (
    DiseaseCategory, Disease, DiseaseScan, ScanResult
)
from featherflow_backend.apps.disease_detection.serializers import (
    DiseaseCategorySerializer, DiseaseSerializer, DiseaseScanSerializer, ScanResultSerializer
)
from featherflow_backend.apps.disease_detection.permissions import CanManageDiseaseData
from featherflow_backend.utils.responses import APIResponse
from featherflow_backend.apps.core.firebase_service import ScanStatusService, NotificationService


class DiseaseCategoryViewSet(viewsets.ModelViewSet):
    serializer_class = DiseaseCategorySerializer
    permission_classes = [IsAuthenticated]
    search_fields = ['name']
    ordering = ['name']

    def get_queryset(self):
        return DiseaseCategory.objects.filter(is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class DiseaseViewSet(viewsets.ModelViewSet):
    serializer_class = DiseaseSerializer
    permission_classes = [IsAuthenticated]
    search_fields = ['name', 'symptoms']
    ordering = ['name']

    def get_queryset(self):
        return Disease.objects.filter(is_deleted=False).select_related('category')

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class DiseaseScanViewSet(viewsets.ModelViewSet):
    serializer_class = DiseaseScanSerializer
    permission_classes = [IsAuthenticated, CanManageDiseaseData]
    ordering = ['-scan_date']

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return DiseaseScan.objects.filter(is_deleted=False).select_related('farm', 'scanned_by')
        return DiseaseScan.objects.filter(
            farm__owner=user, is_deleted=False
        ).select_related('farm', 'scanned_by')

    def perform_create(self, serializer):
        instance = serializer.save(scanned_by=self.request.user, created_by=self.request.user)
        ScanStatusService.update_status(instance.pk, 'queued')

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=True, methods=['get'])
    def result(self, request, pk=None):
        scan = self.get_object()
        try:
            return APIResponse.success(ScanResultSerializer(scan.result).data)
        except ScanResult.DoesNotExist:
            return APIResponse.error('No result yet', status_code=status.HTTP_404_NOT_FOUND)


class ScanResultViewSet(viewsets.ModelViewSet):
    serializer_class = ScanResultSerializer
    permission_classes = [IsAuthenticated]
    ordering = ['-created_at']

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return ScanResult.objects.filter(is_deleted=False)
        return ScanResult.objects.filter(
            scan__farm__owner=user, is_deleted=False
        ).select_related('scan', 'disease')

    def perform_create(self, serializer):
        instance = serializer.save(created_by=self.request.user)
        ScanStatusService.update_status(instance.scan_id, 'completed', result=str(instance.pk))
        farmer = instance.scan.farm.owner
        NotificationService.save_notification(
            farmer.pk, 'Scan Result Ready',
            f'Your disease scan result is available.',
            'scan_result', instance.pk,
        )
        if getattr(farmer, 'fcm_token', ''):
            NotificationService.send_push(
                farmer.fcm_token, 'Scan Result Ready',
                'Your disease scan result is available.',
                {'scan_id': str(instance.scan_id), 'result_id': str(instance.pk)},
            )

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)
