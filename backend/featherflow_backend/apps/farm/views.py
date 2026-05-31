"""Farm app viewsets"""

from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from django_filters import FilterSet, CharFilter, DateFromToRangeFilter
from django.db.models import Sum, Count
from featherflow_backend.apps.farm.models import Farm, Shed, Batch, MortalityLog, FarmEquipment
from featherflow_backend.apps.farm.serializers import (
    FarmSerializer, ShedSerializer, BatchSerializer, MortalityLogSerializer,
    FarmEquipmentSerializer, FarmDetailSerializer
)
from featherflow_backend.apps.farm.permissions import IsOwnerOrAdmin, CanCreateFarm, CanAccessFarmData
from featherflow_backend.utils.responses import APIResponse


class FarmFilter(FilterSet):
    """Filters for farms"""
    
    status = CharFilter(field_name='status')
    type_of_farm = CharFilter(field_name='type_of_farm')
    
    class Meta:
        model = Farm
        fields = ['status', 'type_of_farm']


class FarmViewSet(viewsets.ModelViewSet):
    """ViewSet for farms"""
    
    serializer_class = FarmSerializer
    permission_classes = [IsAuthenticated, IsOwnerOrAdmin, CanCreateFarm]
    filterset_class = FarmFilter
    search_fields = ['name', 'address', 'city']
    ordering_fields = ['created_at', 'name']
    ordering = ['-created_at']
    
    def get_queryset(self):
        """Return farms filtered by user role"""
        user = self.request.user
        
        # Admins see all farms
        if user.role == 'admin':
            return Farm.objects.filter(is_deleted=False)
        
        # Farmers see their own farms
        if user.role == 'farmer':
            return Farm.objects.filter(owner=user, is_deleted=False)
        
        # Other roles see farms they have access to (if any)
        return Farm.objects.none()
    
    def get_serializer_class(self):
        if self.action == 'retrieve':
            return FarmDetailSerializer
        return FarmSerializer
    
    def perform_create(self, serializer):
        """Create farm with current user as owner"""
        serializer.save(owner=self.request.user, created_by=self.request.user)
    
    def perform_update(self, serializer):
        """Update farm"""
        serializer.save(updated_by=self.request.user)
    
    @action(detail=True, methods=['get'])
    def statistics(self, request, pk=None):
        """Get farm statistics"""
        farm = self.get_object()
        
        # Calculate statistics
        total_birds = farm.sheds.filter(is_deleted=False).aggregate(
            total_capacity=Sum('capacity')
        )['total_capacity'] or 0
        
        active_batches = farm.sheds.filter(is_deleted=False).values_list(
            'batches', flat=True
        ).filter(is_deleted=False).count()
        
        return APIResponse.success({
            'farm_id': str(farm.id),
            'farm_name': farm.name,
            'total_sheds': farm.sheds.filter(is_deleted=False).count(),
            'total_capacity': total_birds,
            'active_batches': active_batches,
            'created_at': farm.created_at,
        })
    
    @action(detail=True, methods=['post'])
    def soft_delete(self, request, pk=None):
        """Soft delete a farm"""
        farm = self.get_object()
        farm.soft_delete()
        return APIResponse.success(
            FarmSerializer(farm).data,
            'Farm deleted'
        )
    
    @action(detail=False, methods=['post'])
    def bulk_create(self, request):
        """Bulk create farms (admin only)"""
        if request.user.role != 'admin':
            return APIResponse.error(
                'Only admins can bulk create farms',
                status_code=status.HTTP_403_FORBIDDEN
            )
        
        farms_data = request.data.get('farms', [])
        created_farms = []
        
        for farm_data in farms_data:
            serializer = FarmSerializer(data=farm_data)
            if serializer.is_valid():
                farm = serializer.save(owner=request.user, created_by=request.user)
                created_farms.append(FarmSerializer(farm).data)
        
        return APIResponse.created(
            created_farms,
            f'Created {len(created_farms)} farms'
        )


