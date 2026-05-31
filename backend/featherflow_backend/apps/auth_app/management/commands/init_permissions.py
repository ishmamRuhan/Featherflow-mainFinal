"""Django management command to initialize role permissions"""

from django.core.management.base import BaseCommand
from featherflow_backend.apps.auth_app.models import RolePermission, User


class Command(BaseCommand):
    help = 'Initialize role permissions'

    def handle(self, *args, **options):
        """Initialize default permissions for each role"""
        
        permissions_by_role = {
            'farmer': [
                'view_dashboard',
                'create_farm',
                'edit_farm',
                'view_farm',
                'create_batch',
                'edit_batch',
                'view_batch',
                'create_feed',
                'edit_feed',
                'view_feed',
                'view_reports',
                'export_data',
            ],
            'doctor': [
                'view_dashboard',
                'view_farm',
                'view_batch',
                'create_consultation',
                'create_prescription',
                'view_consultation',
            ],
            'delivery': [
                'view_dashboard',
                'view_farm',
            ],
            'pharmacy': [
                'view_dashboard',
                'view_farm',
                'manage_subscriptions',
            ],
            'admin': [
                'view_dashboard',
                'create_farm',
                'edit_farm',
                'delete_farm',
                'view_farm',
                'create_batch',
                'edit_batch',
                'delete_batch',
                'view_batch',
                'create_feed',
                'edit_feed',
                'view_feed',
                'create_prescription',
                'edit_prescription',
                'view_consultation',
                'create_consultation',
                'manage_users',
                'view_reports',
                'export_data',
                'manage_subscriptions',
            ],
            'laborer': [
                'view_farm',
                'view_batch',
            ],
        }
        
        created_count = 0
        for role, perms in permissions_by_role.items():
            for perm in perms:
                obj, created = RolePermission.objects.get_or_create(
                    role=role,
                    permission=perm
                )
                if created:
                    created_count += 1
                    self.stdout.write(
                        self.style.SUCCESS(f'✓ Created: {role} - {perm}')
                    )
        
        self.stdout.write(
            self.style.SUCCESS(f'\n✅ Total permissions created: {created_count}')
        )
