# AUREVANT Supabase Edge Functions

This directory contains source exports retrieved read-only from the live Supabase project on 2026-12-11.

Functions backed up:
- cashfree-create-order
- cashfree-webhook
- cashfree-payment-status

Important:
- These files are backups only. They have not been deployed or changed in production.
- Never commit Supabase service-role keys, Cashfree client secrets, webhook secrets, or other secret values.
- Required environment variable names must be configured through the Supabase dashboard/secret manager, not stored in Git.
- Review and test each function in a sandbox before any production deployment.
- Keep live bidding and real payments disabled until all release gates are passed.
