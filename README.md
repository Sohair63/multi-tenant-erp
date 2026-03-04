# Multi-Tenant ERP Platform

A Rails 8 API-only application demonstrating a multi-tenant ERP system where each client company operates on a completely isolated database.

---

## Prerequisites

| Dependency | Version |
|------------|---------|
| Ruby | 3.3.2 |
| Rails | 8.0.2+ (runs on 8.0.4) |
| PostgreSQL | 14+ |
| Bundler | 2.x |

## Setup

```bash
# 1. Clone and install dependencies
git clone <repo-url> && cd multi-tenant-erp
bundle install

# 2. Create the main application database and run migrations
rails db:create db:migrate

# 3. Seed everything (creates companies + tenant databases + sample data)
rails db:seed
```

`rails db:seed` does the following automatically:
- Creates 2 companies in the main database (Acme Corporation, Globex Industries)
- Creates a separate PostgreSQL database for each company
- Runs all tenant migrations inside each tenant database
- Seeds each tenant with users, shops, products, and a sample order

```bash
# 4. Start the server
rails s
```

The API is now available at `http://localhost:3000`.

---

## Seed Data & Test Credentials

| Company | Subdomain | Database |
|---------|-----------|----------|
| Acme Corporation | `acme` | `tenant_acme_development` |
| Globex Industries | `globex` | `tenant_globex_development` |

**Users per company** (password for all: `password123`):

| Role | Email |
|------|-------|
| Admin | `admin@{subdomain}.com` |
| Manager | `manager@{subdomain}.com` |
| Staff | `staff@{subdomain}.com` |

Each company also gets:
- 2 shops (Main Store + Branch)
- 4 products (3 in the master catalog, 1 shop-specific)
- 1 sample order with 2 line items

---

## API Documentation (Swagger)

Interactive Swagger UI is available at:

```
http://localhost:3000/api-docs
```

The OpenAPI 3.0 spec is auto-generated from the request specs and lives at `swagger/v1/swagger.yaml`.

To regenerate after adding new request specs:

```bash
bundle exec rake rswag:specs:swaggerize
```

---

## API Endpoints

| Method | Path | Description | Auth Required |
|--------|------|-------------|:---:|
| `POST` | `/api/login` | Authenticate a company user | No |
| `GET` | `/api/orders` | List orders (paginated) | Yes (JWT) |
| `GET` | `/api/orders/:id` | Show a specific order | Yes (JWT) |
| `POST` | `/api/orders` | Create a new order (returns `201`) | Yes (JWT) |

### Authentication Flow

**1. Login** — obtain a JWT token:

```bash
curl -s -X POST http://localhost:3000/api/login \
  -H "Content-Type: application/json" \
  -d '{
    "session": {
      "email": "admin@acme.com",
      "password": "password123",
      "subdomain": "acme"
    }
  }'
```

Response:

```json
{
  "token": "eyJhbGciOiJIUzI1NiJ9...",
  "user": { "id": 1, "email": "admin@acme.com", "name": "Admin User", "role": "admin" },
  "company": { "id": 1, "name": "Acme Corporation", "subdomain": "acme" }
}
```

**2. Use the token** in subsequent requests:

```bash
# List orders
curl -s http://localhost:3000/api/orders \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9..."

# Create an order (replace shop_id and product_id with actual IDs)
curl -s -X POST http://localhost:3000/api/orders \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9..." \
  -d '{
    "order": {
      "shop_id": 1,
      "items": [
        { "product_id": 1, "quantity": 3 },
        { "product_id": 2, "quantity": 1 }
      ]
    }
  }'
```

JWT tokens expire after **24 hours**.

---

## Tenant Management (Rake Tasks)

```bash
# Create databases for all active companies
rake tenant:create_all

# Create database for a specific company
COMPANY_ID=1 rake tenant:create

# Run tenant migrations for all companies
rake tenant:migrate

# Dump tenant schema manually
rake tenant:schema_dump

# Drop a specific company's database
COMPANY_ID=1 rake tenant:drop

# Full reset (drop + create + migrate) for all companies
rake tenant:reset
```

### Adding a New Tenant Migration

Use the custom `tenant_migration` generator — it places files directly in `db/tenant_migrate/`:

```bash
# Generate a tenant migration (goes to db/tenant_migrate/ automatically)
rails generate tenant_migration AddPhoneToUsers phone:string

# Run it — db:migrate auto-runs tenant migrations too
rails db:migrate
```

`db:migrate` automatically runs pending tenant migrations across all active tenant databases and dumps `db/tenant_schema.rb`. You can also run tenant migrations independently with `rake tenant:migrate`.

