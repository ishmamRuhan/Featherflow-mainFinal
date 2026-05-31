"""Farm app serializers"""

from django.db import models
from rest_framework import serializers
from featherflow_backend.apps.farm.models import Farm, Shed, Batch, MortalityLog, FarmEquipment


class FarmSerializer(serializers.ModelSerializer):
    """Serializer for farm"""
    
    owner_name = serializers.CharField(source='owner.get_full_name', read_only=True)
    shed_count = serializers.SerializerMethodField()
    
    class Meta:
        model = Farm
        fields = [
            'id', 'name', 'description', 'owner', 'owner_name', 'address',
            'city', 'state', 'postal_code', 'country', 'total_area', 'type_of_farm',
            'status', 'phone_number', 'email', 'total_sheds', 'total_capacity',
            'shed_count', 'created_at', 'updated_at', 'created_by', 'updated_by'
        ]
        read_only_fields = ['id', 'owner', 'owner_name', 'created_at', 'updated_at']

    def get_shed_count(self, obj):
        return obj.sheds.filter(is_deleted=False).count()


class ShedSerializer(serializers.ModelSerializer):
    """Serializer for shed"""
    
    farm_name = serializers.CharField(source='farm.name', read_only=True)
    batch_count = serializers.SerializerMethodField()
    
    class Meta:
        model = Shed
        fields = [
            'id', 'farm', 'farm_name', 'name', 'shed_number', 'capacity',
            'construction_type', 'ventilation_type', 'has_cooling_system',
            'has_heating_system', 'has_lighting_system', 'has_water_system',
            'status', 'last_cleaned_at', 'batch_count', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']
    
    def get_batch_count(self, obj):
        return obj.batches.filter(is_deleted=False).count()


class BatchSerializer(serializers.ModelSerializer):
    """Serializer for batch"""
    
    shed_name = serializers.CharField(source='shed.name', read_only=True)
    farm_name = serializers.CharField(source='shed.farm.name', read_only=True)
    current_feed_name = serializers.CharField(source='current_feed_type.name', read_only=True)
    mortality_count = serializers.SerializerMethodField()
    
    class Meta:
        model = Batch
        fields = [
            'id', 'shed', 'shed_name', 'farm_name', 'batch_number', 'bird_type',
            'total_birds', 'initial_birds', 'start_date', 'expected_end_date',
            'end_date', 'age_in_days', 'status', 'current_feed_type', 'current_feed_name',
            'notes', 'mortality_count', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at', 'age_in_days']
    
    def get_mortality_count(self, obj):
        return obj.mortality_logs.filter(is_deleted=False).aggregate(
            models.Sum('count')
        )['count__sum'] or 0


class MortalityLogSerializer(serializers.ModelSerializer):
    """Serializer for mortality logs"""
    
    batch_number = serializers.CharField(source='batch.batch_number', read_only=True)
    recorded_by_name = serializers.CharField(source='recorded_by.get_full_name', read_only=True)
    
    class Meta:
        model = MortalityLog
        fields = [
            'id', 'batch', 'batch_number', 'date', 'count', 'cause',
            'description', 'suspected_disease', 'recorded_by', 'recorded_by_name',
            'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class FarmEquipmentSerializer(serializers.ModelSerializer):
    """Serializer for farm equipment"""
    
    farm_name = serializers.CharField(source='farm.name', read_only=True)
    
    class Meta:
        model = FarmEquipment
        fields = [
            'id', 'farm', 'farm_name', 'name', 'equipment_type', 'purchase_date',
            'last_maintenance_date', 'next_maintenance_date', 'status', 'cost',
            'notes', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class FarmDetailSerializer(FarmSerializer):
    """Detailed farm serializer with nested sheds"""
    
    sheds = ShedSerializer(many=True, read_only=True)
    equipment = FarmEquipmentSerializer(many=True, read_only=True)
    
    class Meta(FarmSerializer.Meta):
        fields = FarmSerializer.Meta.fields + ['sheds', 'equipment']
