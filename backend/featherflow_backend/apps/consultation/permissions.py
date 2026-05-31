"""Consultation permissions"""

from rest_framework import permissions


class IsDoctorOrAdmin(permissions.BasePermission):
    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user.role in ('doctor', 'admin')

    def has_object_permission(self, request, view, obj):
        if request.method in permissions.SAFE_METHODS:
            return True
        if request.user.role == 'admin':
            return True
        doctor_field = getattr(obj, 'doctor', None) or getattr(obj, 'user', None)
        return doctor_field == request.user


class IsConsultationParticipantOrAdmin(permissions.BasePermission):
    def has_object_permission(self, request, view, obj):
        if request.user.role == 'admin':
            return True
        consultation = getattr(obj, 'consultation', obj)
        return consultation.farmer == request.user or consultation.doctor == request.user


class CanCreateDoctorProfile(permissions.BasePermission):
    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user.role in ('doctor', 'admin')
