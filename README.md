# WhatsApp AI Booking Assistant

An AI assistant that books, reschedules and cancels appointments on WhatsApp for clinics, salons and coaches.

**Stack:** WhatsApp Cloud API · n8n · AI agent · Google Calendar · Google Sheets · Supabase · Slack

## Status
✅ Complete and tested end-to-end on a real phone: FAQ answers, booking, reschedule, cancel, human handoff to Slack, 24-hour reminders, logging and error alerts.

## Structure
- `workflows/test` and `workflows/prod`: exported n8n workflows
- `database`: Supabase schema
- `sheets`: Google Sheet template (config, FAQ, logs)
- `docs`: project documents
- `scripts`: export and helper scripts
