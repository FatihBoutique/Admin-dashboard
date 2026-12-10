FATIH BUSINESS ADMIN — UPDATE 0.2

This is a focused update for the existing independent admin repository.
Replace ONLY app.js and styles.css with these two files.
Do NOT replace config.js, index.html, supabase/schema.sql, or any other project files.

Included:
- Live overview counts
- Member card search and status filters
- Create and edit member cards
- Separate French and English headline and biography fields
- Contact details stored in members.profile_data JSONB
- Archive action (no hard deletion)
- All new member cards remain drafts
- Publishing remains disabled

Expected existing database:
- public.members with profile_data JSONB, status, created_by, updated_by
- public.business_sections
- public.published_versions
- public.admin_users

Deployment:
1. Keep your current config.js unchanged.
2. Replace app.js and styles.css in the FATIH BUSINESS admin repository.
3. Commit and push to GitHub Pages.
4. Hard-refresh the admin website (Ctrl+F5).

No SQL migration is required for this update. Profile fields are stored in the existing profile_data JSONB column.
