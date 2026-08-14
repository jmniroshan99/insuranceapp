# v1.5.4 upgrade notes

This release extends the existing v1.4.2 project. It does not rebuild or replace the existing Supabase database.

## Main changes

- Vehicle registration/assignment/reassignment/edit/deactivation is Administrator-only in Flutter and PostgreSQL RLS.
- Rich Vehicle Owner profile details and Sri Lanka-aware province/district editing.
- Administrator user dashboard/details/status/role workflows.
- User-specific fine-grained permission overrides with base-role restrictions.
- Login Activity and Audit Log screens.
- `record-login-activity` Edge Function.
- Updated `admin-manage-users` Edge Function for active/inactive/suspended accounts and audit logging.
- Permission-aware policy/profile/notification/renewal RLS.
- Last active Administrator protection.
- Existing 10/7/3/1/0/-1 reminder flow retained.

Run `supabase/ADVANCED_ADMIN_SECURITY_RUN_THIS.sql` on an existing v1.4 database, then deploy the Edge Functions.


## v1.5.4 owner assignment hardening

- Active Vehicle Owner search by name/NIC/mobile/email with pagination and debounce.
- Dedicated Administrator-only owner picker and Change Owner confirmation flow.
- Protected `assign_vehicle_owner` RPC.
- Ordinary client updates can no longer modify ownership columns.
- `owner_assigned_at` timestamp and owner search indexes.
- `VEHICLE_OWNER_ASSIGNED` / `VEHICLE_OWNER_CHANGED` audit events.
- Current NOT NULL ownership rule retained: reassignment is required instead of unassigning.

Run `supabase/VEHICLE_OWNER_ASSIGNMENT_RUN_THIS.sql` after the existing advanced security migration.


## v1.5.6 vehicle compliance and due calculation

- Central insurance / Revenue Licence / emission / fitness expiry calculator.
- Revenue Licence history with actual/manual/verified/estimated source labels.
- Registration-anniversary estimate used only when no actual Revenue Licence expiry exists.
- Sri Lanka working-day helper with configurable public holidays.
- Optional late-penalty estimate support.
- Bilingual Vehicle Compliance UI + light/dark theme.
- Official Government Revenue Licence service opens externally.
- New `manage_revenue_licence` permission: Administrator default, Officer only by explicit override.
- New compliance reminder Edge Function using the existing FCM credentials.
- Dashboard/report compliance metrics and unit tests including leap-year cases.

Run `supabase/VEHICLE_COMPLIANCE_RUN_THIS.sql`, verify with `supabase/VERIFY_VEHICLE_COMPLIANCE.sql`, then deploy `check-vehicle-compliance`.
