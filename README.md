# ELHAM Restaurant OS — Starter 0.1

This starter contains:
- `index.html`: a mobile-first Bella Casa customer-experience prototype.
- `supabase/schema.sql`: initial multi-tenant database schema with row-level security.

## Current status
The customer interface is a **demo**, not a production service:
- Menu, basket and chat responses use sample data.
- Loyalty points are stored only in the current browser for demonstration.
- Registration does not submit personal information to a server.
- Orders are not sent to a restaurant and no payment is processed.
- The assistant is rule-based placeholder logic, not a connected AI model.

## Run the prototype
Open `index.html` in a browser, or publish it as a static site. It has no build step and no external JavaScript dependencies.

## Supabase setup (next milestone)
1. Create a new Supabase project.
2. Open SQL Editor.
3. Review `supabase/schema.sql`, then run it in the new project.
4. Create a restaurant and an owner membership using a trusted setup process.
5. Configure authentication and test tenant isolation before adding real customer data.

## Architecture
- One shared application for all restaurants.
- Each restaurant-owned row carries `restaurant_id`.
- Supabase Postgres Row Level Security is the enforcement layer.
- Browser code must never contain a Supabase secret/service-role key.
- Server-side Edge Functions will handle registration, order creation, points changes and AI requests.

## Planned milestones
1. Connect Supabase Auth and restaurant membership.
2. Load restaurant branding and menu by slug.
3. Add secure customer registration.
4. Add server-side AI menu assistant grounded only in the restaurant's menu and policies.
5. Add order submission (initially pay-at-counter / pay-at-restaurant; no card handling).
6. Add loyalty ledger and manager dashboard.
7. Add messaging only after consent, opt-out and delivery-provider rules are implemented.

## Security notes
This is an initial scaffold. Before real launch, add and test policies for every table and operation, add audit logging, rate limits, validation, privacy/retention controls, backups and a proper tenant onboarding flow. Do not expose customer contact details publicly.