**Schema files:**
- `db/schema.rb` — main database (companies)
- `db/tenant_schema.rb` — tenant database (users, shops, products, orders, order_items)

---

## Running Tests

```bash
# Full suite (26 specs)
bundle exec rspec

# By category
bundle exec rspec spec/models          # Model specs (Company, Product)
bundle exec rspec spec/requests        # API/Swagger request specs (Login, Orders)
bundle exec rspec spec/services        # Service specs (ProductCsvImporter)
bundle exec rspec spec/lib             # Lib specs (JsonWebToken)

# Single file
bundle exec rspec spec/lib/json_web_token_spec.rb

# With documentation format
bundle exec rspec --format documentation
```

The test suite automatically:
- Creates a temporary tenant test database (`tenant_test_rspec`)
- Runs tenant migrations
- Seeds test data for request specs
- Cleans up the test database after the suite

### Code Quality

```bash
# RuboCop linting
bundle exec rubocop

# Security analysis
bundle exec brakeman
```

---

## Project Structure

```
app/
├── controllers/
│   ├── api/
│   │   ├── base_controller.rb        # Auth + exception handling + pagination (Pagy)
│   │   ├── orders_controller.rb      # Orders CRUD (delegates to OrderCreateService)
│   │   └── sessions_controller.rb    # Login endpoint (delegates to LoginService)
│   ├── concerns/
│   │   ├── authenticatable.rb        # JWT token verification + tenant resolution
│   │   ├── exception_handler.rb      # rescue_from RecordNotFound, RecordInvalid, ParameterMissing
│   │   └── tenant_scoped.rb          # Auto tenant switching for controllers
│   └── application_controller.rb
├── jobs/
│   ├── product_sync_job.rb           # Periodic CSV sync (every 6h)
│   └── report_order_job.rb           # Async order reporting with retries
├── serializers/
│   ├── order_serializer.rb           # Order with nested shop, user, items
│   ├── order_item_serializer.rb      # OrderItem (id, product_id, quantity, unit_price)
│   ├── shop_serializer.rb            # Shop (id, name) — lightweight for nesting
│   ├── user_serializer.rb            # User (id, email, name, role)
│   ├── company_serializer.rb         # Company (id, name, subdomain)
│   └── login_serializer.rb           # Login response (token, user, company)
├── models/
│   ├── application_record.rb         # Base for main DB models
│   ├── tenant_record.rb              # Abstract base for tenant DB models
│   ├── company.rb                    # Main DB — tenant registry
│   ├── user.rb                       # Tenant — bcrypt auth, roles
│   ├── shop.rb                       # Tenant — company locations
│   ├── product.rb                    # Tenant — master catalog + shop-specific
│   ├── order.rb                      # Tenant — runtime total_amount calculation
│   └── order_item.rb                 # Tenant — line items
└── services/
    ├── application_service.rb        # Base class with .call convention
    ├── result.rb                     # Value object returned by all services
    ├── login_service.rb              # Company lookup + auth + JWT generation
    ├── order_create_service.rb       # Transaction, item building, job enqueue
    ├── external_order_reporter.rb    # Posts orders to external API via HttpClient
    └── product_csv_importer.rb       # CSV upsert logic by SKU via CsvReader

config/
├── database.yml                      # PostgreSQL config (main DB)
├── routes.rb                         # API namespace + Swagger mount
└── recurring.yml                     # Solid Queue schedule (ProductSyncJob)

db/
├── migrate/                          # Main DB migrations
│   └── create_companies.rb
├── tenant_migrate/                   # Tenant DB migrations
│   ├── create_users.rb
│   ├── create_shops.rb
│   ├── create_products.rb
│   ├── create_orders.rb
│   └── create_order_items.rb
├── seeds.rb                          # Orchestrator — loads seed files + creates tenant DBs
├── seeds/                            # Domain-specific seed files
│   ├── companies.rb
│   ├── users.rb
│   ├── shops.rb
│   ├── products.rb
│   └── orders.rb
├── schema.rb                         # Main DB schema (companies only)
└── tenant_schema.rb                  # Tenant DB schema (auto-dumped)

lib/
├── tenant.rb                         # Core multi-tenancy module (~45 lines)
├── json_web_token.rb                 # JWT encode/decode (HS256, 24h expiry)
├── csv_reader.rb                     # Generic CSV file reader
├── http_client.rb                    # Generic HTTP client (.post, .get)
├── generators/
│   └── tenant_migration/             # rails generate tenant_migration
│       ├── tenant_migration_generator.rb
│       └── templates/migration.rb.erb
└── tasks/
    └── tenant.rake                   # Rake tasks for tenant DB management

data/csv/                             # Sample CSV files for product sync
├── acme_products.csv
└── globex_products.csv

spec/
├── factories/                        # FactoryBot factories (all models)
├── models/                           # Model validations, scopes
├── requests/api/                     # Swagger request specs
├── services/                         # Service unit tests (ProductCsvImporter)
├── lib/                              # Lib unit tests (JsonWebToken)
└── support/
    └── tenant_helper.rb              # Test tenant DB lifecycle management
```

