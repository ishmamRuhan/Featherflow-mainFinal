"""Delivery permissions"""

from rest_framework import permissions


class IsDeliveryAgentOrAdmin(permissions.BasePermission):
    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user.role in ('delivery', 'admin')

    def has_object_permission(self, request, view, obj):
        if request.method in permissions.SAFE_METHODS:
            return True
        if request.user.role == 'admin':
            return True
        agent_field = getattr(obj, 'agent', None) or getattr(obj, 'delivery_agent', None) or getattr(obj, 'user', None)
        return agent_field == request.user
