"""Farm app configuration"""

from django.apps import AppConfig


class FarmConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'featherflow_backend.apps.farm'
    verbose_name = 'Farm Management'
