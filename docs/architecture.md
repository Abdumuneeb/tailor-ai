# Architecture

The Flutter clients depend inward on shared typed models, services, and UI. The backend keeps HTTP handling in `api`, validation in `schemas`, persistence in `models`, and business rules in `services`. The backend submits photos to the isolated AI service and stores only its typed result.

Measurement estimates are drafts. A tailor may override them before accepting an order. Status changes go through a validated state machine and append an immutable timeline record.

## Assumptions

- Measurements are centimetres and prices are PKR.
- One measurement profile may be reused by several orders.
- Photos use storage URLs in production; the MVP API also accepts multipart uploads for AI estimation.
- Development bearer tokens are intentionally local-only. Firebase Admin verification is the production integration point.
- MediaPipe availability varies by CPU/Python build; the service reports `retake_required` instead of inventing measurements when landmarks cannot be read.

