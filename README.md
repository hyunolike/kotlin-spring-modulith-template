<div align="center">

# Kotlin Spring Modulith Template

**A production-ready modular monolith template built with Kotlin, Spring Boot, and Spring Modulith**

[![CI](https://github.com/hyunolike/kotlin-spring-modulith-template/actions/workflows/ci.yml/badge.svg)](https://github.com/hyunolike/kotlin-spring-modulith-template/actions/workflows/ci.yml)
[![Kotlin](https://img.shields.io/badge/Kotlin-2.5-7F52FF?logo=kotlin&logoColor=white)](https://kotlinlang.org)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-4.2-6DB33F?logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![Spring Modulith](https://img.shields.io/badge/Spring%20Modulith-2.2-6DB33F?logo=spring&logoColor=white)](https://spring.io/projects/spring-modulith)
[![JDK](https://img.shields.io/badge/JDK-21-437291?logo=openjdk&logoColor=white)](https://openjdk.org/projects/jdk/21/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-17-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

**English** | [한국어](README.ko.md)

</div>

---

<p align="center">
  <img src="assets/readme/module-house.webp" width="960" alt="3D module house: order, member and shared live in one Spring Modulith application. A solid call arrow goes from order to member, and a dotted event arrow returns from member to order. The app is packaged as a Docker image; PostgreSQL runs separately." />
</p>

<p align="center">
  <a href="https://kotlinlang.org"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/readme/logos/kotlin-dark.svg" /><img src="assets/readme/logos/kotlin-light.svg" height="28" alt="Kotlin" /></picture></a>
  &nbsp; &nbsp;
  <a href="https://spring.io/projects/spring-modulith"><img src="assets/readme/logos/spring.svg" height="28" alt="Spring logo" /> Spring Modulith</a>
</p>
<p align="center">
  <a href="https://www.docker.com"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/readme/logos/docker-dark.svg" /><img src="assets/readme/logos/docker-light.svg" height="24" alt="Docker" /></picture></a>
  &nbsp; &nbsp;
  <a href="https://www.postgresql.org"><img src="assets/readme/logos/postgresql.svg" height="28" alt="PostgreSQL elephant logo" /> PostgreSQL</a>
</p>

**One application, three modules.** Solid arrow: `order → member` facade call.
Dotted arrow: `member → order` asynchronous event. Both modules use `shared`.
PostgreSQL is separate from the application image.
See [Module Communication](#module-communication) for the dependency rules.

<details>
<summary>Repository sharing thumbnail</summary>

[Download the social preview](assets/readme/social-preview.jpg) · [Artwork and generation prompt](assets/readme/README.md#social-preview)

<img src="assets/readme/social-preview.jpg" width="640" alt="Kotlin Spring Modulith Template — one app with three pastel 3D modules and a separate database" />

</details>

## Table of Contents

- [Features](#features)
- [Getting Started](#getting-started)
- [Project Structure](#project-structure)
- [Module Communication](#module-communication)
- [Adding a New Module](#adding-a-new-module)
- [Testing](#testing)
- [Configuration Profiles](#configuration-profiles)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [License](#license)
- [References](#references)

## Features

- 🧱 **Enforced module boundaries** — `ApplicationModules.verify()` fails the build on any boundary violation or dependency cycle
- 🚦 **Startup verification** — the same module verification runs again when the application boots (`spring-modulith-runtime`); a violated architecture never reaches runtime
- 🔄 **Two communication patterns out of the box** — synchronous facade calls and asynchronous domain events, demonstrated with working `member`/`order` modules
- 📬 **Reliable eventing** — Event Publication Registry persists every event to the `event_publication` table; failed ones are resubmitted on a schedule (multi-instance safe, capped attempts) and completed ones are archived then purged
- 🧪 **Module-level testing** — `@ApplicationModuleTest` bootstraps one module at a time, with the `Scenario` DSL for event flows and Testcontainers for PostgreSQL
- 📐 **Living architecture docs** — C4 / PlantUML diagrams and module canvases generated from code by the Modulith `Documenter`
- 🛡️ **Consistent API surface** — global exception handling (Spring MVC 404/405/400 included, not collapsed into 500), unified `ApiResponse<T>` envelope, `PageQuery` / `PageResponse` for list endpoints, Swagger UI
- 🗄️ **Versioned schema, per module** — Flyway migrations own the schema and live in one folder per module (`db/migration/<module>`), each with its own history table; `ddl-auto=validate` everywhere, `timestamptz` for every timestamp
- 🔭 **Observability** — request ID and OpenTelemetry trace ID on every log line (async listeners included), W3C `traceparent` propagation, one-line JSON (ECS) logs in `prod`
- 📦 **Container image** — multi-stage `Dockerfile` with layered jar, non-root user
- 🧹 **Code quality gates** — ktlint and detekt wired into the build
- 🐳 **Zero-setup local run** — `compose.yaml` + spring-boot-docker-compose starts PostgreSQL automatically

## Getting Started

### Prerequisites

- Docker running, with the `docker compose` command available (local PostgreSQL and Testcontainers)
- JDK 21 available through `JAVA_HOME` or `PATH` to start Gradle; the project targets JDK 21

Dependency versions are defined in [build.gradle.kts](build.gradle.kts) and
[gradle-wrapper.properties](gradle/wrapper/gradle-wrapper.properties). Use
`./gradlew`; a separate Gradle installation is not required.

### Run

```bash
git clone --branch develop https://github.com/hyunolike/kotlin-spring-modulith-template.git
cd kotlin-spring-modulith-template
./gradlew bootRun
```

PostgreSQL from `compose.yaml` starts automatically. Then visit:

- Swagger UI: http://localhost:8080/swagger-ui.html
- Health check: http://localhost:8080/actuator/health

For a database client on your host, use `localhost:5433`, database `template`,
username `template`, password `template`. Compose maps that host port to
PostgreSQL's container port `5432`; Spring Boot discovers the mapping.

### Try the API

```bash
# Register a member
curl -X POST localhost:8080/api/v1/members \
  -H 'Content-Type: application/json' \
  -d '{"name":"Jane","email":"jane@example.com"}'

# Set this to data.id from the registration response before continuing
member_id=1

# Place an order (order module validates the member via MemberApi)
curl -X POST localhost:8080/api/v1/orders \
  -H 'Content-Type: application/json' \
  -d "{\"memberId\":$member_id,\"productName\":\"Keyboard\",\"amount\":120000}"

# Deactivate the member → MemberDeactivatedEvent → orders are cancelled asynchronously
curl -X POST "localhost:8080/api/v1/members/$member_id/deactivate"
curl "localhost:8080/api/v1/orders?memberId=$member_id&page=0&size=20"
```

Deactivation returns `200` with `{"success":true,"data":null,"error":null}`.
Order cancellation runs asynchronously, so an immediate list request may still
show `PLACED`. Query again to observe `CANCELLED`.

List endpoints are paginated: `?page=0&size=20` (defaults; `size` is capped at
100) and answer with `content`, `page`, `size`, `totalElements`, `totalPages`,
`hasNext` inside `data`.

### Run as a container

```bash
docker build -t kotlin-spring-modulith-template .

docker run --rm -p 8080:8080 \
  -e 'DB_URL=jdbc:postgresql://db-host:5432/template' \
  -e DB_USERNAME=template -e DB_PASSWORD=template \
  kotlin-spring-modulith-template
```

Replace `db-host` and the database credentials with a PostgreSQL server reachable
from inside the application container. `localhost` there points to the application
container itself. The container command expects an existing database server; use
the smoke check below for an isolated application and database together.

The image runs with the `prod` profile: Flyway migrates the database on
startup, logs are one-line JSON, and Swagger UI is off. Tests and static
analysis are left to CI; the image build only assembles the jar.

To verify the production image locally, install Bash, curl and Python 3 in
addition to Docker, then run:

```bash
./scripts/verify-container.sh kotlin-spring-modulith-template
```

The check starts a fresh PostgreSQL 17 database in memory and the application
on a private Docker network with a random loopback port. It checks health,
non-root execution, disabled API docs, and registration → order placement →
deactivation → asynchronous cancellation. It removes its own containers and
network on exit, including failure or interruption, without using your local
database. CI runs the same check after the build and tests pass.

Authentication is left to the application using this template; the sample
member and order endpoints do not require credentials.

## Project Structure

```
com.template
├── TemplateApplication.kt     # Root: global infra config (@EnableAsync, @EnableScheduling, @Modulithic, …)
├── shared/                    # Shared module (OPEN) — common response, errors, config
│   ├── request/               #   PageQuery (list endpoint query parameters)
│   ├── response/              #   ApiResponse, ErrorResponse, PageResponse
│   ├── error/                 #   ErrorCode, BusinessException, GlobalExceptionHandler
│   ├── domain/                #   BaseTimeEntity (JPA auditing)
│   └── config/                #   OpenAPI, request-ID filter, tracing, event registry maintenance
├── member/                    # Member module
│   ├── MemberApi.kt           #   Facade interface        (public)
│   ├── MemberInfo.kt          #   Public DTO              (public)
│   ├── MemberStatus.kt        #   Public enum             (public)
│   ├── MemberDeactivatedEvent.kt  # Domain event          (public)
│   ├── application/           #   Use cases               (hidden)
│   ├── domain/                #   Entity, repository      (hidden)
│   └── presentation/          #   Controller, DTOs        (hidden)
└── order/                     # Order module (one-way dependency on member)
    ├── OrderInfo.kt / OrderStatus.kt
    ├── application/           #   OrderService, MemberEventListener
    ├── domain/
    └── presentation/
```

Only the **root package of each module is visible** to other modules (facade
interfaces, public DTOs, events). The `application` / `domain` /
`presentation` sub-packages are hidden by Spring Modulith's default rules —
importing them from another module fails `ModularityTests`.

## Module Communication

| Pattern | How | Example in this template |
|---|---|---|
| Synchronous call | Facade interface in the target module's root | `OrderService` → `MemberApi.getMemberWithSharedLock()` |
| Asynchronous notification | Domain event + `@ApplicationModuleListener` | `MemberDeactivatedEvent` → order module cancels the member's orders |

Order placement reads the member under a shared lock until the order transaction
commits. Member deactivation waits for that lock, so its listener can see and
cancel the committed order. Call the locking facade from a write transaction.

Compile-time dependencies point in one direction only; business flows travel
back through events at runtime:

```mermaid
graph LR
    order["📦 order"]
    member["📦 member"]
    shared["📦 shared (OPEN)"]

    order -- "MemberApi call<br/>(compile-time, sync)" --> member
    member -. "MemberDeactivatedEvent<br/>(runtime, async)" .-> order
    order --> shared
    member --> shared
```

> **Rule of thumb:** an event consumer compiles against the publisher's event
> type. To stay cycle-free, synchronous calls and event consumption must point
> in the **same direction** — in this template, strictly `order → member`.

Events are persisted in the Event Publication Registry (`event_publication`
table). If a listener fails, the record stays there as `FAILED`, and
`EventPublicationMaintenance` resubmits it on a schedule
(`template.events.resubmission.*`). Resubmission is claimed atomically in the
database to prevent concurrent resubmission of the same publication. Delivery
can still repeat after a failure, so listeners must be idempotent. Resubmission
stops after `max-attempts` so a poison event does not retry forever. Publications
stuck mid-flight (e.g. the instance died) are flipped to `FAILED` by
`spring.modulith.events.staleness.*`.
Completed publications move to `event_publication_archive` and are purged after
`template.events.archive.retention`:

```mermaid
sequenceDiagram
    autonumber
    participant C as Client
    participant M as member module
    participant R as Event Publication Registry<br/>(event_publication table)
    participant O as order module

    C->>M: POST /api/v1/members/{id}/deactivate
    M->>M: Member.deactivate()
    M->>R: persist MemberDeactivatedEvent (same transaction)
    M-->>C: 200 OK

    Note over R,O: after commit — async, new transaction
    R->>O: @ApplicationModuleListener MemberEventListener.on(event)
    O->>O: cancel all PLACED orders of the member
    O->>R: mark publication as completed

    Note over R: failed publications are<br/>resubmitted on a schedule
```

Defaults in [application.yml](src/main/resources/application.yml): resubmit
every minute with at most 10 attempts including the first, use a 5-minute
staleness threshold, and purge archives older than 30 days daily at 04:00 in
the application's scheduling time zone.

## Adding a New Module

1. Create a `com.template.<module>` package
2. Put only the public contract in the module root: facade interface, public DTOs, events
3. Implement inside `application` / `domain` / `presentation` sub-packages
4. Add the module's tables in `db/migration/<module>/V1__*.sql` — its own folder, starting at `V1`
5. Reach other modules only via facades or events — never create cycles
6. Write an `@ApplicationModuleTest` (mock dependency facades with `@MockitoBean`)
7. Run `./gradlew test --tests "com.template.ModularityTests"` to verify boundaries

## Testing

```bash
./gradlew test                 # all tests (Testcontainers spins up PostgreSQL)
./gradlew ktlintCheck detekt   # lint & static analysis
./gradlew ktlintFormat         # auto-format
```

- `ModularityTests` — verifies module boundaries and generates architecture
  docs (C4 / PlantUML + module canvases) into `build/spring-modulith-docs/`
- `MemberModuleTests` / `OrderModuleTests` — module-scoped tests using the
  `Scenario` DSL to assert event publication and consumption. Each one runs
  only its own module's migrations (plus `shared`)
- Application tables are truncated before each test (`DatabaseCleanupListener`,
  registered for all Spring tests); Flyway history tables are retained
- Tests that publish async events must await committed listener work before
  returning, so the next test's cleanup cannot race unfinished transactions

### CI

[ci.yml](.github/workflows/ci.yml) runs on pushes to `develop` or `main` and
pull requests targeting those branches, using a UTF-8 locale for Korean test names.

| Job | Checks |
|---|---|
| Build & Test | `./gradlew build`: compilation, tests with PostgreSQL, ktlint, detekt and module verification |
| Container Smoke | After Build & Test succeeds: production image build, fresh-database API/event flow, and cleanup after application failure and `SIGTERM` |

To run the cleanup checks locally with Docker, Bash, curl and Python 3:

```bash
python3 scripts/check-container-cleanup.py
```

Failed JVM test reports are uploaded as `test-reports` for seven days. Container
smoke failures print the owned containers' logs in the job output. The workflow
verifies the image; it does not publish it or deploy the application.

## Configuration Profiles

| Profile | Database | DDL | Notes |
|---|---|---|---|
| default (local) | auto-started via docker compose | `validate` | Swagger UI, SQL logging, human-readable logs |
| `prod` | `DB_URL` / `DB_USERNAME` / `DB_PASSWORD` env vars | `validate` | Swagger UI and API docs disabled, one-line JSON (ECS) logs |

### Schema

The schema is owned by Flyway, split by module
(`spring.modulith.runtime.flyway-enabled`):

```
src/main/resources/db/migration
├── shared/V1__event_publication_registry.sql   # history: flyway_schema_history_shared
├── member/V1__members.sql                      # history: flyway_schema_history_member
└── order/V1__orders.sql                        # history: flyway_schema_history_order
```

Each module versions its own migrations (every folder starts at `V1`) and never
references another module's tables, so there are no cross-module foreign keys.
Every entity change ships with a new `V{n}__*.sql` in its module's folder;
Hibernate only validates that the two agree, in every profile and in every
Testcontainers test. A fresh database boots without manual steps.

### Observability

Every log line carries the request ID (`X-Request-Id`, generated when the
client sends none) and the OpenTelemetry trace ID; both follow the work into
async event listeners. An incoming W3C `traceparent` header is continued.

Nothing is exported until a collector is configured, so the app runs without
one. To ship telemetry, set the standard OpenTelemetry variables, e.g.
`OTEL_EXPORTER_OTLP_ENDPOINT=http://collector:4318`, and turn metrics export on
with `MANAGEMENT_OTLP_METRICS_EXPORT_ENABLED=true`.

## Troubleshooting

| Symptom | What to check |
|---|---|
| Gradle cannot find Java | Set `JAVA_HOME` or `PATH` to JDK 21 and check `java -version` |
| Local PostgreSQL cannot bind its port | Check whether another process uses host port `5433`; see [compose.yaml](compose.yaml) |
| `No space left on device` in PostgreSQL or an image build | Make space in Docker's storage, then retry |
| `could not find an available, non-overlapping IPv4 address pool` | Check Docker network allocation and free or expand available address pools |
| Flyway rejects an existing database | A database from the old single-migration layout or with edited migrations needs migration planning or a fresh database; the current per-module layout initializes empty databases |

## Contributing

Contributions are welcome! Bug reports, feature suggestions, and pull
requests all help make this template better.

1. **Fork** the repository and create your branch from `develop`

   ```bash
   git switch develop
   git checkout -b feat/amazing-feature
   ```

2. **Make your changes** — keep the module boundary rules in mind
   (see [AGENTS.md](AGENTS.md) for the full conventions)

3. **Verify** everything passes before opening a PR

   ```bash
   ./gradlew clean build   # tests + ktlint + detekt + module boundary verification
   ```

4. **Commit** using [Conventional Commits](https://www.conventionalcommits.org)

   ```
   feat: add payment module
   fix: handle duplicate email on registration
   docs: clarify event direction rule
   ```

5. **Open a Pull Request** with a clear description of what and why

For anything non-trivial, please open an issue first so we can discuss the
direction before you invest time in it.

## License

This project is licensed under the [MIT License](LICENSE).

## References

- [Spring Modulith Reference Documentation](https://docs.spring.io/spring-modulith/reference/)
- [KakaoBank — From Legacy to Modular Monolith with Spring Modulith](https://tech.kakaobank.com/posts/2507-legacy-to-modular-monolith-with-spring-modulith/) (Korean)
- [team-dodn/spring-boot-kotlin-template](https://github.com/team-dodn/spring-boot-kotlin-template)
