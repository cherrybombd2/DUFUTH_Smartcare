# DUFUTH SmartCare Unfinished Items

This file tracks work that is still pending after the current milestone progress.

## Current State

- Milestone 1 is complete:
  - Firebase auth
  - backend auth/profile endpoints
  - login/register/profile UI
  - profile editing
- Milestone 2 core patient flow is working:
  - book appointment
  - view appointments
  - cancel appointment
  - reschedule appointment
  - upcoming appointment on home uses real data

## Unfinished Items

### Milestone 2 Remaining Polish

- Run final smoke test on the latest appointment/booking polish pass.
- Confirm `flutter analyze` is clean after the most recent UI polish changes.
- Confirm rescheduled appointments display exactly as expected in the emulator.
- Decide whether appointment history should hide cancelled items by default or keep showing them.

### Messaging / Support Direction

- Decide whether the current FAQ/help support direction should remain:
  - FAQ/help for MVP
  - real chat/messaging later
- If messaging is added later, design and build a dedicated support or chat flow.

### Reminders / Notifications

- In-app reminder data is now tied to appointment lifecycle and visible to patients.
- Manual due-reminder sending script is now available on the backend for timed push testing.
- Expired available slot cleanup script is now available on the backend.
- Admin-only manual cleanup endpoint is now available for expired non-booked slots:
  - `POST /api/v1/admin/maintenance/cleanup-expired-slots`
- Event-based Firebase Cloud Messaging groundwork is now live:
  - device token registration
  - patient booking/cancel/reschedule pushes
  - doctor booking/cancel/reschedule pushes
- Add delivery logs if notification auditing becomes necessary.
- Attach the due-reminder script to a real scheduler/background job once hosting is in place.
- The manual expired-slot cleanup action is now sufficient for the current MVP.
- Automatic cron / Cloud Scheduler cleanup is now optional future improvement, not a required unfinished item.
- Suggested cron command for the expired-slot cleanup job:

```bash
0 2 * * * cd /path/to/DUFUTH/backend && /path/to/python scripts/cleanup_expired_available_slots.py --apply >> /var/log/dufuth_cleanup_expired_slots.log 2>&1
```

- Suggested Google Cloud Scheduler command if the backend is deployed behind HTTPS and protected with OIDC:

```bash
gcloud scheduler jobs create http cleanup-expired-slots --schedule="0 2 * * *" --time-zone="Africa/Lagos" --uri="https://YOUR_BACKEND_HOST/api/v1/admin/maintenance/cleanup-expired-slots" --http-method=POST --oidc-service-account-email="YOUR_SERVICE_ACCOUNT_EMAIL" --headers="Content-Type=application/json" --message-body='{"graceHours":24}'
```

- Decide whether reminders need snooze behavior in addition to read/dismiss.

### Admin / Operations

- Stop relying on seed scripts for normal data management in environments where admin setup is already live.
- Consider whether admin needs a true dashboard landing screen instead of entering through profile.
- Consider whether admin needs patient directory or richer appointment detail views.

### Doctor Experience

- Doctor role-based access and doctor MVP screens are now live:
  - doctor dashboard
  - doctor schedule screen
  - doctor appointments list
  - doctor appointment detail
- doctor alerts / reminder view is now live.
- Decide whether doctors should later update their own availability or remain read-only operational users.

### Appointment Lifecycle Improvements

- Add stronger booking conflict protection for production-grade slot locking.
- Add richer appointment statuses if needed later.
- Decide whether patients should be able to view appointment details on a dedicated screen.
- Decide whether patients should be able to filter appointments by status/date.

### Backend / Data Hardening

- Add more endpoint tests beyond the current auth/booking route coverage.
- Add Firestore index strategy when query patterns become larger than the current MVP workaround.
- Review and tighten validation rules for production use.
- Add audit/event logging for booking changes if required.

### UI / UX Follow-Up

- Continue polishing booking, FAQ, hospital info, and appointments visual states after more live usage.
- Review mobile spacing and responsiveness across different emulator/device sizes.
- Replace remaining placeholders as corresponding backend features go live.

## Notes

- Hospital Info and FAQ are now live, including admin management for both.
- The former `Messages` slot is now effectively serving as FAQ/help for the MVP.
- Seed data script exists for demo booking data:
  - `backend/scripts/seed_demo_booking_data.py`
