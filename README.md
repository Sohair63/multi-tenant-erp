# Multi-Tenant ERP Platform

A Rails 8 API-only application demonstrating a multi-tenant ERP system with strict data isolation between client companies.

## Tech Stack

- **Ruby** 3.3.2
- **Rails** 8.0.2 (API-only)
- **PostgreSQL** (separate database per tenant)
- **Solid Queue** (background jobs with recurring schedules)
- **JWT** (authentication)
- **RSpec** + **rswag** (testing + Swagger docs)

## Quick Start

```bash
# Install dependencies
bundle install

# Create the main database and run migrations
rails db:create db:migrate

# Seed companies, create tenant databases, and populate sample data
rails db:seed

# Start the server
rails s
```

## API Endpoints

| Method | Path | Description | Auth |
|--------|------|-------------|------|
| POST | `/api/login` | Authenticate a user | No |
| GET | `/api/orders` | List orders | JWT |
| GET | `/api/orders/:id` | Show order | JWT |
| POST | `/api/orders` | Create order | JWT |

**Swagger UI**: Visit `/api-docs` when the server is running.

### Login Example

```bash
curl -X POST http://localhost:3000/api/login \
  -H "Content-Type: application/json" \
  -d '{"session": {"email": "admin@acme.com", "password": "password123", "subdomain": "acme"}}'
```

### Authenticated Request

```bash
curl http://localhost:3000/api/orders \
  -H "Authorization: Bearer <token_from_login>"
```

## Running Tests

```bash
bundle exec rspec                    # Full suite (26 specs)
bundle exec rspec spec/models        # Model specs only
bundle exec rspec spec/requests      # API/Swagger specs only
bundle exec rspec spec/services      # Service specs only
```

## Architectural Decisions

### Multi-Database Approach

**Strategy**: Database-per-tenant with dynamic connection switching.

- **Main database** (`multi_tenant_erp_*`): Stores the `companies` table with tenant metadata (subdomain, database_name).
- **Tenant databases** (`tenant_{subdomain}_*`): Each company gets a dedicated PostgreSQL database containing all business data (users, shops, products, orders).

**Why database-per-tenant?**
- Strongest data isolation — impossible for queries to leak across tenants
- Independent backup/restore per client
- Easier regulatory compliance (data residency)
- Independent schema migrations per tenant if needed

**How it works:**
1. `Tenant.switch(company)` swaps `ActiveRecord::Base`'s connection to the tenant database for the duration of a block.
2. `Tenant.switch!(company)` sets the connection for the remainder of the request (used by `Authenticatable` concern).
3. `Company` model maintains its own dedicated connection pool to the main database, so Company queries work even during tenant switching.
4. `TenantRecord` is an abstract base class that all tenant models inherit from — it serves as a semantic marker and future extension point.

**Migration paths:**
- `db/migrate/` — Main database migrations (Company table)
- `db/tenant_migrate/` — Tenant database migrations (Users, Shops, Products, Orders)
- `rake tenant:migrate` — Runs tenant migrations across all active companies

### Background Job Design

**Engine**: Solid Queue (Rails 8 default, database-backed)

**Jobs:**
- `ReportOrderJob` — Reports each order to a mock third-party API after creation. Uses polynomial backoff retry (5 attempts) to ensure reliable delivery.
- `ProductSyncJob` — Periodically syncs the master product catalog from CSV. Iterates all active companies with per-company tenant isolation.

**Recurring schedule** (via `config/recurring.yml`):
- Product sync runs every 6 hours across all tenants.

**Why Solid Queue?**
- Ships with Rails 8, zero additional infrastructure
- Database-backed with recurring job support built-in
- Suitable for this scale; can migrate to Sidekiq/Redis if throughput demands grow

### Domain Modeling

**Key design decisions:**

1. **Product dual-scope**: Products with `shop_id: nil` belong to the company master catalog. Products with a `shop_id` are shop-specific. The `Product.for_shop(shop)` scope returns both master and shop-specific products, matching the business requirement.

2. **Order total calculation**: `Order#calculate_total` runs as a `before_save` callback, computing the total from `order_items`. This keeps the total always consistent with line items.

3. **User authentication**: Uses `has_secure_password` (bcrypt) with JWT tokens. The JWT payload embeds both `user_id` and `company_id`, allowing the `Authenticatable` concern to resolve the tenant and user in a single flow.

4. **External order reporting**: Extracted into `ExternalOrderReporter` service class to isolate HTTP concerns from the Order model. Uses `ReportOrderJob` for async reliability with retry semantics.

5. **CSV import**: `ProductCsvImporter` uses `find_or_initialize_by(sku:)` for upsert semantics — creating new products and updating existing ones based on SKU.

### Test Strategy

**Recommended test coverage:**

| Layer | What to test | Implemented |
|-------|-------------|-------------|
| Models | Validations, scopes, associations, callbacks | Company, Product |
| Services | Business logic with various inputs/edge cases | JwtService, ProductCsvImporter |
| Requests | Full HTTP lifecycle, auth flows, error cases | Login (3 cases), Orders (3 cases) |
| Jobs | Enqueuing, execution, tenant isolation | Recommended |
| Integration | End-to-end flows (login -> create order -> verify) | Recommended |

**Test infrastructure:**
- `TenantHelper` manages a dedicated test tenant database lifecycle
- `:tenant` metadata tag wraps specs in a tenant connection with transaction rollback
- Pre-seeded persistent data for request specs (committed before test transactions)
- FactoryBot factories for all models

### Seed Data

Two sample companies are seeded:
- **Acme Corporation** (`acme`) — admin@acme.com / password123
- **Globex Industries** (`globex`) — admin@globex.com / password123

Each company gets: 3 users (admin/manager/staff), 2 shops, 4 products (3 master + 1 shop-specific), and 1 sample order.

### CSV Product Sync

Place CSV files at `data/csv/{subdomain}_products.csv`. The CSV format:

```csv
sku,name,description,price
ACME-001,Widget Pro,High-quality industrial widget,29.99
```

The `ProductSyncJob` runs every 6 hours and processes CSVs for all active companies.