class ShedViewSet(viewsets.ModelViewSet):
    """ViewSet for sheds"""
    
    serializer_class = ShedSerializer
    permission_classes = [IsAuthenticated, IsOwnerOrAdmin]
    search_fields = ['name', 'shed_number']
    ordering_fields = ['created_at', 'name']
    ordering = ['name']
    
    def get_queryset(self):
        """Return sheds for accessible farms"""
        user = self.request.user
        
        if user.role == 'admin':
            return Shed.objects.filter(is_deleted=False)
        
        if user.role == 'farmer':
            return Shed.objects.filter(
                farm__owner=user,
                is_deleted=False
            )
        
        return Shed.objects.none()
    
    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)
    
    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)
    
    @action(detail=True, methods=['post'])
    def soft_delete(self, request, pk=None):
        """Soft delete a shed"""
        shed = self.get_object()
        shed.soft_delete()
        return APIResponse.success(
            ShedSerializer(shed).data,
            'Shed deleted'
        )


class BatchViewSet(viewsets.ModelViewSet):
    """ViewSet for batches"""
    
    serializer_class = BatchSerializer
    permission_classes = [IsAuthenticated, IsOwnerOrAdmin]
    search_fields = ['batch_number', 'bird_type']
    ordering_fields = ['created_at', 'start_date']
    ordering = ['-start_date']
    
    def get_queryset(self):
        """Return batches for accessible farms"""
        user = self.request.user
        
        if user.role == 'admin':
            return Batch.objects.filter(is_deleted=False)
        
        if user.role == 'farmer':
            return Batch.objects.filter(
                shed__farm__owner=user,
                is_deleted=False
            )
        
        return Batch.objects.none()
    
    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)
    
    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)
    
    @action(detail=True, methods=['post'])
    def soft_delete(self, request, pk=None):
        """Soft delete a batch"""
        batch = self.get_object()
        batch.soft_delete()
        return APIResponse.success(
            BatchSerializer(batch).data,
            'Batch deleted'
        )


class MortalityLogViewSet(viewsets.ModelViewSet):
    """ViewSet for mortality logs"""
    
    serializer_class = MortalityLogSerializer
    permission_classes = [IsAuthenticated, IsOwnerOrAdmin]
    ordering_fields = ['date', 'created_at']
    ordering = ['-date']
    
    def get_queryset(self):
        """Return mortality logs for accessible batches"""
        user = self.request.user
        
        if user.role == 'admin':
            return MortalityLog.objects.filter(is_deleted=False)
        
        if user.role == 'farmer':
            return MortalityLog.objects.filter(
                batch__shed__farm__owner=user,
                is_deleted=False
            )
        
        return MortalityLog.objects.none()
    
    def perform_create(self, serializer):
        serializer.save(
            created_by=self.request.user,
            recorded_by=self.request.user
        )
    
    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)
    
    @action(detail=True, methods=['post'])
    def soft_delete(self, request, pk=None):
        """Soft delete a mortality log"""
        log = self.get_object()
        log.soft_delete()
        return APIResponse.success(
            MortalityLogSerializer(log).data,
            'Mortality log deleted'
        )


class FarmEquipmentViewSet(viewsets.ModelViewSet):
    """ViewSet for farm equipment"""
    
    serializer_class = FarmEquipmentSerializer
    permission_classes = [IsAuthenticated, IsOwnerOrAdmin]
    search_fields = ['name', 'equipment_type']
    ordering_fields = ['created_at', 'purchase_date']
    ordering = ['-purchase_date']
    
    def get_queryset(self):
        """Return equipment for accessible farms"""
        user = self.request.user
        
        if user.role == 'admin':
            return FarmEquipment.objects.filter(is_deleted=False)
        
        if user.role == 'farmer':
            return FarmEquipment.objects.filter(
                farm__owner=user,
                is_deleted=False
            )
        
        return FarmEquipment.objects.none()
    
    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)
    
    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)
