"""Pharmacy viewsets"""

from decimal import Decimal
from django.db.models import Sum, Count, Q
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated, AllowAny
from featherflow_backend.apps.pharmacy.models import (
    PharmacyProfile, Medicine, MedicineInventory, PharmacyOrder, PharmacyOrderItem
)
from featherflow_backend.apps.pharmacy.serializers import (
    PharmacyProfileSerializer, MedicineSerializer,
    MedicineInventorySerializer, PharmacyOrderSerializer
)
from featherflow_backend.apps.pharmacy.permissions import IsPharmacyOrAdmin, CanManageOrders
from featherflow_backend.utils.responses import APIResponse


class PharmacyProfileViewSet(viewsets.ModelViewSet):
    serializer_class = PharmacyProfileSerializer
    permission_classes = [IsAuthenticated, IsPharmacyOrAdmin]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return PharmacyProfile.objects.filter(is_deleted=False).select_related('user')
        if user.role == 'pharmacy':
            return PharmacyProfile.objects.filter(user=user, is_deleted=False)
        return PharmacyProfile.objects.filter(is_deleted=False, is_verified=True).select_related('user')

    def perform_create(self, serializer):
        serializer.save(user=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class MedicineViewSet(viewsets.ModelViewSet):
    serializer_class = MedicineSerializer
    queryset = Medicine.objects.filter(is_deleted=False)

    def get_permissions(self):
        if self.action in ('list', 'retrieve'):
            return [AllowAny()]
        return [IsAuthenticated(), IsPharmacyOrAdmin()]

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class MedicineInventoryViewSet(viewsets.ModelViewSet):
    serializer_class = MedicineInventorySerializer
    permission_classes = [IsAuthenticated, IsPharmacyOrAdmin]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return MedicineInventory.objects.filter(is_deleted=False).select_related('pharmacy', 'medicine')
        return MedicineInventory.objects.filter(pharmacy=user, is_deleted=False).select_related('medicine')

    def perform_create(self, serializer):
        serializer.save(pharmacy=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=False, methods=['get'])
    def summary(self, request):
        qs = self.get_queryset()
        data = qs.aggregate(
            total_value=Sum('unit_price'),
            low_stock=Count('id', filter=Q(status='LowStock')),
            out_of_stock=Count('id', filter=Q(status='OutOfStock')),
            in_stock=Count('id', filter=Q(status='InStock')),
        )
        return APIResponse.success({
            'totalStockValue': data['total_value'] or Decimal('0'),
            'inStockCount': data['in_stock'],
            'lowStockCount': data['low_stock'],
            'outOfStockCount': data['out_of_stock'],
        })


class PharmacyOrderViewSet(viewsets.ModelViewSet):
    serializer_class = PharmacyOrderSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return PharmacyOrder.objects.filter(is_deleted=False).select_related('farmer', 'pharmacy').prefetch_related('items')
        if user.role == 'pharmacy':
            return PharmacyOrder.objects.filter(pharmacy=user, is_deleted=False).select_related('farmer').prefetch_related('items')
        return PharmacyOrder.objects.filter(farmer=user, is_deleted=False).select_related('pharmacy').prefetch_related('items')

    def perform_create(self, serializer):
        serializer.save(farmer=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=True, methods=['patch'])
    def status(self, request, pk=None):
        order = self.get_object()
        if request.user.role not in ('pharmacy', 'admin'):
            return APIResponse.error('Only pharmacy or admin can update order status', status_code=403)
        new_status = request.data.get('status')
        valid = [c[0] for c in PharmacyOrder.STATUS_CHOICES]
        if new_status not in valid:
            return APIResponse.error(f'Invalid status. Valid options: {valid}')
        order.status = new_status
        order.updated_by = request.user
        order.save(update_fields=['status', 'updated_by', 'updated_at'])
        return APIResponse.success(PharmacyOrderSerializer(order).data, 'Order status updated')
