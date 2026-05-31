"""Subscription serializers"""

from rest_framework import serializers
from featherflow_backend.apps.subscription.models import Plan, PlanFeature, UserSubscription


class PlanFeatureSerializer(serializers.ModelSerializer):
    class Meta:
        model = PlanFeature
        fields = ['id', 'label', 'is_included']


class PlanSerializer(serializers.ModelSerializer):
    features = PlanFeatureSerializer(many=True, read_only=True)

    class Meta:
        model = Plan
        fields = [
            'id', 'name', 'monthly_price', 'yearly_price',
            'tagline', 'is_highlighted', 'badge', 'features'
        ]


class UserSubscriptionSerializer(serializers.ModelSerializer):
    plan_name = serializers.CharField(source='plan.name', read_only=True)
    user_email = serializers.CharField(source='user.email', read_only=True)

    class Meta:
        model = UserSubscription
        fields = [
            'id', 'user', 'user_email', 'plan', 'plan_name',
            'is_yearly', 'started_at', 'expires_at', 'is_active', 'payment_ref'
        ]
        read_only_fields = ['id', 'started_at', 'user']
