"""Subscription viewsets"""

from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated, AllowAny
from featherflow_backend.apps.subscription.models import Plan, UserSubscription
from featherflow_backend.apps.subscription.serializers import PlanSerializer, UserSubscriptionSerializer
from featherflow_backend.utils.responses import APIResponse


class PlanViewSet(viewsets.ReadOnlyModelViewSet):
    serializer_class = PlanSerializer
    queryset = Plan.objects.prefetch_related('features').all()

    def get_permissions(self):
        return [AllowAny()]


class UserSubscriptionViewSet(viewsets.ModelViewSet):
    serializer_class = UserSubscriptionSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return UserSubscription.objects.filter(is_deleted=False).select_related('plan', 'user')
        return UserSubscription.objects.filter(user=user, is_deleted=False).select_related('plan')

    def perform_create(self, serializer):
        serializer.save(user=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=False, methods=['get'])
    def mine(self, request):
        try:
            sub = UserSubscription.objects.select_related('plan').get(
                user=request.user, is_active=True, is_deleted=False
            )
            return APIResponse.success(UserSubscriptionSerializer(sub).data)
        except UserSubscription.DoesNotExist:
            return APIResponse.success(None, 'No active subscription')

    @action(detail=False, methods=['post'])
    def subscribe(self, request):
        plan_id = request.data.get('plan')
        is_yearly = request.data.get('is_yearly', False)
        payment_ref = request.data.get('payment_ref', '')

        try:
            plan = Plan.objects.get(pk=plan_id)
        except Plan.DoesNotExist:
            return APIResponse.error('Plan not found')

        sub, _ = UserSubscription.objects.update_or_create(
            user=request.user,
            defaults={
                'plan': plan,
                'is_yearly': is_yearly,
                'is_active': True,
                'payment_ref': payment_ref,
                'created_by': request.user,
            }
        )
        return APIResponse.success(UserSubscriptionSerializer(sub).data, 'Subscribed successfully')
