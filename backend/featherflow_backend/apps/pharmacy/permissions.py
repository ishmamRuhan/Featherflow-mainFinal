"""Pharmacy permissions"""

from rest_framework import permissions


class IsPharmacyOrAdmin(permissions.BasePermission):
    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user.role in ('pharmacy', 'admin')

    def has_object_permission(self, request, view, obj):
        if request.method in permissions.SAFE_METHODS:
            return True
        if request.user.role == 'admin':
            return True
        pharmacy_field = getattr(obj, 'pharmacy', None) or getattr(obj, 'user', None)
        return pharmacy_field == request.user


class CanManageOrders(permissions.BasePermission):
    def has_object_permission(self, request, view, obj):
        if request.user.role == 'admin':
            return True
        return obj.farmer == request.user or obj.pharmacy == request.user
