"""Consultation serializers"""

from rest_framework import serializers
from featherflow_backend.apps.consultation.models import (
    DoctorProfile, Consultation, CaseNote, Prescription, DoctorEarning
)


class DoctorProfileSerializer(serializers.ModelSerializer):
    user_email = serializers.CharField(source='user.email', read_only=True)
    user_name = serializers.SerializerMethodField()

    class Meta:
        model = DoctorProfile
        fields = [
            'id', 'user', 'user_email', 'user_name', 'clinic_name', 'practice_address',
            'specialty', 'years_experience', 'consultation_mode', 'consultation_fee',
            'license_number', 'license_expiry', 'is_verified', 'is_available', 'created_at'
        ]
        read_only_fields = ['id', 'user', 'created_at']

    def get_user_name(self, obj):
        return f"{obj.user.first_name} {obj.user.last_name}".strip() or obj.user.email


class ConsultationSerializer(serializers.ModelSerializer):
    farmer_email = serializers.CharField(source='farmer.email', read_only=True)
    doctor_email = serializers.CharField(source='doctor.email', read_only=True)

    class Meta:
        model = Consultation
        fields = [
            'id', 'farmer', 'farmer_email', 'doctor', 'doctor_email',
            'date', 'time_slot', 'status', 'notes', 'consultation_type', 'fee', 'created_at'
        ]
        read_only_fields = ['id', 'farmer', 'created_at']


class CaseNoteSerializer(serializers.ModelSerializer):
    doctor_email = serializers.CharField(source='doctor.email', read_only=True)
    consultation_date = serializers.DateField(source='consultation.date', read_only=True)

    class Meta:
        model = CaseNote
        fields = [
            'id', 'consultation', 'consultation_date', 'doctor', 'doctor_email',
            'content', 'diagnosis', 'treatment_plan', 'created_at'
        ]
        read_only_fields = ['id', 'doctor', 'created_at']


class PrescriptionSerializer(serializers.ModelSerializer):
    doctor_email = serializers.CharField(source='doctor.email', read_only=True)
    farmer_email = serializers.CharField(source='farmer.email', read_only=True)

    class Meta:
        model = Prescription
        fields = [
            'id', 'consultation', 'doctor', 'doctor_email', 'farmer', 'farmer_email',
            'items', 'notes', 'issued_at'
        ]
        read_only_fields = ['id', 'doctor', 'farmer', 'issued_at']


class DoctorEarningSerializer(serializers.ModelSerializer):
    doctor_email = serializers.CharField(source='doctor.email', read_only=True)

    class Meta:
        model = DoctorEarning
        fields = [
            'id', 'doctor', 'doctor_email', 'consultation', 'amount',
            'payment_status', 'payment_date', 'created_at'
        ]
        read_only_fields = ['id', 'doctor', 'created_at']