---

## Architectural Decisions

### 1. Multi-Database Approach (Database-per-Tenant)

**Strategy**: Each company gets its own dedicated PostgreSQL database. The main application database stores only the company registry.

```
┌──────────────────────┐     ┌─────────────────────────┐
│   Main Database       │     │   Tenant: Acme (DB)     │
│  (multi_tenant_erp_*) │     │  (tenant_acme_*)        │
│                       │     │                         │
│  ┌─────────────────┐ │     │  ┌─────────┐ ┌───────┐ │
│  │   companies     │ │────>│  │ users   │ │ shops │ │
│  └─────────────────┘ │     │  ├─────────┤ ├───────┤ │
└──────────────────────┘     │  │products │ │orders │ │
                              │  └─────────┘ └───────┘ │
                              └─────────────────────────┘
```

**Why this approach?**
- **Strongest isolation**: Impossible for a query to accidentally leak data across tenants — they live in entirely different databases.
- **Independent operations**: Each tenant DB can be backed up, restored, or migrated independently.
- **Regulatory compliance**: Data residency requirements are trivially satisfied.
- **Clean separation**: No need for `WHERE company_id = ?` on every query — if you're connected to the right DB, all data is yours.

**How connection switching works:**

| Method | Usage | Behavior |
|--------|-------|----------|
| `Tenant.switch(company) { }` | Seed scripts, background jobs | Block-scoped — restores previous connection in `ensure` |
| `Tenant.switch!(company)` | Request lifecycle (via `Authenticatable`) | Sets connection for the rest of the request |
| `Tenant.reset!` | After-action cleanup | Restores connection to the main database |
| `Tenant.current` | Anywhere | Returns the currently active company (or `nil`) |

**Rails 8 specifics**: `Tenant.switch` works by calling `ActiveRecord::Base.establish_connection` with the tenant's database config. The `Company` model has its own dedicated connection pool (`establish_connection` at class load time) so it can always query the main database regardless of the current tenant context.

### 2. Custom Tenant Module — Why No Gem?

We use a custom `Tenant` module (`lib/tenant.rb`, ~45 lines) instead of a multi-tenancy gem. This was a deliberate decision after evaluating the available options.

**Gems considered and why they were rejected:**

