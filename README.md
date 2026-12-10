# FATIH BUSINESS — Administration Platform (Foundation 0.1)

A new, independent administration project. It does not edit, replace, or deploy the existing Fatih Boutique digital-card site (including V1.4.2).

## Included in this foundation

- Responsive French/English administrator interface.
- Supabase email/password sign-in (when configured).
- Administrator-only access model, enforced by database RLS.
- Dynamic member cards and flexible business sections.
- Independent member-to-colleague relationships and member-to-section assignments in the database.
- Draft, translation, media, publication-version and publication-event data structures.
- Private media bucket.
- Initial overview, member creation and section creation workflows.

## Not connected / not yet implemented

No Supabase project credentials were supplied, so this package is not connected to a live database. The translation provider, media upload UI, colleague editor, publication transaction, public-card integration and restoration workflow are subsequent implementation milestones. Publishing is deliberately not enabled. No public page reads this project yet.

## Setup

1. Create a **new** GitHub repository, for example `fatih-business-admin`. Do not use the existing Fatih Boutique digital-card repository.
2. Create a dedicated Supabase project for FATIH BUSINESS.
3. In Supabase SQL Editor, run `supabase/schema.sql`.
4. In Supabase Authentication, create Gabio's administrator user manually. Disable public sign-ups.
5. Copy that user's Auth UUID and run the bootstrap `insert` statement at the bottom of `supabase/schema.sql`, replacing `AUTH-USER-UUID-HERE`.
6. Put the Supabase project URL and **anon/public key only** in `config.js`. Never put the `service_role` key in this frontend.
7. Host this folder as a separate private admin site (GitHub Pages is static hosting; use a suitable access-control layer or a hosting provider with access protection if the URL itself must be private). Supabase authentication and RLS still protect data access.

## Local preview

Run `python -m http.server 8000` from this folder and open `http://localhost:8000`. Without Supabase credentials, the interface opens in an unconfigured state and login is intentionally unavailable.

## Security notes

- The browser only receives the Supabase anon key; all table access is controlled by RLS.
- Only users explicitly inserted into `public.admin_users` are administrators.
- No admin invitation or public registration flow is exposed.
- Media is stored in a private bucket.
- Publication is not implemented in this milestone. Do not point the existing public cards at this database.

## Next milestone

Finish the database-backed member/section editing, section assignment and colleague relationship screens; then implement translation review and the publication service with immutable snapshots, automatic pre-publication backup, final confirmation and rollback-safe behavior.
