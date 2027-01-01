---
name: vcnr-microservices
description: VCNR's rules for service architecture in every project on any tech stack or cloud. Read BEFORE splitting out a new service, adding communication between services (HTTP, gRPC, queues, message brokers, events), sharing data or contracts across services, or designing deployment, ports and observability. Covers modular monolith first and when a split is justified, bounded contexts and database-per-service, sync versus async communication, the transactional outbox, idempotent consumers, sagas, API gateway and service-to-service auth, versioned contracts, resilience (timeouts, retries, circuit breakers), observability with correlation ids, health checks, and independent deployment.
---

# VCNR microservices

The rules hold on every stack and cloud; the project's own CLAUDE.md or project
skill names the runtime, broker and platform and wins where it differs. API
internals are in `vcnr-api-layer`, data rules in `vcnr-database-design`,
security in `vcnr-security`.

## 1. Modular monolith first

- Start as a **modular monolith**: one deployable, strict modules per domain, each
  module owning its tables and exposing a service interface. Most VCNR products
  stay here.
- Split a module into its own service only for a concrete reason, written down in
  an ADR:
  - a different runtime (e.g. a Python AI service beside a Java, .NET, Node or Go
    API);
  - very different scaling or resource needs (video processing, PDF rendering,
    AI inference, sync gateways);
  - a separate failure or security domain (payments, identity);
  - an independent team and release cadence.
- "It is cleaner" or "microservices are modern" is not a reason. Every service
  adds network failure, deployment, monitoring and data consistency work.

## 2. Boundaries and data ownership

- Boundaries follow business capabilities (bounded contexts): identity, the
  core domain areas, billing, payments, notifications, AI. Not technical layers.
- **Database per service** (a separate database or at least a separate schema
  and role). No service reads or writes another service's tables; it asks the
  owning service or keeps a read copy fed by events.
- Shared code goes into versioned packages (types, money, validation), never a
  shared database or a shared "common" service. Across languages, share the
  schema (OpenAPI, AsyncAPI, protobuf, JSON Schema) and generate each side.

## 3. Communication

- **Synchronous** (REST/gRPC) for queries that need an answer now. Always with a
  timeout, bounded retries for idempotent calls, and a circuit breaker; never a
  long synchronous chain (A -> B -> C -> D).
- **Asynchronous** (a job queue or message broker, for example RabbitMQ, Kafka,
  a cloud queue such as SQS, Azure Service Bus or Pub/Sub, or a database-backed
  job queue) for side effects and fan-out: notifications, indexing, reporting,
  cross-service updates.
- Events are facts in the past tense (`receipt.issued`, `order.placed`) with
  an id, type, version, occurred-at, tenant, correlation id and a minimal
  payload; consumers fetch more if needed.
- **Transactional outbox:** write the event to an outbox table in the same
  transaction as the state change; a relay publishes it. Never "save then
  publish" with two separate commits.
- **Idempotent consumers:** delivery is at-least-once; record processed event ids
  and make handlers safe to run twice. Dead-letter queue with alerting for poison
  messages.
- Cross-service workflows use a **saga** (orchestrated or choreographed) with
  explicit compensating actions; no distributed transactions.

## 4. Contracts

- Every API and event schema is versioned and published (OpenAPI, AsyncAPI,
  protobuf, or a shared schema package). Changes are additive; breaking changes
  get a new version and a migration window.
- Consumer-driven contract tests (for example Pact) or schema validation in CI
  between services.

## 5. Edge and security

- One API gateway or reverse proxy for clients: TLS, routing, rate limits, auth
  token check, request ids. Internal services are not exposed publicly.
- Service-to-service authentication with an internal token or mTLS, least
  privilege per caller, even inside the private network.
- Secrets per service from the secret store.

## 6. Observability and operations

- A correlation id generated at the edge and propagated through HTTP headers and
  event metadata; structured logs include it.
- Distributed tracing (OpenTelemetry or an equivalent), metrics per service
  (rate, errors, duration, queue depth, consumer lag), dashboards and alerts.
- `/health` (alive) and `/ready` (dependencies reachable) on every service; a
  graceful shutdown that drains in-flight work.
- Each service builds, tests and deploys independently (its own image and
  pipeline), with config by environment. Ports come from the project's port
  range table; record each new service there and in the deployment manifests
  (compose files, Kubernetes manifests or the platform's equivalent).

## 7. Before adding a service

ADR with the reason, the owned data, the API and events it exposes and consumes,
failure behaviour when it is down, how it is secured, monitored and deployed,
and the port. If the answers are thin, keep it a module.
