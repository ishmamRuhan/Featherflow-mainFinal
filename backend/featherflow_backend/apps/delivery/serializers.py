"""Delivery serializers"""

from rest_framework import serializers
from featherflow_backend.apps.delivery.models import (
    DeliveryProfile, DeliveryOrder, DeliveryEarning, DeliveryAttendance
)


class DeliveryProfileSerializer(serializers.ModelSerializer):
    user_email = serializers.CharField(source='user.email', read_only=True)

    class Meta:
        model = DeliveryProfile
        fields = [
            'id', 'user', 'user_email', 'license_number', 'vehicle_type',
            'vehicle_registration', 'area_coverage', 'is_verified', 'created_at'
        ]
        read_only_fields = ['id', 'user', 'created_at']


class DeliveryOrderSerializer(serializers.ModelSerializer):
    assigned_to_email = serializers.CharField(source='assigned_to.email', read_only=True, default=None)
    pharmacy_order_status = serializers.CharField(source='order.status', read_only=True)

    class Meta:
        model = DeliveryOrder
        fields = [
            'id', 'order', 'pharmacy_order_status', 'assigned_to', 'assigned_to_email',
            'pickup_location', 'delivery_location', 'status', 'delivery_fee',
            'assigned_at', 'delivered_at', 'created_at'
        ]
        read_only_fields = ['id', 'created_at']


class DeliveryEarningSerializer(serializers.ModelSerializer):
    agent_email = serializers.CharField(source='delivery_agent.email', read_only=True)

    class Meta:
        model = DeliveryEarning
        fields = [
            'id', 'delivery_agent', 'agent_email', 'order', 'amount',
            'payment_status', 'payment_date', 'created_at'
        ]
        read_only_fields = ['id', 'delivery_agent', 'created_at']


class DeliveryAttendanceSerializer(serializers.ModelSerializer):
    agent_email = serializers.CharField(source='agent.email', read_only=True)

    class Meta:
        model = DeliveryAttendance
        fields = [
            'id', 'agent', 'agent_email', 'date', 'check_in_time', 'check_out_time', 'status'
        ]
        read_only_fields = ['id', 'agent']
