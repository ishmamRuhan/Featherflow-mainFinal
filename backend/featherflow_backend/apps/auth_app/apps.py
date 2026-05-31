"""Auth app configuration"""

from django.apps import AppConfig


class AuthAppConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'featherflow_backend.apps.auth_app'
    verbose_name = 'Authentication'
