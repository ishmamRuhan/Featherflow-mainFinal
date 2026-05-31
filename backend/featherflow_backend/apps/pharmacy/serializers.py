"""Pharmacy serializers"""

from rest_framework import serializers
from featherflow_backend.apps.pharmacy.models import (
    PharmacyProfile, Medicine, MedicineInventory, PharmacyOrder, PharmacyOrderItem
)


class PharmacyProfileSerializer(serializers.ModelSerializer):
    user_email = serializers.CharField(source='user.email', read_only=True)

    class Meta:
        model = PharmacyProfile
        fields = [
            'id', 'user', 'user_email', 'business_name', 'business_address',
            'license_number', 'license_expiry', 'delivery_coverage_areas', 'is_verified', 'created_at'
        ]
        read_only_fields = ['id', 'user', 'created_at']


class MedicineSerializer(serializers.ModelSerializer):
    class Meta:
        model = Medicine
        fields = ['id', 'name', 'category', 'description', 'requires_prescription', 'created_at']
        read_only_fields = ['id', 'created_at']


class MedicineInventorySerializer(serializers.ModelSerializer):
    medicine_name = serializers.CharField(source='medicine.name', read_only=True)
    medicine_category = serializers.CharField(source='medicine.category', read_only=True)
    pharmacy_email = serializers.CharField(source='pharmacy.email', read_only=True)

    class Meta:
        model = MedicineInventory
        fields = [
            'id', 'pharmacy', 'pharmacy_email', 'medicine', 'medicine_name', 'medicine_category',
            'quantity', 'unit_price', 'expiry_date', 'batch_number', 'status', 'created_at'
        ]
        read_only_fields = ['id', 'pharmacy', 'created_at']


class PharmacyOrderItemSerializer(serializers.ModelSerializer):
    medicine_name = serializers.CharField(source='medicine.name', read_only=True)

    class Meta:
        model = PharmacyOrderItem
        fields = ['id', 'medicine', 'medicine_name', 'quantity', 'unit_price']


class PharmacyOrderSerializer(serializers.ModelSerializer):
    farmer_email = serializers.CharField(source='farmer.email', read_only=True)
    pharmacy_email = serializers.CharField(source='pharmacy.email', read_only=True)
    items = PharmacyOrderItemSerializer(many=True, read_only=True)

    class Meta:
        model = PharmacyOrder
        fields = [
            'id', 'farmer', 'farmer_email', 'pharmacy', 'pharmacy_email',
            'status', 'total_amount', 'delivery_address', 'items', 'created_at'
        ]
        read_only_fields = ['id', 'farmer', 'created_at']