| Gem | Strategy | Why not |
|-----|----------|---------|
| [Apartment](https://github.com/influitive/apartment) | Database-per-tenant | Abandoned since ~2020, no Rails 7+ support |
| [ros-apartment](https://github.com/rails-on-services/apartment) | Database-per-tenant | Community fork of Apartment; spotty Rails 8 compatibility, inherits Apartment's thread-safety issues |
| [activerecord-tenanted](https://github.com/basecamp/activerecord-tenanted) | Database-per-tenant | Basecamp's modern solution, but **SQLite only** — no PostgreSQL support yet. Also requires Rails 8.1+ |
| [acts_as_tenant](https://github.com/ErwinM/acts_as_tenant) | Shared DB, row-level scoping | Different isolation model — scopes via `WHERE tenant_id = ?` instead of separate databases. Weaker isolation guarantees |
| [activerecord-multi-tenant](https://github.com/citusdata/activerecord-multi-tenant) | Shared DB with Citus | Designed for distributed Postgres (Citus extension), not standard database-per-tenant |

**For database-per-tenant with PostgreSQL on Rails 8, no actively maintained gem exists today.**

**Benefits of our custom approach:**

- **~185 lines total** (`lib/tenant.rb` + `lib/tasks/tenant.rake` + generator) — easy to understand, debug, and extend
- **Zero external dependencies** — no risk of gem abandonment breaking production
- **Full control** — connection switching, thread safety, and error handling are explicit in our code. No surprises from monkey-patched Rails internals during upgrades
- **Apartment-level DX** — custom generator, auto-migrating `db:migrate`, automatic schema dumps. Developer workflow is seamless:

```bash
# 1. Generate a tenant migration (auto-placed in db/tenant_migrate/)
rails generate tenant_migration AddPhoneToUsers phone:string

# 2. Standard db:migrate — runs main + all tenant databases automatically
rails db:migrate
# => Migrated main database
# => Migrated: tenant_acme_development
# => Migrated: tenant_globex_development
# => Dumped tenant schema to db/tenant_schema.rb
```

**Feature parity with Apartment:**

| Concern | Apartment | Our setup |
|---------|-----------|-----------|
| DB switching | Elevator middleware | `Tenant.switch` / `Tenant.switch!` |
| Subdomain routing | Config + middleware | `Authenticatable` concern (JWT contains `company_id`) |
| Tenant migrations | `rake apartment:migrate` | `rails db:migrate` (auto-runs tenant migrations) |
| Migration generator | `rails generate migration` | `rails generate tenant_migration` (places in `db/tenant_migrate/`) |
| Schema dump | Single `schema.rb` | `db/schema.rb` (main) + `db/tenant_schema.rb` (tenants) |
| Excluded models | Config allowlist | `ApplicationRecord` vs `TenantRecord` base classes |
| Auto-create DB | `Tenant.create` | `rake tenant:create` / `db:seed` |

**Future consideration**: When [activerecord-tenanted](https://github.com/basecamp/activerecord-tenanted) adds PostgreSQL support, it would be worth evaluating — it's backed by Basecamp and built on Rails' native horizontal sharding APIs (`connects_to` / `connected_to`). Migration path from our setup would be straightforward since the core concepts are identical.

### 3. Domain Model

```
Company (main DB)
  │
  └── Tenant Database
        ├── User (admin | manager | staff)
        ├── Shop
        │     └── Product (shop-specific, shop_id present)
        ├── Product (master catalog, shop_id = nil)
        └── Order
              └── OrderItem
```

**Key decisions:**

- **Product.shop_id**: `nil` means master catalog (available to all shops), a value means shop-specific. `Product.for_shop(shop)` returns both.
- **Order.total_amount**: Computed at runtime by summing `order_items` (`quantity * unit_price`). No database column — avoids race conditions with concurrent item updates.
- **User.role**: Simple string enum (`admin`, `manager`, `staff`). Sufficient for this scope; can be replaced with a proper RBAC system.
- **TenantRecord**: Abstract base class — all tenant models inherit from it. Serves as a semantic marker and future hook point.

### 4. Authentication (JWT)

- Login requires `email`, `password`, and `subdomain` (to identify the company).
- The JWT payload contains `user_id` and `company_id`, so every authenticated request can resolve the tenant.
- Tokens are signed with HS256 using the Rails secret key base and expire after 24 hours.
- The `Authenticatable` concern handles the full flow: decode token → find company → switch tenant → find user.

### 5. External Order Reporting

- After order creation, a `ReportOrderJob` is enqueued to report the order to a mock third-party API.
- `ExternalOrderReporter` is a service class that delegates HTTP calls to `HttpClient` (generic utility in `lib/`) and handles payload construction and response handling.
- Uses Bearer token authentication for the external API (configurable via `EXTERNAL_API_KEY` env var).
- The job retries up to 5 times with polynomial backoff on connection failures or server errors.
- The order is marked as `reported_to_external: true` with a `reported_at` timestamp on success.

### 6. Background Jobs (Solid Queue)

**Why Solid Queue?** It ships with Rails 8, requires no additional infrastructure (Redis, etc.), and supports recurring schedules natively via `config/recurring.yml`.

| Job | Trigger | Schedule | Behavior |
|-----|---------|----------|----------|
| `ReportOrderJob` | After order creation | On-demand | Reports order to external API, retries 5x |
| `ProductSyncJob` | Recurring | Every 6 hours | Syncs CSV products for all active tenants |

### 7. JSON Serialization (Alba over Jbuilder)

API responses are serialized using [Alba](https://github.com/okuramasafumi/alba) — plain Ruby classes in `app/serializers/` with a declarative DSL (`attributes`, `one`, `many`).

**Why Alba instead of Jbuilder?**

- **Co-located logic**: Each serializer is a single Ruby class with attributes and associations in one place. Jbuilder splits this across `.jbuilder` view templates and controllers.
- **Testable in isolation**: `OrderSerializer.new(order).serializable_hash` can be tested directly in a unit test. Jbuilder requires full request specs to exercise templates.
- **No template overhead**: No view lookup or rendering pipeline — just a Ruby object in, hash/JSON out. Better fit for an API-only app.
- **Explicit dependencies**: `one :shop, resource: ShopSerializer` makes nesting obvious vs. Jbuilder's `json.partial!` which relies on file paths.
- **Performance**: Alba is consistently the fastest Ruby JSON serializer in benchmarks.

Error responses (`render json: { error: "..." }`) remain as inline hashes — they're one-liners where a serializer would be overkill.

### 8. CSV Product Synchronization

- `ProductSyncJob` iterates all active companies and looks for a CSV file at `data/csv/{subdomain}_products.csv`.
- `ProductCsvImporter` delegates file reading to `CsvReader` (generic utility in `lib/`) and upserts products by SKU (creates new, updates existing). Products are batch-loaded to avoid N+1 queries.
- Each company is processed inside a `Tenant.switch` block for isolation.
- If no CSV file exists for a company, it's silently skipped (`CsvReader::FileNotFoundError`).

CSV format:

```csv
sku,name,description,price
ACME-001,Widget Pro,High-quality industrial widget,29.99
ACME-002,Gadget Plus,Advanced electronic gadget,49.99
```

---

## Test Strategy

**26 specs across 4 categories:**

| Category | File | Tests | What's covered |
|----------|------|:-----:|----------------|
| Models | `spec/models/company_spec.rb` | 6 | Validations (name, subdomain, database_name), uniqueness, `.active` scope |
| Models | `spec/models/product_spec.rb` | 7 | Validations (name, sku, price), uniqueness, `.master_catalog`, `.for_shop` scopes |
| Lib | `spec/lib/json_web_token_spec.rb` | 4 | Encode, decode valid/invalid/expired tokens |
| Services | `spec/services/product_csv_importer_spec.rb` | 3 | Create from CSV, update existing, missing file error |
| Requests | `spec/requests/api/sessions_spec.rb` | 3 | Successful login, invalid credentials, unknown company |
| Requests | `spec/requests/api/orders_spec.rb` | 3 | List orders, create order, unauthorized access |

**Additional tests recommended for production:**
- Job specs: `ReportOrderJob` enqueuing/execution, `ProductSyncJob` tenant iteration
- Model specs: User validations, Order callbacks, OrderItem associations
- Integration: Full login → create order → verify reporting flow
- Edge cases: Expired JWT, inactive company, concurrent tenant switching

**Test infrastructure:**
- `TenantHelper` (`spec/support/tenant_helper.rb`) manages the test tenant database lifecycle (create, migrate, seed, teardown).
- Tests tagged with `:tenant` run inside a `Tenant.switch` block with transaction rollback for isolation.
- Request specs use pre-seeded persistent data to work correctly with Rails' connection pool management.
- FactoryBot factories are provided for all 6 models.

---

## Key Gems

| Gem | Purpose |
|-----|---------|
| `pg` | PostgreSQL adapter |
| `bcrypt` | Password hashing (`has_secure_password`) |
| `jwt` | JSON Web Token generation/verification |
| `solid_queue` | Background jobs with recurring schedules |
| `solid_cache` | Database-backed Rails cache |
| `alba` | JSON serialization (declarative DSL) |
| `pagy` | Pagination (lightweight, fast) |
| `rack-cors` | Cross-origin resource sharing |
| `rswag-api` + `rswag-ui` | Swagger UI and API docs serving |
| `rspec-rails` | Test framework |
| `rswag-specs` | Swagger spec generation from request tests |
| `factory_bot_rails` | Test data factories |
| `faker` | Realistic fake data generation |
| `rubocop` + extensions | Code linting (Rails, RSpec, Performance cops) |
| `brakeman` | Static security analysis |
| `kamal` | Deployment (Docker-based) |

---

## Common Commands Reference

```bash
# Server
rails s                              # Start development server (port 3000)
rails c                              # Rails console

# Main database
rails db:create                      # Create main DB
rails db:migrate                     # Run main + tenant migrations (auto)
rails db:seed                        # Seed companies + tenant DBs + sample data

# Tenant databases
rake tenant:create_all               # Create DBs for all active companies
rake tenant:migrate                  # Run tenant migrations + dump tenant_schema.rb
rake tenant:schema_dump              # Dump tenant schema manually
rake tenant:reset                    # Drop + create + migrate all tenant DBs
COMPANY_ID=1 rake tenant:create      # Create DB for a specific company
COMPANY_ID=1 rake tenant:drop        # Drop DB for a specific company

# Tests
bundle exec rspec                    # Run all 26 specs
bundle exec rspec --format doc       # Verbose output

# Code quality
bundle exec rubocop                  # Lint Ruby code
bundle exec brakeman                 # Security scan

# Swagger
bundle exec rake rswag:specs:swaggerize   # Regenerate swagger.yaml

# Background jobs (Solid Queue)
bin/jobs                             # Start the job worker
```
