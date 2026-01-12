# api/tasks.py
from celery import shared_task
from django.core.mail import EmailMultiAlternatives
from django.template.loader import render_to_string
from django.conf import settings
from django.contrib.auth import get_user_model

@shared_task
def send_email_template(subject, to_email, template_name, context=None, user_id=None):
    """
    Send an email using a template. Accepts only JSON-serializable args.
    If user_id is provided, the worker will fetch the User object and
    inject it into the rendering context as 'user' so templates that
    use {{ user.username }} keep working.
    """
    if context is None:
        context = {}

    if user_id:
        User = get_user_model()
        try:
            user = User.objects.get(pk=user_id)
            context['user'] = user
        except User.DoesNotExist:
            # proceed; templates should handle missing user gracefully
            pass

    # Make sure app_icon_path or any other primitive keys are present
    # Example: context.setdefault('app_icon_path', '/static/email/icon.png')

    html_content = render_to_string(template_name, context)
    text_content = context.get('plain', '') or ''

    email = EmailMultiAlternatives(subject=subject, body=text_content, to=[to_email])
    email.attach_alternative(html_content, "text/html")
    email.from_email = f"naxasp <noreply@naxasp.local>"
    email.send()
