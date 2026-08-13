# v1.5 upgrade notes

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
