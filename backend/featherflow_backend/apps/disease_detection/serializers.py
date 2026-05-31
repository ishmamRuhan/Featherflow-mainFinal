"""Disease detection serializers"""

from rest_framework import serializers
from featherflow_backend.apps.disease_detection.models import (
    DiseaseCategory, Disease, DiseaseScan, ScanResult
)


class DiseaseCategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = DiseaseCategory
        fields = ['id', 'name', 'description', 'created_at', 'updated_at']
        read_only_fields = ['id', 'created_at', 'updated_at']


class DiseaseSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source='category.name', read_only=True)

    class Meta:
        model = Disease
        fields = [
            'id', 'name', 'category', 'category_name',
            'symptoms', 'treatment', 'prevention', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class ScanResultSerializer(serializers.ModelSerializer):
    disease_name = serializers.CharField(source='disease.name', read_only=True)

    class Meta:
        model = ScanResult
        fields = [
            'id', 'scan', 'disease', 'disease_name', 'confidence_score',
            'recommendation', 'is_confirmed', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']


class DiseaseScanSerializer(serializers.ModelSerializer):
    farm_name = serializers.CharField(source='farm.name', read_only=True)
    scanned_by_name = serializers.CharField(source='scanned_by.get_full_name', read_only=True)
    result = ScanResultSerializer(read_only=True)

    class Meta:
        model = DiseaseScan
        fields = [
            'id', 'farm', 'farm_name', 'batch', 'scanned_by', 'scanned_by_name',
            'image_url', 'status', 'scan_date', 'result', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at', 'scanned_by', 'scan_date']
