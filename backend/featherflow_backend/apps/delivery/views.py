"""Delivery viewsets"""

from django.utils import timezone
from django.db.models import Sum, Count, Q
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from featherflow_backend.apps.delivery.models import (
    DeliveryProfile, DeliveryOrder, DeliveryEarning, DeliveryAttendance
)
from featherflow_backend.apps.delivery.serializers import (
    DeliveryProfileSerializer, DeliveryOrderSerializer,
    DeliveryEarningSerializer, DeliveryAttendanceSerializer
)
from featherflow_backend.apps.delivery.permissions import IsDeliveryAgentOrAdmin
from featherflow_backend.utils.responses import APIResponse
from featherflow_backend.apps.core.firebase_service import DeliveryTrackingService


class DeliveryProfileViewSet(viewsets.ModelViewSet):
    serializer_class = DeliveryProfileSerializer
    permission_classes = [IsAuthenticated, IsDeliveryAgentOrAdmin]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return DeliveryProfile.objects.filter(is_deleted=False).select_related('user')
        return DeliveryProfile.objects.filter(user=user, is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class DeliveryOrderViewSet(viewsets.ModelViewSet):
    serializer_class = DeliveryOrderSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return DeliveryOrder.objects.filter(is_deleted=False).select_related('assigned_to', 'order')
        if user.role == 'delivery':
            return DeliveryOrder.objects.filter(
                Q(assigned_to=user) | Q(assigned_to__isnull=True),
                is_deleted=False
            ).select_related('assigned_to', 'order')
        return DeliveryOrder.objects.filter(order__farmer=user, is_deleted=False).select_related('order')

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=False, methods=['get'])
    def available(self, request):
        qs = DeliveryOrder.objects.filter(
            status='Pending', assigned_to__isnull=True, is_deleted=False
        ).select_related('order')
        return APIResponse.success(DeliveryOrderSerializer(qs, many=True).data)

    @action(detail=True, methods=['post'])
    def accept(self, request, pk=None):
        order = self.get_object()
        if request.user.role not in ('delivery', 'admin'):
            return APIResponse.error('Only delivery agents can accept orders', status_code=403)
        if order.assigned_to is not None:
            return APIResponse.error('Order already assigned')
        order.assigned_to = request.user
        order.status = 'InTransit'
        order.assigned_at = timezone.now()
        order.updated_by = request.user
        order.save(update_fields=['assigned_to', 'status', 'assigned_at', 'updated_by', 'updated_at'])
        DeliveryTrackingService.update_location(order.pk, request.user.pk, 0.0, 0.0)
        return APIResponse.success(DeliveryOrderSerializer(order).data, 'Order accepted')

    @action(detail=True, methods=['post'])
    def update_location(self, request, pk=None):
        order = self.get_object()
        lat = request.data.get('lat', 0.0)
        lng = request.data.get('lng', 0.0)
        DeliveryTrackingService.update_location(order.pk, request.user.pk, lat, lng)
        return APIResponse.success({'order_id': order.pk, 'lat': lat, 'lng': lng}, 'Location updated')

    @action(detail=True, methods=['get'])
    def location(self, request, pk=None):
        order = self.get_object()
        data = DeliveryTrackingService.get_location(order.pk)
        if data is None:
            return APIResponse.error('No location data', status_code=404)
        return APIResponse.success(data)


class DeliveryEarningViewSet(viewsets.ModelViewSet):
    serializer_class = DeliveryEarningSerializer
    permission_classes = [IsAuthenticated, IsDeliveryAgentOrAdmin]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return DeliveryEarning.objects.filter(is_deleted=False).select_related('delivery_agent', 'order')
        return DeliveryEarning.objects.filter(delivery_agent=user, is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(delivery_agent=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=False, methods=['get'])
    def summary(self, request):
        qs = self.get_queryset()
        data = qs.aggregate(
            total=Sum('amount'),
            pending=Sum('amount', filter=Q(payment_status='pending')),
        )
        completed = DeliveryOrder.objects.filter(
            assigned_to=request.user, status='Delivered', is_deleted=False
        ).count()
        return APIResponse.success({
            'totalEarnings': data['total'] or 0,
            'pendingPayment': data['pending'] or 0,
            'completedDeliveries': completed,
        })


class DeliveryAttendanceViewSet(viewsets.ModelViewSet):
    serializer_class = DeliveryAttendanceSerializer
    permission_classes = [IsAuthenticated, IsDeliveryAgentOrAdmin]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return DeliveryAttendance.objects.filter(is_deleted=False).select_related('agent')
        return DeliveryAttendance.objects.filter(agent=user, is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(agent=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)
