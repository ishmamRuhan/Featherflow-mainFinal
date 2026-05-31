"""Feed management serializers"""

from rest_framework import serializers
from featherflow_backend.apps.feed.models import (
    FeedType, FeedSchedule, FeedStock, FeedPurchaseOrder, ConsumptionLog, FeedSupplier
)


class FeedTypeSerializer(serializers.ModelSerializer):
    """Serializer for feed types"""

    class Meta:
        model = FeedType
        fields = [
            'id', 'name', 'description', 'manufacturer', 'protein_content',
            'energy_kcal_per_kg', 'status', 'created_at', 'updated_at',
            'created_by', 'updated_by'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class FeedScheduleSerializer(serializers.ModelSerializer):
    """Serializer for feed schedules"""

    farm_name = serializers.CharField(source='farm.name', read_only=True)
    batch_number = serializers.CharField(source='batch.batch_number', read_only=True)
    feed_type_name = serializers.CharField(source='feed_type.name', read_only=True)

    class Meta:
        model = FeedSchedule
        fields = [
            'id', 'farm', 'farm_name', 'batch', 'batch_number', 'feed_type',
            'feed_type_name', 'amount_kg', 'frequency_per_day', 'scheduled_date',
            'notes', 'status', 'created_at', 'updated_at', 'created_by', 'updated_by'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class FeedStockSerializer(serializers.ModelSerializer):
    """Serializer for feed stock"""

    farm_name = serializers.CharField(source='farm.name', read_only=True)
    feed_type_name = serializers.CharField(source='feed_type.name', read_only=True)

    class Meta:
        model = FeedStock
        fields = [
            'id', 'farm', 'farm_name', 'feed_type', 'feed_type_name', 'quantity_kg',
            'unit_price', 'received_date', 'expiry_date', 'notes', 'status',
            'created_at', 'updated_at', 'created_by', 'updated_by'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class FeedPurchaseOrderSerializer(serializers.ModelSerializer):
    """Serializer for feed purchase orders"""

    farm_name = serializers.CharField(source='farm.name', read_only=True)
    feed_type_name = serializers.CharField(source='feed_type.name', read_only=True)

    class Meta:
        model = FeedPurchaseOrder
        fields = [
            'id', 'farm', 'farm_name', 'feed_type', 'feed_type_name',
            'quantity_kg', 'unit_price', 'total_cost', 'supplier_name',
            'ordered_at', 'expected_delivery_date', 'received_date', 'status',
            'notes', 'created_at', 'updated_at', 'created_by', 'updated_by'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']

    def validate(self, attrs):
        if attrs.get('total_cost') is None:
            unit_price = attrs.get('unit_price') or 0
            quantity = attrs.get('quantity_kg') or 0
            attrs['total_cost'] = quantity * unit_price
        return attrs


class FeedSupplierSerializer(serializers.ModelSerializer):
    """Serializer for feed suppliers"""

    farm_name = serializers.CharField(source='farm.name', read_only=True)

    class Meta:
        model = FeedSupplier
        fields = [
            'id', 'farm', 'farm_name', 'name', 'phone', 'address',
            'last_delivery_date', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class ConsumptionLogSerializer(serializers.ModelSerializer):
    """Serializer for feed consumption logs"""

    batch_number = serializers.CharField(source='batch.batch_number', read_only=True)
    feed_type_name = serializers.CharField(source='feed_type.name', read_only=True)

    class Meta:
        model = ConsumptionLog
        fields = [
            'id', 'batch', 'batch_number', 'feed_type', 'feed_type_name',
            'date', 'consumed_kg', 'remarks', 'created_at', 'updated_at',
            'created_by', 'updated_by'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']
